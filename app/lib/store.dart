import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'demo_data.dart';
import 'metrics.dart';
import 'models.dart';
import 'passwords.dart';
import 'photos.dart';
import 'rules.dart';

/// A problem worth telling the person about, in words they can act on.
class LeanError implements Exception {
  const LeanError(this.message);
  final String message;
  @override
  String toString() => message;
}

/// All data and every permission check. This version keeps data on the phone.
/// Screens only use the getters and methods here, so a server can replace the
/// inside of this class later.
class LeanStore extends ChangeNotifier {
  LeanStore({DateTime Function()? clock}) : now = clock ?? DateTime.now;

  static const _key = 'lean_state_v1';
  static const demoCompanyId = 'demo';

  /// Raise this when the demo content changes, so testers get the new one.
  static const demoVersion = 2;

  final DateTime Function() now;
  final _random = Random.secure();

  final List<Company> _companies = [];
  final List<Person> _people = [];
  final List<Idea> _ideas = [];
  final List<PointEvent> _points = [];
  final List<Thanks> _thanks = [];
  String? _meId;

  // ---- Reading. Everything is limited to the signed-in person's company. ----

  Person? get me => _people.where((p) => p.id == _meId).firstOrNull;
  Company get company => _companies.firstWhere((c) => c.id == me!.companyId);
  bool get isDemo => me?.companyId == demoCompanyId;

  Iterable<Person> get _colleagues => _people.where((p) => p.companyId == me!.companyId);

  List<Person> get people =>
      _colleagues.where((p) => p.status == MemberStatus.active).toList()
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

  List<Person> get pendingPeople =>
      _colleagues.where((p) => p.status == MemberStatus.pending).toList();

  List<Idea> get ideas =>
      _ideas.where((i) => i.companyId == me!.companyId).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  List<Idea> get awaitingReply =>
      ideas.where((i) => i.status == IdeaStatus.submitted).toList().reversed.toList();

  List<Idea> get awaitingSavingCheck => ideas
      .where(
        (i) =>
            i.status == IdeaStatus.done && i.savingKind != SavingKind.none && i.confirmed == null,
      )
      .toList();

  List<Thanks> get thanks =>
      _thanks.where((t) => t.companyId == me!.companyId).toList()
        ..sort((a, b) => b.at.compareTo(a.at));

  Idea idea(String id) => _ideas.firstWhere((i) => i.id == id && i.companyId == me!.companyId);

  Person? person(String? id) => _colleagues.where((p) => p.id == id).firstOrNull;

  /// The name colleagues see. Managers and the person themself see the real one.
  String displayName(String? id) {
    final p = person(id);
    if (p == null || p.status == MemberStatus.removed) return 'Former colleague';
    if (p.id == _meId) return 'You';
    if (p.hideName && !me!.role.canManage) return 'A colleague';
    return p.name;
  }

  List<PointEvent> get myPoints =>
      _points.where((e) => e.personId == _meId).toList().reversed.toList();
  int get myTotal => myPoints.fold(0, (s, e) => s + e.points);
  List<Award> get myAwards => awardsFor(me!, ideas, thanks);

  double get confirmedSavings =>
      _yearSum(ideas.where((i) => i.status == IdeaStatus.done), (i) => i.confirmed ?? 0);
  double get expectedSavings => ideas
      .where(
        (i) =>
            i.confirmed == null &&
            i.status != IdeaStatus.submitted &&
            i.status != IdeaStatus.declined,
      )
      .fold(0, (s, i) => s + i.estimate);

  double _yearSum(Iterable<Idea> list, double Function(Idea) f) {
    final since = now().subtract(const Duration(days: 365));
    return list.where((i) => i.doneAt!.isAfter(since)).fold(0, (s, i) => s + f(i));
  }

  int finishedThisMonth([String? team]) {
    final n = now();
    return ideas
        .where(
          (i) =>
              i.status == IdeaStatus.done &&
              i.doneAt!.year == n.year &&
              i.doneAt!.month == n.month &&
              (team == null || person(i.authorId)?.team == team),
        )
        .length;
  }

  Engagement get engagement =>
      engagementFor(people: people, ideas: ideas, thanks: thanks, now: now());

  PeriodStats stats(DateTime from, DateTime to) =>
      statsFor(people: people, ideas: ideas, thanks: thanks, from: from, to: to);

  /// Everything the signed-in person should act on, most pressing first.
  List<Task> get tasks {
    final n = now();
    final manages = me!.role.canManage;
    final all = <Task>[
      for (final i in ideas)
        if (i.assigneeId == _meId &&
            (i.status == IdeaStatus.approved || i.status == IdeaStatus.inProgress))
          Task(
            TaskKind.work,
            idea: i,
            late: isOverdue(i, n),
            sortBy: i.due ?? n.add(const Duration(days: 365)),
          ),
      if (manages) ...[
        for (final i in awaitingReply)
          Task(
            TaskKind.reply,
            idea: i,
            late: isReplyLate(i, n),
            sortBy: i.createdAt.add(replyTarget),
          ),
        for (final i in ideas)
          if (i.assigneeId != _meId && isOverdue(i, n))
            Task(TaskKind.chase, idea: i, late: true, sortBy: i.due!),
        for (final p in pendingPeople) Task(TaskKind.join, person: p, sortBy: n),
        for (final i in awaitingSavingCheck)
          Task(TaskKind.saving, idea: i, sortBy: i.doneAt!.add(replyTarget)),
        if (people.length == 1 && pendingPeople.isEmpty) Task(TaskKind.invite, sortBy: n),
        if (!company.settingsChecked)
          Task(TaskKind.settings, sortBy: n.add(const Duration(days: 400))),
      ],
      if (!ideas.any((i) => i.authorId == _meId))
        Task(TaskKind.firstIdea, sortBy: n.add(const Duration(days: 380))),
    ];
    return all..sort((a, b) => a.late == b.late ? a.sortBy.compareTo(b.sortBy) : (a.late ? -1 : 1));
  }

  // ---- Accounts ----

  static String _clean(String login) => login.trim().toLowerCase();

  void _checkNewAccount(String name, String login, String password) {
    if (name.trim().isEmpty) throw const LeanError('Enter your name.');
    if (_clean(login).length < 3) {
      throw const LeanError('Enter an email or a username with at least 3 characters.');
    }
    if (password.length < 8) {
      throw const LeanError('Use a password with at least 8 characters.');
    }
    if (_people.any((p) => p.login == _clean(login))) {
      throw const LeanError('That email or username is already used. Sign in instead.');
    }
  }

  Person _newPerson(
    String companyId,
    String name,
    String login,
    String password, {
    required Role role,
    required MemberStatus status,
    required String team,
  }) {
    final salt = newSalt();
    return Person(
      id: _id(),
      companyId: companyId,
      name: name.trim(),
      login: _clean(login),
      role: role,
      status: status,
      team: team,
      salt: salt,
      hash: hashPassword(password, salt),
    );
  }

  Future<void> createCompany({
    required String companyName,
    required String currency,
    required String name,
    required String login,
    required String password,
  }) async {
    if (companyName.trim().isEmpty) throw const LeanError('Enter your company name.');
    _checkNewAccount(name, login, password);
    final c = Company(id: _id(), name: companyName.trim(), code: _newCode(), currency: currency);
    final p = _newPerson(
      c.id,
      name,
      login,
      password,
      role: Role.owner,
      status: MemberStatus.active,
      team: c.teams.first,
    );
    _companies.add(c);
    _people.add(p);
    _meId = p.id;
    await _save();
  }

  Company findCompany(String code) {
    final wanted = code.toUpperCase().replaceAll(RegExp('[^A-Z0-9]'), '');
    final c = _companies.where((c) => c.code == wanted).firstOrNull;
    if (c == null || c.id == demoCompanyId) {
      throw const LeanError('No company has that code. Check it with your manager.');
    }
    return c;
  }

  Future<void> joinCompany({
    required String code,
    required String team,
    required String name,
    required String login,
    required String password,
  }) async {
    final c = findCompany(code);
    _checkNewAccount(name, login, password);
    final p = _newPerson(
      c.id,
      name,
      login,
      password,
      role: Role.employee,
      status: MemberStatus.pending,
      team: team,
    );
    _people.add(p);
    _meId = p.id;
    await _save();
  }

  Future<void> signIn(String login, String password) async {
    final p = _people.where((p) => p.login == _clean(login) && p.hash.isNotEmpty).firstOrNull;
    if (p == null || hashPassword(password, p.salt) != p.hash) {
      throw const LeanError('That username and password do not match.');
    }
    if (p.status == MemberStatus.removed) {
      throw const LeanError('This account is no longer part of the company.');
    }
    _meId = p.id;
    await _save();
  }

  Future<void> signOut() async {
    _meId = null;
    await _save();
  }

  /// Ideas stay with the company, but the person's details are erased.
  Future<void> deleteMyAccount() async {
    final p = me!;
    if (p.role == Role.owner && people.where((o) => o.role == Role.owner).length == 1) {
      throw const LeanError(
        'You are the only owner. Make someone else an owner first, or delete the company.',
      );
    }
    _erase(p);
    _meId = null;
    await _save();
  }

  void _erase(Person p) {
    p
      ..name = 'Former colleague'
      ..login = ''
      ..salt = ''
      ..hash = ''
      ..status = MemberStatus.removed;
    _points.removeWhere((e) => e.personId == p.id);
    _thanks.removeWhere((t) => t.fromId == p.id || t.toId == p.id);
  }

  Future<void> deleteCompany() async {
    _need(me!.role == Role.owner);
    final id = company.id;
    _meId = null;
    await _wipe(id);
    await _save();
  }

  Future<void> _wipe(String companyId) async {
    for (final i in _ideas.where((i) => i.companyId == companyId)) {
      for (final photo in [i.photoBefore, i.photoAfter]) {
        if (photo != null) await deletePhoto(photo);
      }
    }
    _companies.removeWhere((c) => c.id == companyId);
    _people.removeWhere((p) => p.companyId == companyId);
    _ideas.removeWhere((i) => i.companyId == companyId);
    _points.removeWhere((e) => e.companyId == companyId);
    _thanks.removeWhere((t) => t.companyId == companyId);
  }

  // ---- Demo company ----

  Future<void> openDemo({bool reset = false}) async {
    if (reset || !_companies.any((c) => c.id == demoCompanyId)) await _seedDemo();
    _meId = demoManagerId;
    await _save();
  }

  Future<void> _seedDemo() async {
    await _wipe(demoCompanyId);
    final d = buildDemo(demoCompanyId, now());
    _companies.add(d.company);
    _people.addAll(d.people);
    _ideas.addAll(d.ideas);
    _points.addAll(d.points);
    _thanks.addAll(d.thanks);
  }

  Future<void> demoViewAs(String personId) async {
    _need(isDemo && person(personId) != null);
    _meId = personId;
    await _save();
  }

  // ---- Ideas ----

  Future<Idea> shareIdea({
    required String problem,
    required String fix,
    required Waste waste,
    required SavingKind savingKind,
    double estimate = 0,
    Uint8List? photo,
  }) async {
    _active();
    if (problem.trim().isEmpty) throw const LeanError('Say what is wrong first.');
    final i = Idea(
      id: _id(),
      companyId: company.id,
      authorId: _meId!,
      problem: problem.trim(),
      fix: fix.trim(),
      waste: waste,
      createdAt: now(),
      savingKind: savingKind,
      estimate: savingKind == SavingKind.none ? 0 : estimate,
    );
    if (photo != null) i.photoBefore = await _storePhoto(photo);
    _ideas.add(i);
    _award(_meId!, Points.ideaShared, 'Shared an idea', i.id);
    await _save();
    return i;
  }

  void _firstReply(Idea i) {
    if (i.firstReplyAt != null || i.authorId == _meId) return;
    i.firstReplyAt = now();
    if (now().difference(i.createdAt) <= replyTarget) {
      _award(_meId!, Points.firstReplyInTime, 'Replied to an idea within a week', i.id);
    }
  }

  Future<void> approve(Idea i, {required String assigneeId, DateTime? due}) async {
    _manager();
    _need(i.status == IdeaStatus.submitted && person(assigneeId)?.status == MemberStatus.active);
    _firstReply(i);
    // A manager's own idea still needs an answer on record.
    i.firstReplyAt ??= now();
    i
      ..status = IdeaStatus.approved
      ..assigneeId = assigneeId
      ..due = due;
    _award(i.authorId, Points.ideaApproved, 'Idea approved', i.id);
    await _save();
  }

  Future<void> decline(Idea i, String reason) async {
    _manager();
    _need(i.status == IdeaStatus.submitted);
    if (reason.trim().length < 10) {
      throw const LeanError('Give a short reason, so the person knows why.');
    }
    _firstReply(i);
    i.firstReplyAt ??= now();
    i
      ..status = IdeaStatus.declined
      ..declineReason = reason.trim();
    await _save();
  }

  bool canWorkOn(Idea i) => me!.role.canManage || i.assigneeId == _meId;

  Future<void> start(Idea i) async {
    _active();
    _need(canWorkOn(i) && i.status == IdeaStatus.approved);
    i.status = IdeaStatus.inProgress;
    await _save();
  }

  Future<void> finish(Idea i, {Uint8List? photo}) async {
    _active();
    _need(canWorkOn(i) && (i.status == IdeaStatus.approved || i.status == IdeaStatus.inProgress));
    if (photo != null) i.photoAfter = await _storePhoto(photo);
    i
      ..status = IdeaStatus.done
      ..doneAt = now();
    _award(i.authorId, Points.ideaFinishedAuthor, 'Your idea was finished', i.id);
    if (i.assigneeId != null) {
      _award(i.assigneeId!, Points.ideaFinishedDoer, 'Finished an improvement', i.id);
    }
    await _save();
  }

  Future<void> confirmSaving(Idea i, double amount) async {
    _manager();
    _need(i.status == IdeaStatus.done && amount.isFinite && amount >= 0);
    i.confirmed = amount;
    await _save();
  }

  Future<void> comment(Idea i, String text) async {
    _active();
    if (text.trim().isEmpty) return;
    final first = !i.comments.any((c) => c.personId == _meId);
    i.comments.add(Comment(personId: _meId!, text: text.trim(), at: now()));
    if (me!.role.canManage) _firstReply(i);
    if (first && i.authorId != _meId) {
      _award(_meId!, Points.helpfulComment, 'Helped with an idea', i.id);
    }
    await _save();
  }

  Future<void> toggleBacking(Idea i) async {
    _active();
    if (!i.backers.remove(_meId)) i.backers.add(_meId!);
    await _save();
  }

  // ---- Recognition ----

  Future<void> sayThanks(String toId, String message) async {
    _active();
    _need(toId != _meId && person(toId)?.status == MemberStatus.active);
    if (message.trim().isEmpty) throw const LeanError('Say what you are thanking them for.');
    final today = _thanks.any(
      (t) =>
          t.fromId == _meId && t.toId == toId && now().difference(t.at) < const Duration(days: 1),
    );
    if (today) throw const LeanError('You already thanked them today. Try again tomorrow.');
    _thanks.add(
      Thanks(companyId: company.id, fromId: _meId!, toId: toId, message: message.trim(), at: now()),
    );
    _award(toId, Points.thanked, 'A colleague thanked you');
    await _save();
  }

  // ---- Company settings ----

  Future<void> setHideName(bool v) async {
    me!.hideName = v;
    await _save();
  }

  Future<void> approvePerson(Person p) async {
    _manager();
    _need(p.companyId == company.id && p.status == MemberStatus.pending);
    p.status = MemberStatus.active;
    await _save();
  }

  /// Turns down a request to join, or removes a current member.
  Future<void> removePerson(Person p) async {
    _manager();
    _need(p.companyId == company.id && p.id != _meId);
    _need(p.role != Role.owner && (p.role == Role.employee || me!.role == Role.owner));
    if (p.status == MemberStatus.pending) {
      _people.remove(p);
    } else {
      _erase(p);
    }
    await _save();
  }

  Future<void> setRole(Person p, Role r) async {
    _need(me!.role == Role.owner && p.companyId == company.id && p.id != _meId);
    p.role = r;
    await _save();
  }

  Future<void> newJoinCode() async {
    _manager();
    company.code = _newCode();
    await _save();
  }

  Future<void> updateCompany({double? hourlyRate, int? monthlyGoal}) async {
    _manager();
    if (hourlyRate != null && hourlyRate.isFinite && hourlyRate > 0) {
      company.hourlyRate = hourlyRate;
    }
    if (monthlyGoal != null && monthlyGoal > 0) company.monthlyGoal = monthlyGoal;
    company.settingsChecked = true;
    await _save();
  }

  Future<void> addTeam(String name) async {
    _manager();
    final t = name.trim();
    if (t.isEmpty) return;
    if (company.teams.any((x) => x.toLowerCase() == t.toLowerCase())) {
      throw const LeanError('There is already a team with that name.');
    }
    company.teams.add(t);
    await _save();
  }

  // ---- Helpers ----

  void _need(bool ok) {
    if (!ok) throw const LeanError('You cannot do that.');
  }

  void _active() => _need(me?.status == MemberStatus.active);
  void _manager() {
    _active();
    _need(me!.role.canManage);
  }

  void _award(String personId, int points, String reason, [String? ideaId]) {
    if (person(personId)?.status != MemberStatus.active) return;
    _points.add(
      PointEvent(
        companyId: company.id,
        personId: personId,
        points: points,
        reason: reason,
        at: now(),
        ideaId: ideaId,
      ),
    );
  }

  String _id() =>
      List.generate(16, (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0')).join();

  /// Eight characters with no look-alikes such as 0/O or 1/I.
  String _newCode() {
    const letters = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    return List.generate(8, (_) => letters[_random.nextInt(letters.length)]).join();
  }

  Future<String> _storePhoto(Uint8List bytes) async {
    final id = _id();
    await savePhoto(id, bytes);
    return id;
  }

  Future<void> load() async {
    final raw = (await SharedPreferences.getInstance()).getString(_key);
    if (raw == null) return;
    final j = jsonDecode(raw) as Map<String, dynamic>;
    _companies.addAll([for (final x in j['companies']) Company.fromJson(x)]);
    _people.addAll([for (final x in j['people']) Person.fromJson(x)]);
    _ideas.addAll([for (final x in j['ideas']) Idea.fromJson(x)]);
    _points.addAll([for (final x in j['points']) PointEvent.fromJson(x)]);
    _thanks.addAll([for (final x in j['thanks']) Thanks.fromJson(x)]);
    _meId = j['me'];
    if (j['demoVersion'] != demoVersion && _companies.any((c) => c.id == demoCompanyId)) {
      await _seedDemo();
      await _save();
    }
    notifyListeners();
  }

  Future<void> _save() async {
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode({
        'companies': _companies,
        'people': _people,
        'ideas': _ideas,
        'points': _points,
        'thanks': _thanks,
        'me': _meId,
        'demoVersion': demoVersion,
      }),
    );
  }
}

enum TaskKind { work, reply, chase, join, saving, invite, firstIdea, settings }

/// One thing the signed-in person should do next.
class Task {
  const Task(this.kind, {this.idea, this.person, this.late = false, required this.sortBy});
  final TaskKind kind;
  final Idea? idea;
  final Person? person;
  final bool late;
  final DateTime sortBy;
}

/// Gives every screen the store and rebuilds it when something changes.
class Lean extends InheritedNotifier<LeanStore> {
  const Lean({super.key, required LeanStore store, required super.child}) : super(notifier: store);
  static LeanStore of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<Lean>()!.notifier!;
}

import 'package:material_ui/material_ui.dart';

import 'theme.dart';

enum Role {
  owner('Owner'),
  manager('Manager'),
  employee('Employee');

  const Role(this.label);
  final String label;
  bool get canManage => this != Role.employee;
}

enum MemberStatus { pending, active, removed }

enum IdeaStatus {
  submitted('New', AppColors.blue),
  approved('Approved', AppColors.green),
  inProgress('In progress', AppColors.amber),
  done('Done', AppColors.doneGreen),
  declined('Not this time', AppColors.muted);

  const IdeaStatus(this.label, this.color);
  final String label;
  final Color color;
  bool get isOpen => this != done && this != declined;
}

/// The eight lean wastes, worded for people who have never had lean training.
enum Waste {
  waiting('Waiting', 'People or machines stood idle', Icons.hourglass_bottom),
  motion('Movement', 'Walking, reaching, searching', Icons.directions_walk),
  transport('Transport', 'Moving things further than needed', Icons.forklift),
  defects('Defects', 'Scrap, rework, mistakes', Icons.broken_image_outlined),
  inventory('Too much stock', 'Parts or material piling up', Icons.inventory_2_outlined),
  overproduction('Making too much', 'Ahead of what is needed', Icons.stacked_bar_chart),
  overprocessing('Extra work', 'Steps the customer does not need', Icons.repeat),
  skills('Unused skills', 'Know-how nobody asked for', Icons.psychology_outlined);

  const Waste(this.label, this.hint, this.icon);
  final String label;
  final String hint;
  final IconData icon;
}

enum SavingKind {
  none('No money figure', 'Safety, quality or morale'),
  time('Saves time', 'Minutes saved each time'),
  material('Saves material', 'Less scrap, energy or stock'),
  oneOff('One-off saving', 'A cost avoided once');

  const SavingKind(this.label, this.hint);
  final String label;
  final String hint;
}

DateTime? _date(Object? v) => v == null ? null : DateTime.parse(v as String);

class Company {
  Company({
    required this.id,
    required this.name,
    required this.code,
    this.currency = '£',
    this.hourlyRate = 15,
    this.monthlyGoal = 5,
    this.settingsChecked = false,
    List<String>? teams,
  }) : teams = teams ?? ['Production', 'Warehouse', 'Office'];

  final String id;
  String name;

  /// What staff type to ask to join. A manager still has to approve them.
  String code;
  String currency;
  double hourlyRate;

  /// Shared target: improvements finished each month by the whole company.
  int monthlyGoal;

  /// Whether someone has looked over the goal and labour cost we guessed.
  bool settingsChecked;
  List<String> teams;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'code': code,
    'currency': currency,
    'hourlyRate': hourlyRate,
    'monthlyGoal': monthlyGoal,
    'settingsChecked': settingsChecked,
    'teams': teams,
  };

  factory Company.fromJson(Map<String, dynamic> j) => Company(
    id: j['id'],
    name: j['name'],
    code: j['code'],
    currency: j['currency'],
    hourlyRate: (j['hourlyRate'] as num).toDouble(),
    monthlyGoal: j['monthlyGoal'],
    settingsChecked: j['settingsChecked'] ?? false,
    teams: List<String>.from(j['teams']),
  );
}

class Person {
  Person({
    required this.id,
    required this.companyId,
    required this.name,
    required this.login,
    required this.role,
    required this.status,
    required this.team,
    this.salt = '',
    this.hash = '',
    this.hideName = false,
  });

  final String id;
  final String companyId;
  String name;

  /// Email or username, lower case. Shop-floor staff often have no work email.
  String login;
  Role role;
  MemberStatus status;
  String team;
  String salt;
  String hash;
  bool hideName;

  String get firstName => name.split(' ').first;
  String get initials => name
      .split(' ')
      .where((w) => w.isNotEmpty)
      .take(2)
      .map((w) => w.characters.first.toUpperCase())
      .join();

  Map<String, dynamic> toJson() => {
    'id': id,
    'companyId': companyId,
    'name': name,
    'login': login,
    'role': role.name,
    'status': status.name,
    'team': team,
    'salt': salt,
    'hash': hash,
    'hideName': hideName,
  };

  factory Person.fromJson(Map<String, dynamic> j) => Person(
    id: j['id'],
    companyId: j['companyId'],
    name: j['name'],
    login: j['login'],
    role: Role.values.byName(j['role']),
    status: MemberStatus.values.byName(j['status']),
    team: j['team'],
    salt: j['salt'],
    hash: j['hash'],
    hideName: j['hideName'],
  );
}

class Comment {
  Comment({required this.personId, required this.text, required this.at});
  final String personId;
  final String text;
  final DateTime at;

  Map<String, dynamic> toJson() => {'personId': personId, 'text': text, 'at': at.toIso8601String()};
  factory Comment.fromJson(Map<String, dynamic> j) =>
      Comment(personId: j['personId'], text: j['text'], at: _date(j['at'])!);
}

class Idea {
  Idea({
    required this.id,
    required this.companyId,
    required this.authorId,
    required this.problem,
    required this.fix,
    required this.waste,
    required this.createdAt,
    this.status = IdeaStatus.submitted,
    this.savingKind = SavingKind.none,
    this.estimate = 0,
    this.confirmed,
    this.photoBefore,
    this.photoAfter,
    this.firstReplyAt,
    this.assigneeId,
    this.due,
    this.declineReason,
    this.doneAt,
    List<Comment>? comments,
    Set<String>? backers,
  }) : comments = comments ?? [],
       backers = backers ?? {};

  final String id;
  final String companyId;
  final String authorId;
  final String problem;
  final String fix;
  final Waste waste;
  final DateTime createdAt;
  IdeaStatus status;
  SavingKind savingKind;

  /// First-year saving the author expects.
  double estimate;

  /// First-year saving a manager has checked. Only this counts in totals.
  double? confirmed;
  String? photoBefore;
  String? photoAfter;
  DateTime? firstReplyAt;
  String? assigneeId;
  DateTime? due;
  String? declineReason;
  DateTime? doneAt;
  final List<Comment> comments;
  final Set<String> backers;

  Map<String, dynamic> toJson() => {
    'id': id,
    'companyId': companyId,
    'authorId': authorId,
    'problem': problem,
    'fix': fix,
    'waste': waste.name,
    'createdAt': createdAt.toIso8601String(),
    'status': status.name,
    'savingKind': savingKind.name,
    'estimate': estimate,
    'confirmed': confirmed,
    'photoBefore': photoBefore,
    'photoAfter': photoAfter,
    'firstReplyAt': firstReplyAt?.toIso8601String(),
    'assigneeId': assigneeId,
    'due': due?.toIso8601String(),
    'declineReason': declineReason,
    'doneAt': doneAt?.toIso8601String(),
    'comments': [for (final c in comments) c.toJson()],
    'backers': backers.toList(),
  };

  factory Idea.fromJson(Map<String, dynamic> j) => Idea(
    id: j['id'],
    companyId: j['companyId'],
    authorId: j['authorId'],
    problem: j['problem'],
    fix: j['fix'],
    waste: Waste.values.byName(j['waste']),
    createdAt: _date(j['createdAt'])!,
    status: IdeaStatus.values.byName(j['status']),
    savingKind: SavingKind.values.byName(j['savingKind']),
    estimate: (j['estimate'] as num).toDouble(),
    confirmed: (j['confirmed'] as num?)?.toDouble(),
    photoBefore: j['photoBefore'],
    photoAfter: j['photoAfter'],
    firstReplyAt: _date(j['firstReplyAt']),
    assigneeId: j['assigneeId'],
    due: _date(j['due']),
    declineReason: j['declineReason'],
    doneAt: _date(j['doneAt']),
    comments: [for (final c in j['comments']) Comment.fromJson(c)],
    backers: Set<String>.from(j['backers']),
  );
}

class PointEvent {
  PointEvent({
    required this.companyId,
    required this.personId,
    required this.points,
    required this.reason,
    required this.at,
    this.ideaId,
  });
  final String companyId;
  final String personId;
  final int points;
  final String reason;
  final DateTime at;
  final String? ideaId;

  Map<String, dynamic> toJson() => {
    'companyId': companyId,
    'personId': personId,
    'points': points,
    'reason': reason,
    'at': at.toIso8601String(),
    'ideaId': ideaId,
  };
  factory PointEvent.fromJson(Map<String, dynamic> j) => PointEvent(
    companyId: j['companyId'],
    personId: j['personId'],
    points: j['points'],
    reason: j['reason'],
    at: _date(j['at'])!,
    ideaId: j['ideaId'],
  );
}

class Thanks {
  Thanks({
    required this.companyId,
    required this.fromId,
    required this.toId,
    required this.message,
    required this.at,
  });
  final String companyId;
  final String fromId;
  final String toId;
  final String message;
  final DateTime at;

  Map<String, dynamic> toJson() => {
    'companyId': companyId,
    'fromId': fromId,
    'toId': toId,
    'message': message,
    'at': at.toIso8601String(),
  };
  factory Thanks.fromJson(Map<String, dynamic> j) => Thanks(
    companyId: j['companyId'],
    fromId: j['fromId'],
    toId: j['toId'],
    message: j['message'],
    at: _date(j['at'])!,
  );
}

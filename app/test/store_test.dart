import 'package:flutter_test/flutter_test.dart';
import 'package:lean/models.dart';
import 'package:lean/rules.dart';
import 'package:lean/store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late DateTime time;
  late LeanStore store;

  Future<void> owner([String company = 'Acme', String login = 'boss']) => store.createCompany(
    companyName: company,
    currency: '£',
    name: 'Olive Owner',
    login: login,
    password: 'password1',
  );
  Future<void> join(String code, String login) => store.joinCompany(
    code: code,
    team: 'Production',
    name: 'Eddie Employee',
    login: login,
    password: 'password2',
  );
  Future<Idea> share({double estimate = 100}) => store.shareIdea(
    problem: 'Too much walking',
    fix: 'Move the rack',
    waste: Waste.motion,
    savingKind: SavingKind.material,
    estimate: estimate,
  );
  Future<void> ownerAndEmployee() async {
    await owner();
    final code = store.company.code;
    await join(code, 'eddie');
    await store.signIn('boss', 'password1');
    await store.approvePerson(store.pendingPeople.single);
  }

  final refused = throwsA(isA<LeanError>());

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    time = DateTime(2026, 6, 15, 12);
    store = LeanStore(clock: () => time);
  });

  test('a new member cannot do anything until a manager approves them', () async {
    await owner();
    final code = store.company.code;
    await join('${code.substring(0, 4)}-${code.substring(4).toLowerCase()}', 'eddie');
    expect(store.me!.status, MemberStatus.pending);
    await expectLater(share(), refused);
    await expectLater(store.approvePerson(store.me!), refused);
    await store.signIn('boss', 'password1');
    await store.approvePerson(store.pendingPeople.single);
    await store.signIn('EDDIE ', 'password2');
    await share();
    expect(store.ideas, hasLength(1));
  });

  test('companies cannot see each other', () async {
    await owner();
    final idea = await share();
    await owner('Other Ltd', 'rival');
    expect(store.ideas, isEmpty);
    expect(store.people, hasLength(1));
    expect(() => store.idea(idea.id), throwsStateError);
  });

  test('sign-in rejects wrong passwords, and duplicate logins are refused', () async {
    await owner();
    await store.signOut();
    await expectLater(store.signIn('boss', 'password2'), refused);
    expect(store.me, isNull);
    await expectLater(owner('Another', 'BOSS'), refused);
    await store.openDemo();
    await store.signOut();
    await expectLater(store.signIn('demo-priya', ''), refused);
  });

  test('an old join code stops working', () async {
    await owner();
    final old = store.company.code;
    await store.newJoinCode();
    expect(() => store.findCompany(old), refused);
  });

  test('an idea goes from shared to done, and only the checked saving counts', () async {
    await ownerAndEmployee();
    await store.signIn('eddie', 'password2');
    final eddie = store.me!;
    final i = await share(estimate: 500);
    await expectLater(store.approve(i, assigneeId: eddie.id), refused);
    await expectLater(store.finish(i), refused);

    time = time.add(const Duration(days: 2));
    await store.signIn('boss', 'password1');
    await store.approve(i, assigneeId: eddie.id);
    expect(store.myTotal, Points.firstReplyInTime);
    expect(store.expectedSavings, 500);

    await store.signIn('eddie', 'password2');
    await store.start(i);
    await store.finish(i);
    await expectLater(store.finish(i), refused);
    await expectLater(store.confirmSaving(i, 9999), refused);
    expect(
      store.myTotal,
      Points.ideaShared + Points.ideaApproved + Points.ideaFinishedAuthor + Points.ideaFinishedDoer,
    );
    expect(store.confirmedSavings, 0);

    await store.signIn('boss', 'password1');
    await store.confirmSaving(i, 420);
    expect(store.confirmedSavings, 420);
    expect(store.expectedSavings, 0);
    expect(store.finishedThisMonth(), 1);
    expect(store.engagement.score, 80); // One of two people took part.
  });

  test('declining needs a reason', () async {
    await ownerAndEmployee();
    await store.signIn('eddie', 'password2');
    final i = await share();
    await store.signIn('boss', 'password1');
    await expectLater(store.decline(i, 'no'), refused);
    await store.decline(i, 'We are replacing this line in March.');
    expect(i.status, IdeaStatus.declined);
  });

  test('comment and thank-you points cannot be farmed', () async {
    await ownerAndEmployee();
    final i = await share();
    await store.signIn('eddie', 'password2');
    await store.comment(i, 'Good one');
    await store.comment(i, 'Again');
    expect(store.myTotal, Points.helpfulComment);
    final boss = store.people.firstWhere((p) => p.role == Role.owner);
    await store.sayThanks(boss.id, 'Coffee');
    await expectLater(store.sayThanks(boss.id, 'Coffee'), refused);
    await expectLater(store.sayThanks(store.me!.id, 'Me'), refused);
  });

  test('managers cannot promote themselves or remove an owner', () async {
    await ownerAndEmployee();
    final boss = store.me!;
    final eddie = store.people.firstWhere((p) => p.role == Role.employee);
    await store.setRole(eddie, Role.manager);
    await store.signIn('eddie', 'password2');
    await expectLater(store.setRole(store.me!, Role.owner), refused);
    await expectLater(store.removePerson(boss), refused);
  });

  test('deleting an account erases the person but keeps their idea', () async {
    await ownerAndEmployee();
    await store.signIn('eddie', 'password2');
    await share();
    await store.deleteMyAccount();
    expect(store.me, isNull);
    await expectLater(store.signIn('eddie', 'password2'), refused);
    await store.signIn('boss', 'password1');
    expect(store.displayName(store.ideas.single.authorId), 'Former colleague');
    await expectLater(store.deleteMyAccount(), refused);
    await store.deleteCompany();
    await expectLater(store.signIn('boss', 'password1'), refused);
  });

  test('a hidden name is hidden from colleagues but not from managers', () async {
    await store.openDemo();
    expect(store.displayName('demo-ruth'), 'Ruth Okoro');
    await store.demoViewAs('demo-tom');
    expect(store.displayName('demo-ruth'), 'A colleague');
  });

  test('everything survives a restart', () async {
    await store.openDemo();
    final again = LeanStore(clock: () => time);
    await again.load();
    expect(again.me!.id, store.me!.id);
    expect(again.ideas.map((i) => i.toJson()), store.ideas.map((i) => i.toJson()));
    expect(again.confirmedSavings, store.confirmedSavings);
    expect(again.thanks, hasLength(3));
  });

  test('savings and money', () {
    expect(yearlyTimeSaving(minutesEachTime: 6, timesPerWeek: 10, hourlyRate: 15), 690);
    expect(money(1234567.4, '£'), '£1,234,567');
    expect(money(999, r'$'), r'$999');
    expect(levelFor(0).number, 1);
    expect(levelFor(150).name, 'Improver');
    expect(levelFor(99999).next, isNull);
  });
}

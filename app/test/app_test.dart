import 'package:flutter_test/flutter_test.dart';
import 'package:lean/main.dart';
import 'package:lean/models.dart';
import 'package:lean/store.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<LeanStore> open(WidgetTester t, {double textScale = 1}) async {
    SharedPreferences.setMockInitialValues({});
    t.view
      ..physicalSize = const Size(360 * 3, 740 * 3)
      ..devicePixelRatio = 3;
    t.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearAllTestValues);
    final store = LeanStore();
    await t.pumpWidget(LeanApp(store: store));
    return store;
  }

  Future<void> reach(WidgetTester t, Finder f) async {
    final list = find.descendant(of: find.byType(ListView).last, matching: find.byType(Scrollable));
    await t.scrollUntilVisible(f, 250, scrollable: list.first);
    await t.ensureVisible(f);
    await t.pumpAndSettle();
  }

  testWidgets('set up a company, then share an idea', (t) async {
    final store = await open(t);
    await t.tap(find.text('Set up my company'));
    await t.pumpAndSettle();
    await t.enterText(find.widgetWithText(TextField, 'Company name'), 'Acme');
    await t.enterText(find.widgetWithText(TextField, 'Your name'), 'Olive Owner');
    await t.enterText(find.widgetWithText(TextField, 'Email or username'), 'olive');
    await t.enterText(find.widgetWithText(TextField, 'Password'), 'password1');
    await reach(t, find.text('Create company'));
    await t.tap(find.text('Create company'));
    await t.pumpAndSettle();
    expect(find.text('Hello Olive'), findsOneWidget);

    expect(find.text('Invite your team'), findsOneWidget);
    await t.tap(find.byTooltip('Share an idea'));
    await t.pumpAndSettle();
    await t.tap(find.text('Next'));
    await t.pump(const Duration(milliseconds: 100));
    await t.pump(const Duration(milliseconds: 500));
    expect(find.text('Say what is wrong first.'), findsOneWidget);
    await t.enterText(find.byType(TextField).first, 'Bolts are too far away');
    await t.tap(find.text('Next'));
    await t.pumpAndSettle();
    await t.tap(find.text('Movement'));
    await t.tap(find.text('Next'));
    await t.pumpAndSettle();
    await t.tap(find.text('Share idea'));
    await t.pumpAndSettle();
    expect(find.text('Idea shared'), findsOneWidget);
    expect(find.text('New badge: First spark'), findsOneWidget);
    await t.tap(find.text('Carry on'));
    await t.pumpAndSettle();
    expect(store.ideas.single.problem, 'Bolts are too far away');
    expect(find.text('Hello Olive'), findsOneWidget);
  });

  testWidgets('a manager replies, and an employee finishes, from the To do list', (t) async {
    final store = await open(t);
    await store.openDemo();
    await t.pumpAndSettle();
    final before = store.tasks.length;
    expect(find.text('Reply to Kasia'), findsOneWidget);
    await t.tap(find.text('Read and reply'));
    await t.pumpAndSettle();
    await t.tap(find.text('Approve'));
    await t.pumpAndSettle();
    await t.tap(find.text('Approve idea'));
    await t.pumpAndSettle();
    await t.pageBack();
    await t.pumpAndSettle();
    expect(store.tasks.length, before - 1);

    await store.demoViewAs('demo-dev');
    await t.pumpAndSettle();
    expect(find.text('2 days overdue'), findsOneWidget);
    await t.tap(find.text('Open the job'));
    await t.pumpAndSettle();
    await t.tap(find.text('Mark as done'));
    await t.pumpAndSettle();
    await t.tap(find.text('Mark as done').last);
    await t.pumpAndSettle();
    await t.tap(find.text('Carry on'));
    await t.pumpAndSettle();
    expect(store.idea('demo-idea-9').status, IdeaStatus.done);
  });

  for (final scale in [1.0, 1.6]) {
    testWidgets('every tab and idea fits a small phone at text size $scale', (t) async {
      final store = await open(t, textScale: scale);
      await store.openDemo();
      await t.pumpAndSettle();
      Future<void> tab(String name) async {
        await t.tap(find.text(name).last);
        await t.pumpAndSettle();
      }

      Future<void> toEnd() async {
        await t.fling(find.byType(ListView).last, const Offset(0, -6000), 4000);
        await t.pumpAndSettle();
      }

      for (final who in ['demo-helen', 'demo-tom']) {
        await store.demoViewAs(who);
        await t.pumpAndSettle();
        for (final name in ['Ideas', 'Team', 'Results', 'To do']) {
          await tab(name);
          await toEnd();
        }
        await tab('Ideas');
        await t.tap(find.byTooltip('My profile'));
        await t.pumpAndSettle();
        await toEnd();
        await t.pageBack();
        await t.pumpAndSettle();
      }
      await store.demoViewAs('demo-priya');
      for (final i in store.ideas) {
        await tab('Ideas');
        await reach(t, find.text(i.problem));
        await t.tap(find.text(i.problem));
        await t.pumpAndSettle();
        await toEnd();
        await t.pageBack();
        await t.pumpAndSettle();
        await tab('To do');
      }
    });
  }
}

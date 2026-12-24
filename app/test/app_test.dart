import 'package:flutter_test/flutter_test.dart';
import 'package:lean/main.dart';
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
    await t.scrollUntilVisible(f, 250, scrollable: find.byType(Scrollable).first);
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

    await t.tap(find.text('Share an idea'));
    await t.pumpAndSettle();
    await t.enterText(find.widgetWithText(TextField, 'What is wrong?'), 'Bolts are too far away');
    await reach(t, find.text('Movement'));
    await t.tap(find.text('Movement'));
    await reach(t, find.text('Share idea'));
    await t.tap(find.text('Share idea'));
    await t.pumpAndSettle();
    expect(store.ideas.single.problem, 'Bolts are too far away');
  });

  for (final scale in [1.0, 1.6]) {
    testWidgets('every tab and idea fits a small phone at text size $scale', (t) async {
      final store = await open(t, textScale: scale);
      await store.openDemo();
      await t.pumpAndSettle();
      for (final tab in ['Ideas', 'Team', 'Me', 'Home']) {
        await t.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text(tab)));
        await t.pumpAndSettle();
        await t.fling(find.byType(ListView).first, const Offset(0, -3000), 3000);
        await t.pumpAndSettle();
      }
      for (final i in store.ideas) {
        await t.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Ideas')));
        await t.pumpAndSettle();
        await reach(t, find.text(i.problem));
        await t.tap(find.text(i.problem));
        await t.pumpAndSettle();
        await t.fling(find.byType(ListView).last, const Offset(0, -3000), 3000);
        await t.pumpAndSettle();
        await t.pageBack();
        await t.pumpAndSettle();
        await t.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Home')));
        await t.pumpAndSettle();
      }
    });
  }
}

import 'package:material_ui/material_ui.dart';

import '../store.dart';
import '../theme.dart';
import '../widgets.dart';
import 'idea_new.dart';
import 'ideas.dart';
import 'results.dart';
import 'team.dart';
import 'todo.dart';

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _tab = 0;
  IdeaFilter _filter = IdeaFilter.all;

  @override
  Widget build(BuildContext context) {
    final store = Lean.of(context);
    return PopScope(
      canPop: _tab == 0,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) setState(() => _tab = 0);
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              if (store.isDemo) const _DemoStrip(),
              Expanded(
                child: switch (_tab) {
                  0 => const ToDoTab(),
                  1 => IdeasTab(filter: _filter, onFilter: (f) => setState(() => _filter = f)),
                  2 => const TeamTab(),
                  _ => ResultsTab(
                    onOpenIdeas: (status) => setState(() {
                      _filter = IdeaFilter.forStatus(status);
                      _tab = 1;
                    }),
                  ),
                },
              ),
            ],
          ),
        ),
        bottomNavigationBar: _Bar(
          tab: _tab,
          waiting: store.tasks.length,
          onTab: (i) => setState(() {
            _tab = i;
            _filter = IdeaFilter.all;
          }),
        ),
      ),
    );
  }
}

/// Four places to go, with sharing an idea always in reach in the middle.
class _Bar extends StatelessWidget {
  const _Bar({required this.tab, required this.waiting, required this.onTab});
  final int tab;
  final int waiting;
  final ValueChanged<int> onTab;

  @override
  Widget build(BuildContext context) {
    Widget item(int i, IconData icon, String label, {int count = 0}) {
      final on = tab == i;
      return Expanded(
        child: Semantics(
          button: true,
          selected: on,
          label: count > 0 ? '$label, $count' : label,
          excludeSemantics: true,
          child: InkResponse(
            onTap: () => onTab(i),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Badge(
                  isLabelVisible: count > 0,
                  label: Text('$count'),
                  backgroundColor: AppColors.red,
                  child: Icon(icon, size: 27, color: on ? AppColors.green : AppColors.muted),
                ),
                const SizedBox(height: 3),
                Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: on ? FontWeight.w700 : FontWeight.w500,
                    color: on ? AppColors.green : AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Material(
      color: Colors.white,
      child: SafeArea(
        top: false,
        child: MediaQuery.withClampedTextScaling(
          // Labels sit under icons in a fixed space; the screens still scale fully.
          maxScaleFactor: 1.2,
          child: SizedBox(
            height: 74,
            child: Row(
              children: [
                item(0, Icons.checklist, 'To do', count: waiting),
                item(1, Icons.lightbulb_outline, 'Ideas'),
                Expanded(
                  child: Center(
                    child: Tooltip(
                      message: 'Share an idea',
                      child: Material(
                        color: AppColors.tape,
                        borderRadius: BorderRadius.circular(18),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => openPage(context, const NewIdeaScreen()),
                          child: const SizedBox(
                            width: 62,
                            height: 54,
                            child: Icon(Icons.add, size: 34, color: AppColors.ink),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                item(2, Icons.groups_outlined, 'Team'),
                item(3, Icons.insights, 'Results'),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Lets a tester see the demo company through different people's eyes.
class _DemoStrip extends StatelessWidget {
  const _DemoStrip();

  @override
  Widget build(BuildContext context) {
    final store = Lean.of(context);
    final me = store.me!;
    return Material(
      color: AppColors.ink,
      child: InkWell(
        onTap: () => _switch(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Demo: you are ${me.firstName}, ${me.role.label.toLowerCase()}',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                ),
              ),
              const Text(
                'Change',
                style: TextStyle(color: AppColors.tape, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _switch(BuildContext context) {
    final store = Lean.of(context);
    openSheet<void>(
      context,
      'See the demo as',
      (sheet) => [
        for (final p in store.people)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: PersonAvatar(p),
            title: Text(p.name),
            subtitle: Text('${p.role.label}, ${p.team}'),
            trailing: p.id == store.me!.id ? const Icon(Icons.check) : null,
            onTap: () {
              Navigator.pop(sheet);
              store.demoViewAs(p.id);
            },
          ),
        const SizedBox(height: 12),
        Row(
          children: [
            TextButton(
              onPressed: () {
                Navigator.pop(sheet);
                store.openDemo(reset: true);
              },
              child: const Text('Start the demo again'),
            ),
            const Spacer(),
            TextButton(
              onPressed: () {
                Navigator.pop(sheet);
                store.signOut();
              },
              child: const Text('Leave demo'),
            ),
          ],
        ),
      ],
    );
  }
}

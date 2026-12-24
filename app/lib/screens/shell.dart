import 'package:material_ui/material_ui.dart';

import '../store.dart';
import '../theme.dart';
import '../widgets.dart';
import 'home.dart';
import 'idea_new.dart';
import 'ideas.dart';
import 'me.dart';
import 'team.dart';

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final store = Lean.of(context);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            if (store.isDemo) const _DemoStrip(),
            Expanded(
              child: switch (_tab) {
                0 => HomeTab(onSeeIdeas: () => setState(() => _tab = 1)),
                1 => const IdeasTab(),
                2 => const TeamTab(),
                _ => const MeTab(),
              },
            ),
          ],
        ),
      ),
      floatingActionButton: _tab > 1
          ? null
          : FloatingActionButton.extended(
              backgroundColor: AppColors.tape,
              foregroundColor: AppColors.ink,
              onPressed: () => openPage(context, const NewIdeaScreen()),
              icon: const Icon(Icons.add),
              label: const Text(
                'Share an idea',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.lightbulb_outline), label: 'Ideas'),
          NavigationDestination(icon: Icon(Icons.groups_outlined), label: 'Team'),
          NavigationDestination(icon: Icon(Icons.person_outline), label: 'Me'),
        ],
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
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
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
    openSheet<void>(context, 'See the demo as', (sheet) => [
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
    ]);
  }
}

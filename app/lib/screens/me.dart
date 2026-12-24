import 'package:material_ui/material_ui.dart';

import '../rules.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';
import 'company.dart';

const _awardIcons = {
  'first_idea': Icons.lightbulb,
  'first_win': Icons.construction,
  'doer': Icons.handyman,
  'waste_hunter': Icons.travel_explore,
  'helper': Icons.forum,
  'thankful': Icons.volunteer_activism,
  'saver': Icons.savings,
  'photo': Icons.compare,
};

class MeScreen extends StatelessWidget {
  const MeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = Lean.of(context);
    // Signing out or deleting the account closes this page.
    if (store.me == null) return const Scaffold();
    final me = store.me!;
    final text = Theme.of(context).textTheme;
    final level = levelFor(store.myTotal);
    final awards = store.myAwards;
    return Scaffold(
      appBar: AppBar(title: const Text('My profile')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            Row(
              children: [
                PersonAvatar(me, size: 60),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(me.name, style: text.headlineMedium),
                      Text('${me.role.label}, ${me.team}', style: text.bodyLarge),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Level ${level.number}, ${level.name}', style: text.titleLarge),
                  const SizedBox(height: 10),
                  TapeBar(value: level.progress(store.myTotal), label: 'Progress to next level'),
                  const SizedBox(height: 8),
                  Text(
                    '${store.myTotal} points. Only you can see your points.',
                    style: text.bodySmall,
                  ),
                ],
              ),
            ),
            if (me.role.canManage) ...[
              const SizedBox(height: 10),
              Panel(
                onTap: () => openPage(context, const CompanyScreen()),
                child: Row(
                  children: [
                    const Icon(Icons.factory_outlined, color: AppColors.green),
                    const SizedBox(width: 12),
                    Expanded(child: Text('Company, people and join code', style: text.titleMedium)),
                    const Icon(Icons.chevron_right),
                  ],
                ),
              ),
            ],
            SectionTitle('Badges, ${awards.where((a) => a.earned).length} of ${awards.length}'),
            for (final a in awards) _AwardRow(a),
            const SectionTitle('Recent points'),
            if (store.myPoints.isEmpty) const EmptyNote('Share an idea to earn your first points.'),
            if (store.myPoints.isNotEmpty)
              Panel(
                child: Column(
                  children: [
                    for (final e in store.myPoints.take(6))
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            Expanded(child: Text(e.reason)),
                            Text('+${e.points}', style: text.titleMedium),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            const SectionTitle('Privacy and account'),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Hide my name from colleagues'),
              subtitle: const Text('Managers can still see who you are.'),
              value: me.hideName,
              onChanged: store.setHideName,
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () {
                Navigator.of(context).popUntil((r) => r.isFirst);
                store.signOut();
              },
              child: const Text('Sign out'),
            ),
            if (!store.isDemo) ...[
              const SizedBox(height: 8),
              TextButton(
                style: TextButton.styleFrom(foregroundColor: AppColors.red),
                onPressed: () async {
                  final yes = await confirm(
                    context,
                    'Delete your account?',
                    'Your name, sign-in, points and thank-yous are erased. Ideas you shared stay with '
                        'the company without your name. This cannot be undone.',
                    'Delete account',
                  );
                  if (!yes || !context.mounted) return;
                  final navigator = Navigator.of(context);
                  if (await attempt(context, store.deleteMyAccount)) {
                    navigator.popUntil((r) => r.isFirst);
                  }
                },
                child: const Text('Delete my account'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AwardRow extends StatelessWidget {
  const _AwardRow(this.award);
  final Award award;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: ShapeDecoration(
            color: award.earned ? AppColors.tape : AppColors.line,
            shape: const StadiumBorder(),
          ),
          child: Icon(
            award.earned ? _awardIcons[award.id] : Icons.lock_outline,
            color: award.earned ? AppColors.ink : AppColors.muted,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(award.name, style: Theme.of(context).textTheme.titleMedium),
              Text(award.how, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
        Text(
          award.earned ? 'Earned' : '${award.progress} / ${award.target}',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: award.earned ? AppColors.doneGreen : AppColors.muted,
          ),
        ),
      ],
    ),
  );
}

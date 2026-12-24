import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../rules.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';
import 'company.dart';

class HomeTab extends StatelessWidget {
  const HomeTab({super.key, required this.onSeeIdeas});
  final VoidCallback onSeeIdeas;

  @override
  Widget build(BuildContext context) {
    final store = Lean.of(context);
    final me = store.me!;
    final text = Theme.of(context).textTheme;
    final manages = me.role.canManage;
    final waiting = store.awaitingReply;
    final checks = store.awaitingSavingCheck;
    final jobs = store.ideas
        .where((i) =>
            i.assigneeId == me.id &&
            (i.status == IdeaStatus.approved || i.status == IdeaStatus.inProgress))
        .toList();
    final mine = store.ideas.where((i) => i.authorId == me.id).toList();
    final level = levelFor(store.myTotal);
    final done = store.finishedThisMonth();
    final goal = store.company.monthlyGoal;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        Text('Hello ${me.firstName}', style: text.headlineLarge),
        Text(store.company.name, style: text.bodyLarge!.copyWith(color: AppColors.muted)),
        const SizedBox(height: 16),
        Panel(
          color: AppColors.green,
          padding: 20,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Saved together in the last 12 months',
                style: TextStyle(color: Colors.white, fontSize: 16),
              ),
              const SizedBox(height: 10),
              SavingsCounter(amount: store.confirmedSavings, currency: store.company.currency),
              const SizedBox(height: 10),
              Text(
                store.expectedSavings > 0
                    ? '${money(store.expectedSavings, store.company.currency)} more expected from '
                          'approved ideas, not yet checked'
                    : 'Only savings checked by a manager are counted',
                style: const TextStyle(color: Colors.white),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                done >= goal
                    ? 'Goal reached: $done improvements finished this month'
                    : '$done of $goal improvements finished this month',
                style: text.titleMedium,
              ),
              const SizedBox(height: 10),
              TapeBar(value: done / goal, label: 'Monthly goal'),
            ],
          ),
        ),
        if (manages && store.pendingPeople.isNotEmpty) ...[
          const SectionTitle('Asking to join'),
          Panel(
            onTap: () => openPage(context, const CompanyScreen()),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    store.pendingPeople.map((p) => p.name).join(', '),
                    style: text.titleMedium,
                  ),
                ),
                const Icon(Icons.chevron_right),
              ],
            ),
          ),
        ],
        if (manages) ...[
          const SectionTitle('Ideas waiting for your reply'),
          if (waiting.isEmpty) const EmptyNote('Nothing is waiting. Everyone has had a reply.'),
          for (final i in waiting) IdeaCard(i, showWait: true),
          if (checks.isNotEmpty) ...[
            const SectionTitle('Savings to check'),
            for (final i in checks) IdeaCard(i),
          ],
        ],
        if (jobs.isNotEmpty) ...[
          const SectionTitle('Yours to get done'),
          for (final i in jobs) IdeaCard(i),
        ],
        SectionTitle('Your ideas', action: 'See all ideas', onAction: onSeeIdeas),
        if (mine.isEmpty)
          const EmptyNote('Seen something that wastes time or material? Share your first idea.'),
        for (final i in mine.take(3)) IdeaCard(i),
        const SectionTitle('Your progress'),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Level ${level.number}, ${level.name}', style: text.titleMedium),
              const SizedBox(height: 10),
              TapeBar(value: level.progress(store.myTotal), label: 'Progress to next level'),
              const SizedBox(height: 8),
              Text(
                level.next == null
                    ? '${store.myTotal} points, top level'
                    : '${store.myTotal} points, ${level.next! - store.myTotal} to the next level',
                style: text.bodySmall,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../rules.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';
import 'company.dart';
import 'idea_detail.dart';
import 'idea_new.dart';

/// The first screen: what this person should do next, and nothing that
/// competes with it.
class ToDoTab extends StatelessWidget {
  const ToDoTab({super.key});

  @override
  Widget build(BuildContext context) {
    final store = Lean.of(context);
    final text = Theme.of(context).textTheme;
    final tasks = store.tasks;
    final late = tasks.where((t) => t.late).length;
    final mine = store.ideas.where((i) => i.authorId == store.me!.id).take(3).toList();
    final done = store.finishedThisMonth();
    final goal = store.company.monthlyGoal;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        PageHeader(
          'Hello ${store.me!.firstName}',
          subtitle: tasks.isEmpty
              ? 'You are all caught up'
              : '${tasks.length} ${tasks.length == 1 ? 'thing' : 'things'} to do'
                    '${late > 0 ? ', $late late' : ''}',
        ),
        if (tasks.isEmpty) const _AllClear() else _NextTask(_TaskView.of(context, tasks.first)),
        if (tasks.length > 1) ...[
          const SectionTitle('After that'),
          Panel(
            padding: 0,
            child: Column(
              children: [
                for (final (n, t) in tasks.skip(1).indexed) ...[
                  if (n > 0) const Divider(indent: 68),
                  _TaskRow(_TaskView.of(context, t)),
                ],
              ],
            ),
          ),
        ],
        const SectionTitle('This month together'),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TapeBar(value: done / goal, label: 'Monthly goal', height: 20),
              const SizedBox(height: 10),
              Text(
                done >= goal
                    ? 'Goal reached, $done improvements finished'
                    : '$done of $goal improvements finished',
                style: text.titleMedium,
              ),
            ],
          ),
        ),
        if (mine.isNotEmpty) ...[
          const SectionTitle('Your latest ideas'),
          for (final i in mine) IdeaCard(i),
        ],
      ],
    );
  }
}

/// How a task reads and what tapping it does.
class _TaskView {
  const _TaskView(this.icon, this.title, this.detail, this.note, this.button, this.late, this.open);
  final IconData icon;
  final String title;
  final String detail;
  final String note;
  final String button;
  final bool late;
  final VoidCallback open;

  factory _TaskView.of(BuildContext context, Task t) {
    final store = Lean.of(context);
    final i = t.idea;
    final n = store.now();
    void openIdea() => openPage(context, IdeaDetailScreen(ideaId: i!.id));
    String days(int d) => '$d ${d == 1 ? 'day' : 'days'}';
    String due() {
      if (i!.due == null) return 'No due date';
      final d = DateTime(
        i.due!.year,
        i.due!.month,
        i.due!.day,
      ).difference(DateTime(n.year, n.month, n.day)).inDays;
      return d < 0 ? '${days(-d)} overdue' : (d == 0 ? 'Due today' : 'Due in ${days(d)}');
    }

    switch (t.kind) {
      case TaskKind.reply:
        final w = n.difference(i!.createdAt).inDays;
        final who = i.authorId == store.me!.id
            ? 'Decide on your own idea'
            : 'Reply to ${store.person(i.authorId)?.firstName ?? 'an idea'}';
        return _TaskView(
          Icons.reply,
          who,
          i.problem,
          w == 0 ? 'Shared today' : 'Waiting ${days(w)}',
          'Read and reply',
          t.late,
          openIdea,
        );
      case TaskKind.work:
        final started = i!.status == IdeaStatus.inProgress;
        return _TaskView(
          Icons.handyman_outlined,
          started ? 'Finish this' : 'Get this started',
          i.fix.isEmpty ? i.problem : i.fix,
          due(),
          'Open the job',
          t.late,
          openIdea,
        );
      case TaskKind.chase:
        return _TaskView(
          Icons.notifications_active_outlined,
          'Check in with ${store.person(i!.assigneeId)?.firstName ?? 'the team'}',
          i.fix.isEmpty ? i.problem : i.fix,
          due(),
          'Open the job',
          true,
          openIdea,
        );
      case TaskKind.saving:
        return _TaskView(
          Icons.price_check,
          'Check a saving',
          i!.problem,
          'About ${money(i.estimate, store.company.currency)} estimated',
          'Check it',
          false,
          openIdea,
        );
      case TaskKind.join:
        return _TaskView(
          Icons.person_add_alt,
          'Let ${t.person!.firstName} in?',
          '${t.person!.name} wants to join ${t.person!.team}',
          'Asking to join',
          'Decide',
          false,
          () => openPage(context, const CompanyScreen()),
        );
      case TaskKind.invite:
        return _TaskView(
          Icons.group_add_outlined,
          'Invite your team',
          'Share your company code so people can join.',
          'Getting started',
          'Show the code',
          false,
          () => openPage(context, const CompanyScreen()),
        );
      case TaskKind.firstIdea:
        return _TaskView(
          Icons.lightbulb_outline,
          'Share your first idea',
          'What slowed you down or went in the bin this week?',
          'Takes under a minute',
          'Share an idea',
          false,
          () => openPage(context, const NewIdeaScreen()),
        );
      case TaskKind.settings:
        return _TaskView(
          Icons.tune,
          'Check your company settings',
          'We guessed a monthly goal and an hourly labour cost.',
          'Makes savings accurate',
          'Open settings',
          false,
          () => openPage(context, const CompanyScreen()),
        );
    }
  }
}

class _NextTask extends StatelessWidget {
  const _NextTask(this.t);
  final _TaskView t;

  @override
  Widget build(BuildContext context) => Panel(
    color: AppColors.green,
    padding: 20,
    onTap: t.open,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(t.late ? Icons.warning_amber_rounded : t.icon, color: AppColors.tape),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                t.note,
                style: const TextStyle(
                  color: AppColors.tape,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          t.title,
          style: const TextStyle(
            fontFamily: displayFont,
            fontSize: 34,
            height: 1.05,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          t.detail,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 17, height: 1.35, color: Colors.white),
        ),
        const SizedBox(height: 18),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.tape,
            foregroundColor: AppColors.ink,
          ),
          onPressed: t.open,
          child: Text(t.button),
        ),
      ],
    ),
  );
}

class _TaskRow extends StatelessWidget {
  const _TaskRow(this.t);
  final _TaskView t;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return InkWell(
      onTap: t.open,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: t.late ? AppColors.redTint : AppColors.greenTint,
              foregroundColor: t.late ? AppColors.red : AppColors.green,
              child: Icon(t.icon, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t.title, style: text.titleMedium),
                  Text(t.detail, maxLines: 1, overflow: TextOverflow.ellipsis),
                  Text(
                    t.note,
                    style: text.bodySmall!.copyWith(
                      color: t.late ? AppColors.red : AppColors.muted,
                      fontWeight: t.late ? FontWeight.w700 : null,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.muted),
          ],
        ),
      ),
    );
  }
}

class _AllClear extends StatelessWidget {
  const _AllClear();

  @override
  Widget build(BuildContext context) => Panel(
    color: AppColors.greenTint,
    padding: 20,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.task_alt, size: 40, color: AppColors.green),
        const SizedBox(height: 10),
        Text('Nothing is waiting on you', style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 4),
        const Text('Good time to look around for the next thing worth fixing.'),
      ],
    ),
  );
}

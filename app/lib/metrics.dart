import 'models.dart';
import 'rules.dart';

/// What happened between two moments. Used for one period and the one before.
class PeriodStats {
  const PeriodStats({
    required this.saved,
    required this.shared,
    required this.finished,
    required this.replyDays,
    required this.takingPart,
  });
  final double saved;
  final int shared;
  final int finished;

  /// Average days to a first reply, or null when nothing was answered.
  final double? replyDays;

  /// Share of today's people who did something, 0 to 1.
  final double takingPart;
}

PeriodStats statsFor({
  required List<Person> people,
  required List<Idea> ideas,
  required List<Thanks> thanks,
  required DateTime from,
  required DateTime to,
}) {
  bool within(DateTime? d) => d != null && d.isAfter(from) && !d.isAfter(to);
  final finished = ideas.where((i) => i.status == IdeaStatus.done && within(i.doneAt)).toList();
  final waits = [
    for (final i in ideas)
      if (within(i.firstReplyAt)) i.firstReplyAt!.difference(i.createdAt).inMinutes / 1440,
  ];
  final active = tookPart(people: people, ideas: ideas, thanks: thanks, from: from, to: to);
  return PeriodStats(
    saved: finished.fold(0, (s, i) => s + (i.confirmed ?? 0)),
    shared: ideas.where((i) => within(i.createdAt)).length,
    finished: finished.length,
    replyDays: waits.isEmpty ? null : waits.reduce((a, b) => a + b) / waits.length,
    takingPart: people.isEmpty ? 0 : active.length / people.length,
  );
}

class MonthSaving {
  const MonthSaving(this.month, this.amount);
  final DateTime month;
  final double amount;
}

/// Confirmed savings by the month the work was finished, oldest first.
List<MonthSaving> savingsByMonth(List<Idea> ideas, DateTime now, {int months = 6}) => [
  for (var back = months - 1; back >= 0; back--)
    () {
      final m = DateTime(now.year, now.month - back);
      return MonthSaving(
        m,
        ideas
            .where(
              (i) =>
                  i.status == IdeaStatus.done &&
                  i.doneAt!.year == m.year &&
                  i.doneAt!.month == m.month,
            )
            .fold<double>(0, (s, i) => s + (i.confirmed ?? 0)),
      );
    }(),
];

/// Kinds of waste reported since [from], most common first.
List<(Waste, int)> wasteCounts(List<Idea> ideas, DateTime from) {
  final out = [
    for (final w in Waste.values)
      (w, ideas.where((i) => i.waste == w && i.createdAt.isAfter(from)).length),
  ].where((e) => e.$2 > 0).toList();
  out.sort((a, b) => b.$2.compareTo(a.$2));
  return out;
}

bool isOverdue(Idea i, DateTime now) =>
    (i.status == IdeaStatus.approved || i.status == IdeaStatus.inProgress) &&
    i.due != null &&
    i.due!.isBefore(now);

bool isReplyLate(Idea i, DateTime now) =>
    i.status == IdeaStatus.submitted && now.difference(i.createdAt) > replyTarget;

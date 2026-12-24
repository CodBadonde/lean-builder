import 'models.dart';

/// Scoring and savings rules in one place, so they can move to the server
/// unchanged and be explained to customers.
abstract final class Points {
  static const ideaShared = 5;
  static const ideaApproved = 10;
  static const ideaFinishedAuthor = 30;
  static const ideaFinishedDoer = 30;
  static const firstReplyInTime = 5;
  static const helpfulComment = 2;
  static const thanked = 5;
}

/// A manager reply inside this window earns points and counts in the score.
const replyTarget = Duration(days: 7);

const workingWeeksPerYear = 46;

double yearlyTimeSaving({
  required double minutesEachTime,
  required double timesPerWeek,
  required double hourlyRate,
}) => minutesEachTime / 60 * timesPerWeek * workingWeeksPerYear * hourlyRate;

double yearlyMaterialSaving(double costPerWeek) => costPerWeek * workingWeeksPerYear;

class Level {
  const Level(this.number, this.name, this.from, this.next);
  final int number;
  final String name;
  final int from;

  /// Points needed for the next level, or null at the top.
  final int? next;

  double progress(int points) => next == null ? 1 : (points - from) / (next! - from);
}

const _levels = [
  (0, 'Spotter'),
  (50, 'Fixer'),
  (150, 'Improver'),
  (350, 'Problem solver'),
  (700, 'Lean leader'),
  (1200, 'Kaizen champion'),
];

Level levelFor(int points) {
  var i = _levels.length - 1;
  while (i > 0 && points < _levels[i].$1) {
    i--;
  }
  return Level(
    i + 1,
    _levels[i].$2,
    _levels[i].$1,
    i + 1 < _levels.length ? _levels[i + 1].$1 : null,
  );
}

class Award {
  const Award(this.id, this.name, this.how, this.progress, this.target);
  final String id;
  final String name;
  final String how;
  final int progress;
  final int target;
  bool get earned => progress >= target;
}

List<Award> awardsFor(Person p, List<Idea> ideas, List<Thanks> thanks) {
  final mine = ideas.where((i) => i.authorId == p.id).toList();
  final finished = mine.where((i) => i.status == IdeaStatus.done).toList();
  final delivered = ideas.where((i) => i.assigneeId == p.id && i.status == IdeaStatus.done).length;
  final saved = finished.fold<double>(0, (s, i) => s + (i.confirmed ?? 0));
  final helped = ideas
      .where((i) => i.authorId != p.id && i.comments.any((c) => c.personId == p.id))
      .length;
  return [
    Award('first_idea', 'First spark', 'Share your first idea', mine.length, 1),
    Award('first_win', 'Made it happen', 'Have an idea finished', finished.length, 1),
    Award('doer', 'Safe hands', 'Finish 3 improvements assigned to you', delivered, 3),
    Award(
      'waste_hunter',
      'Waste hunter',
      'Spot 4 different kinds of waste',
      mine.map((i) => i.waste).toSet().length,
      4,
    ),
    Award('helper', 'Good colleague', 'Comment on 5 ideas from other people', helped, 5),
    Award(
      'thankful',
      'Thank-you giver',
      'Thank 3 different colleagues',
      thanks.where((t) => t.fromId == p.id).map((t) => t.toId).toSet().length,
      3,
    ),
    Award('saver', 'Thousand club', 'Reach 1,000 in confirmed savings', saved.floor(), 1000),
    Award(
      'photo',
      'Before and after',
      'Finish an idea with both photos',
      finished.where((i) => i.photoBefore != null && i.photoAfter != null).length,
      1,
    ),
  ];
}

/// Current members who shared, finished, commented or thanked in a period.
Set<String> tookPart({
  required List<Person> people,
  required List<Idea> ideas,
  required List<Thanks> thanks,
  required DateTime from,
  required DateTime to,
}) {
  bool within(DateTime? d) => d != null && d.isAfter(from) && !d.isAfter(to);
  return <String>{
    for (final i in ideas) ...[
      if (within(i.createdAt)) i.authorId,
      if (within(i.doneAt)) ?i.assigneeId,
      for (final c in i.comments)
        if (within(c.at)) c.personId,
    ],
    for (final t in thanks)
      if (within(t.at)) t.fromId,
  }.intersection(people.map((p) => p.id).toSet());
}

/// Company engagement, 0 to 100, over the last 90 days. Every part is a
/// share rather than a count, so a firm of 8 can beat a firm of 200.
/// Draft formula for the annual prizes.
class Engagement {
  const Engagement({required this.takingPart, required this.replied, required this.finished});
  final double takingPart;
  final double replied;
  final double finished;

  int get score => (100 * (0.4 * takingPart + 0.3 * replied + 0.3 * finished)).round();
}

Engagement engagementFor({
  required List<Person> people,
  required List<Idea> ideas,
  required List<Thanks> thanks,
  required DateTime now,
}) {
  final since = now.subtract(const Duration(days: 90));
  final recent = ideas.where((i) => i.createdAt.isAfter(since)).toList();
  final active = tookPart(people: people, ideas: ideas, thanks: thanks, from: since, to: now);

  // Ideas still inside the reply window have not missed it yet.
  final due = recent
      .where((i) => i.firstReplyAt != null || now.difference(i.createdAt) > replyTarget)
      .toList();
  final inTime = due
      .where(
        (i) => i.firstReplyAt != null && i.firstReplyAt!.difference(i.createdAt) <= replyTarget,
      )
      .length;
  final accepted = recent
      .where((i) => i.status != IdeaStatus.submitted && i.status != IdeaStatus.declined)
      .toList();
  final done = accepted.where((i) => i.status == IdeaStatus.done).length;
  double share(int a, int b) => b == 0 ? 0 : a / b;
  return Engagement(
    takingPart: share(active.length, people.length),
    replied: share(inTime, due.length),
    finished: share(done, accepted.length),
  );
}

String money(double v, String currency) {
  final digits = v.round().abs().toString();
  final out = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) out.write(',');
    out.write(digits[i]);
  }
  return '${v.round() < 0 ? '-' : ''}$currency$out';
}

String ago(DateTime at, DateTime now) {
  final d = now.difference(at);
  if (d.inMinutes < 1) return 'just now';
  if (d.inHours < 1) return '${d.inMinutes} min ago';
  if (d.inDays < 1) return '${d.inHours} h ago';
  if (d.inDays == 1) return 'yesterday';
  return '${d.inDays} days ago';
}

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec', //
];
String monthName(DateTime d) => _months[d.month - 1];
String shortDate(DateTime d) => '${d.day} ${_months[d.month - 1]}';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../metrics.dart';
import '../models.dart';
import '../rules.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';

/// Everyone sees what the company has saved. Owners and managers also see how
/// well ideas are being handled.
class ResultsTab extends StatefulWidget {
  const ResultsTab({super.key, required this.onOpenIdeas});

  /// Opens the ideas list on a status, or on late work when null.
  final void Function(IdeaStatus? status) onOpenIdeas;

  @override
  State<ResultsTab> createState() => _ResultsTabState();
}

class _ResultsTabState extends State<ResultsTab> {
  int _days = 90;

  @override
  Widget build(BuildContext context) {
    final store = Lean.of(context);
    final now = store.now();
    final manages = store.me!.role.canManage;
    final currency = store.company.currency;
    final ideas = store.ideas;
    final wins = ideas.where((i) => i.status == IdeaStatus.done).toList()
      ..sort((a, b) => b.doneAt!.compareTo(a.doneAt!));
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        const PageHeader('Results'),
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
              SavingsCounter(amount: store.confirmedSavings, currency: currency),
              const SizedBox(height: 10),
              Text(
                store.expectedSavings > 0
                    ? '${money(store.expectedSavings, currency)} more expected, not yet checked'
                    : 'Only savings checked by a manager are counted',
                style: const TextStyle(color: Colors.white),
              ),
            ],
          ),
        ),
        const SectionTitle('Savings each month'),
        Panel(child: _SavingsChart(savingsByMonth(ideas, now), currency)),
        if (manages) ..._management(context, store, now),
        const SectionTitle('Latest wins'),
        if (wins.isEmpty) const EmptyNote('Finished improvements will show up here.'),
        for (final i in wins.take(3)) IdeaCard(i),
      ],
    );
  }

  List<Widget> _management(BuildContext context, LeanStore store, DateTime now) {
    final text = Theme.of(context).textTheme;
    final currency = store.company.currency;
    final from = now.subtract(Duration(days: _days));
    final s = store.stats(from, now);
    final before = store.stats(from.subtract(Duration(days: _days)), from);
    final hasBefore = store.ideas.any((i) => i.createdAt.isBefore(from));
    final ideas = store.ideas;
    final late = ideas.where((i) => isReplyLate(i, now) || isOverdue(i, now)).length;
    int count(IdeaStatus st) => ideas.where((i) => i.status == st).length;
    final wastes = wasteCounts(ideas, from);

    String change(num a, num b, [String Function(num)? show]) {
      if (!hasBefore) return 'No earlier figure yet';
      final f = show ?? (n) => '${n.round()}';
      return f(a) == f(b) ? 'Same as before' : '${f(b)} in the period before';
    }

    return [
      SectionTitle(
        'How we are doing',
        action: 'Copy summary',
        onAction: () => _copy(context, store, s),
      ),
      SegmentedButton<int>(
        segments: const [
          ButtonSegment(value: 30, label: Text('30 days')),
          ButtonSegment(value: 90, label: Text('90 days')),
          ButtonSegment(value: 365, label: Text('12 months')),
        ],
        selected: {_days},
        showSelectedIcon: false,
        onSelectionChanged: (v) => setState(() => _days = v.first),
      ),
      const SizedBox(height: 12),
      _TileGrid([
        _Tile(
          'Saved',
          money(s.saved, currency),
          change(s.saved, before.saved, (n) => money(n.toDouble(), currency)),
        ),
        _Tile('Improvements finished', '${s.finished}', change(s.finished, before.finished)),
        _Tile('Ideas shared', '${s.shared}', change(s.shared, before.shared)),
        _Tile(
          'Average time to reply',
          s.replyDays == null ? 'None yet' : _days1(s.replyDays!),
          s.replyDays == null
              ? 'No ideas answered'
              : before.replyDays == null
              ? 'Aim for under ${replyTarget.inDays} days'
              : change(s.replyDays!, before.replyDays!, (n) => _days1(n.toDouble())),
          alert: s.replyDays != null && s.replyDays! > replyTarget.inDays,
        ),
        _Tile(
          'People taking part',
          '${(s.takingPart * 100).round()}%',
          '${(s.takingPart * store.people.length).round()} of ${store.people.length} people',
        ),
        _Tile(
          'Running late',
          '$late',
          late == 0 ? 'Nothing is late' : 'Tap to see them',
          alert: late > 0,
          onTap: late == 0 ? null : () => widget.onOpenIdeas(null),
        ),
      ]),
      const SectionTitle('Where ideas are now'),
      Panel(
        child: _Bars([
          for (final st in [
            IdeaStatus.submitted,
            IdeaStatus.approved,
            IdeaStatus.inProgress,
            IdeaStatus.done,
          ])
            (
              st == IdeaStatus.submitted ? 'Waiting for a reply' : st.label,
              count(st),
              () => widget.onOpenIdeas(st),
            ),
        ]),
      ),
      const SectionTitle('What people say is wasted'),
      if (wastes.isEmpty)
        const EmptyNote('No ideas in this period.')
      else
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Bars([for (final (w, n) in wastes) (w.label, n, null)]),
              const SizedBox(height: 6),
              Text('Number of ideas about each kind of waste', style: text.bodySmall),
            ],
          ),
        ),
      const SectionTitle('Teams'),
      Panel(
        child: Table(
          columnWidths: const {0: FlexColumnWidth(2)},
          defaultVerticalAlignment: TableCellVerticalAlignment.middle,
          children: [
            TableRow(
              children: [
                Text('Team', style: text.bodySmall),
                Text('Taking part', style: text.bodySmall, textAlign: TextAlign.end),
                Text('Finished', style: text.bodySmall, textAlign: TextAlign.end),
              ],
            ),
            for (final t in store.company.teams)
              () {
                final members = store.people.where((p) => p.team == t).toList();
                final active = tookPart(
                  people: members,
                  ideas: ideas,
                  thanks: store.thanks,
                  from: from,
                  to: now,
                );
                final done = ideas.where(
                  (i) =>
                      i.status == IdeaStatus.done &&
                      i.doneAt!.isAfter(from) &&
                      store.person(i.authorId)?.team == t,
                );
                return TableRow(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Text(t, style: text.titleMedium),
                    ),
                    Text('${active.length} of ${members.length}', textAlign: TextAlign.end),
                    Text('${done.length}', style: text.titleMedium, textAlign: TextAlign.end),
                  ],
                );
              }(),
          ],
        ),
      ),
    ];
  }

  static String _days1(double d) =>
      d < 0.95 ? 'Under a day' : '${d.toStringAsFixed(1).replaceAll('.0', '')} days';

  void _copy(BuildContext context, LeanStore store, PeriodStats s) {
    final c = store.company;
    final period = _days == 365 ? '12 months' : '$_days days';
    attempt(
      context,
      () => Clipboard.setData(
        ClipboardData(
          text:
              '${c.name}, last $period\n'
              'Saved: ${money(s.saved, c.currency)} (checked by a manager)\n'
              'Improvements finished: ${s.finished}\n'
              'Ideas shared: ${s.shared}\n'
              'Average time to reply: ${s.replyDays == null ? 'none answered' : _days1(s.replyDays!)}\n'
              'People taking part: ${(s.takingPart * 100).round()}%',
        ),
      ),
      done: 'Summary copied. Paste it into an email or message.',
    );
  }
}

class _Tile {
  const _Tile(this.label, this.value, this.note, {this.alert = false, this.onTap});
  final String label;
  final String value;
  final String note;
  final bool alert;
  final VoidCallback? onTap;
}

class _TileGrid extends StatelessWidget {
  const _TileGrid(this.tiles);
  final List<_Tile> tiles;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    Widget cell(_Tile t) => Panel(
      padding: 14,
      onTap: t.onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(t.label),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              children: [
                if (t.alert)
                  const Padding(
                    padding: EdgeInsets.only(right: 6),
                    child: Icon(Icons.warning_amber_rounded, color: AppColors.red),
                  ),
                Text(t.value, style: text.headlineLarge!.copyWith(fontSize: 34)),
              ],
            ),
          ),
          const SizedBox(height: 2),
          Text(t.note, style: text.bodySmall),
        ],
      ),
    );
    return Column(
      children: [
        for (var i = 0; i < tiles.length; i += 2)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: cell(tiles[i])),
                  const SizedBox(width: 10),
                  Expanded(child: cell(tiles[i + 1])),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Six months of savings. Tap a month to read its figure.
class _SavingsChart extends StatefulWidget {
  const _SavingsChart(this.months, this.currency);
  final List<MonthSaving> months;
  final String currency;

  @override
  State<_SavingsChart> createState() => _SavingsChartState();
}

class _SavingsChartState extends State<_SavingsChart> {
  int? _picked;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final months = widget.months;
    final picked = _picked ?? months.length - 1;
    final top = months.fold<double>(0, (m, e) => e.amount > m ? e.amount : m);
    final m = months[picked];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(money(m.amount, widget.currency), style: text.headlineMedium),
        Text(
          picked == months.length - 1
              ? '${monthName(m.month)} so far'
              : '${monthName(m.month)} ${m.month.year}',
          style: text.bodySmall,
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            for (final (n, e) in months.indexed)
              Expanded(
                child: Semantics(
                  button: true,
                  label: '${monthName(e.month)}, ${money(e.amount, widget.currency)} saved',
                  excludeSemantics: true,
                  child: InkWell(
                    onTap: () => setState(() => _picked = n),
                    child: Column(
                      children: [
                        SizedBox(
                          height: 120,
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              width: 24,
                              height: top == 0 ? 2 : 2 + 118 * e.amount / top,
                              decoration: BoxDecoration(
                                color: n == picked ? AppColors.green : const Color(0xFF9CC4B5),
                                borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                              ),
                            ),
                          ),
                        ),
                        Container(height: 1, color: AppColors.line),
                        const SizedBox(height: 6),
                        Text(
                          monthName(e.month),
                          style: text.bodySmall!.copyWith(
                            color: n == picked ? AppColors.ink : null,
                            fontWeight: n == picked ? FontWeight.w700 : null,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Horizontal bars with the count written at the end of each row.
class _Bars extends StatelessWidget {
  const _Bars(this.rows);
  final List<(String, int, VoidCallback?)> rows;

  @override
  Widget build(BuildContext context) {
    final top = rows.fold<int>(1, (m, r) => r.$2 > m ? r.$2 : m);
    return Column(
      children: [
        for (final (label, n, open) in rows)
          InkWell(
            onTap: open,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(label)),
                      Text('$n', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
                      if (open != null)
                        const Icon(Icons.chevron_right, color: AppColors.muted, size: 20),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: n == 0 ? 0.01 : n / top,
                      child: Container(
                        height: 10,
                        decoration: BoxDecoration(
                          color: n == 0 ? AppColors.line : AppColors.green,
                          borderRadius: const BorderRadius.horizontal(right: Radius.circular(4)),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

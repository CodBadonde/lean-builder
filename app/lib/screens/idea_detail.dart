import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../metrics.dart';
import '../models.dart';
import '../rules.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';

class IdeaDetailScreen extends StatefulWidget {
  const IdeaDetailScreen({super.key, required this.ideaId});
  final String ideaId;
  @override
  State<IdeaDetailScreen> createState() => _IdeaDetailScreenState();
}

class _IdeaDetailScreenState extends State<IdeaDetailScreen> {
  final _comment = TextEditingController();

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = Lean.of(context);
    final text = Theme.of(context).textTheme;
    final i = store.idea(widget.ideaId);
    final currency = store.company.currency;
    final backed = i.backers.contains(store.me!.id);
    final actions = _actions(context, store, i);
    final late = isOverdue(i, store.now()) || isReplyLate(i, store.now());
    return Scaffold(
      appBar: AppBar(title: StatusTag(i.status, late: late)),
      // What to do next stays in reach however long the page is.
      bottomNavigationBar: actions.isEmpty
          ? null
          : Material(
              color: Colors.white,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      for (final (n, a) in actions.indexed) ...[
                        if (n > 0) const SizedBox(width: 10),
                        Expanded(child: a),
                      ],
                    ],
                  ),
                ),
              ),
            ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            Text(i.problem, style: text.headlineMedium),
            const SizedBox(height: 8),
            Text(
              '${store.displayName(i.authorId)} · ${i.waste.label} · ${ago(i.createdAt, store.now())}',
              style: text.bodySmall,
            ),
            if (i.photoBefore != null || i.photoAfter != null) ...[
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (i.photoBefore != null)
                    Expanded(child: StoredPhoto(i.photoBefore!, label: 'Before')),
                  if (i.photoBefore != null && i.photoAfter != null) const SizedBox(width: 10),
                  if (i.photoAfter != null)
                    Expanded(child: StoredPhoto(i.photoAfter!, label: 'After')),
                ],
              ),
            ],
            if (i.fix.isNotEmpty) ...[
              const SectionTitle('Suggested fix'),
              Text(i.fix, style: text.bodyLarge),
            ],
            const SizedBox(height: 16),
            Panel(
              child: Column(
                children: [IdeaTrack(i.status), const SizedBox(height: 12), _Journey(i)],
              ),
            ),
            if (i.savingKind != SavingKind.none) ...[
              const SizedBox(height: 10),
              Panel(
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        i.confirmed == null
                            ? 'First-year saving, estimated'
                            : 'First-year saving, checked by a manager',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(money(i.confirmed ?? i.estimate, currency), style: text.headlineMedium),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            SectionTitle(
              'Comments',
              action: backed ? 'Backed' : 'Back this idea',
              onAction: () => attempt(context, () => store.toggleBacking(i)),
            ),
            if (i.backers.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  '${i.backers.length} ${i.backers.length == 1 ? 'person backs' : 'people back'} '
                  'this idea',
                  style: text.bodySmall,
                ),
              ),
            for (final c in i.comments)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Panel(
                  child: SizedBox(
                    width: double.infinity,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(c.text),
                        const SizedBox(height: 4),
                        Text(
                          '${store.displayName(c.personId)} · ${ago(c.at, store.now())}',
                          style: text.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            TextField(
              controller: _comment,
              minLines: 1,
              maxLines: 4,
              maxLength: 300,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: 'Add a comment',
                counterText: '',
                suffixIcon: IconButton(
                  tooltip: 'Send comment',
                  icon: const Icon(Icons.send),
                  onPressed: () async {
                    if (await attempt(context, () => store.comment(i, _comment.text))) {
                      _comment.clear();
                    }
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _actions(BuildContext context, LeanStore store, Idea i) {
    final manages = store.me!.role.canManage;
    if (i.status == IdeaStatus.submitted && manages) {
      return [
        OutlinedButton(
          onPressed: () => openSheet<void>(context, 'Not this time', (_) => [_DeclineForm(i)]),
          child: const Text('Not this time'),
        ),
        FilledButton(
          onPressed: () => openSheet<void>(context, 'Approve this idea', (_) => [_ApproveForm(i)]),
          child: const Text('Approve'),
        ),
      ];
    }
    if (store.canWorkOn(i) &&
        (i.status == IdeaStatus.approved || i.status == IdeaStatus.inProgress)) {
      return [
        if (i.status == IdeaStatus.approved) ...[
          OutlinedButton(
            onPressed: () => attempt(context, () => store.start(i)),
            child: const Text('Start work'),
          ),
        ],
        FilledButton(
          onPressed: () => openSheet<void>(context, 'Mark as done', (_) => [_FinishForm(i)]),
          child: const Text('Mark as done'),
        ),
      ];
    }
    if (i.status == IdeaStatus.done &&
        i.savingKind != SavingKind.none &&
        i.confirmed == null &&
        manages) {
      return [
        FilledButton(
          onPressed: () => openSheet<void>(context, 'Check the saving', (_) => [_SavingForm(i)]),
          child: const Text('Check the saving'),
        ),
      ];
    }
    return const [];
  }
}

/// Where the idea has got to, and who has it now.
class _Journey extends StatelessWidget {
  const _Journey(this.i);
  final Idea i;

  @override
  Widget build(BuildContext context) {
    final store = Lean.of(context);
    final who = store.displayName(i.assigneeId);
    final waited = store.now().difference(i.createdAt).inDays;
    final late = i.due != null && i.status.isOpen && i.due!.isBefore(store.now());
    final steps = <(String, bool, Color)>[
      ('Shared on ${shortDate(i.createdAt)}', true, AppColors.blue),
      if (i.status == IdeaStatus.declined)
        ('Not this time: ${i.declineReason}', true, AppColors.muted)
      else ...[
        if (i.status == IdeaStatus.submitted)
          (
            waited == 0 ? 'Waiting for a manager to reply' : 'No decision yet after $waited days',
            false,
            waited > replyTarget.inDays ? AppColors.red : AppColors.blue,
          )
        else
          ('Approved', true, AppColors.green),
        if (i.status == IdeaStatus.approved || i.status == IdeaStatus.inProgress)
          (
            '${i.status == IdeaStatus.inProgress ? '$who ${who == 'You' ? 'are' : 'is'} working on it' : 'With ${who == 'You' ? 'you' : who} to start'}'
                '${i.due == null ? '' : ', ${late ? 'was due' : 'due'} ${shortDate(i.due!)}'}',
            i.status == IdeaStatus.inProgress,
            late ? AppColors.red : AppColors.amber,
          ),
        if (i.status == IdeaStatus.done)
          (
            'Finished by ${who == 'You' ? 'you' : who} on ${shortDate(i.doneAt!)}',
            true,
            AppColors.doneGreen,
          ),
      ],
    ];
    return Column(
      children: [
        for (final s in steps)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  s.$2 ? Icons.check_circle : Icons.radio_button_unchecked,
                  color: s.$3,
                  size: 22,
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(s.$1, style: Theme.of(context).textTheme.bodyLarge)),
              ],
            ),
          ),
      ],
    );
  }
}

Future<void> _closeAfter(BuildContext context, Future<void> Function() action, String done) async {
  if (await attempt(context, action, done: done) && context.mounted) Navigator.pop(context);
}

class _ApproveForm extends StatefulWidget {
  const _ApproveForm(this.idea);
  final Idea idea;
  @override
  State<_ApproveForm> createState() => _ApproveFormState();
}

class _ApproveFormState extends State<_ApproveForm> {
  String? _who;
  DateTime? _due;

  @override
  Widget build(BuildContext context) {
    final store = Lean.of(context);
    final active = store.people;
    _who ??= active.any((p) => p.id == widget.idea.authorId) ? widget.idea.authorId : store.me!.id;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<String>(
          initialValue: _who,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Who will get it done?'),
          items: [for (final p in active) DropdownMenuItem(value: p.id, child: Text(p.name))],
          onChanged: (v) => _who = v,
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          icon: const Icon(Icons.event_outlined),
          label: Text(_due == null ? 'Set a due date' : 'Due ${shortDate(_due!)}'),
          onPressed: () async {
            final today = store.now();
            final d = await showDatePicker(
              context: context,
              initialDate: _due ?? today.add(const Duration(days: 14)),
              firstDate: today,
              lastDate: today.add(const Duration(days: 730)),
            );
            // Due by the end of the chosen day.
            if (d != null) setState(() => _due = DateTime(d.year, d.month, d.day, 23, 59));
          },
        ),
        const SizedBox(height: 16),
        ActionButton(
          'Approve idea',
          () => _closeAfter(
            context,
            () => store.approve(widget.idea, assigneeId: _who!, due: _due),
            'Approved. ${store.person(widget.idea.authorId)?.firstName ?? 'They'} earned '
            '${Points.ideaApproved} points.',
          ),
        ),
      ],
    );
  }
}

class _DeclineForm extends StatefulWidget {
  const _DeclineForm(this.idea);
  final Idea idea;
  @override
  State<_DeclineForm> createState() => _DeclineFormState();
}

class _DeclineFormState extends State<_DeclineForm> {
  final _reason = TextEditingController();
  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      TextField(
        controller: _reason,
        minLines: 3,
        maxLines: 6,
        maxLength: 500,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(
          labelText: 'Why not?',
          helperText: 'They will see this. A clear reason keeps ideas coming.',
        ),
      ),
      const SizedBox(height: 12),
      ActionButton(
        'Send reply',
        () => _closeAfter(
          context,
          () => Lean.of(context).decline(widget.idea, _reason.text),
          'Reply sent.',
        ),
      ),
    ],
  );
}

class _FinishForm extends StatefulWidget {
  const _FinishForm(this.idea);
  final Idea idea;
  @override
  State<_FinishForm> createState() => _FinishFormState();
}

class _FinishFormState extends State<_FinishForm> {
  Uint8List? _photo;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Text('A photo of the result helps others copy it.'),
      const SizedBox(height: 12),
      PhotoField(
        label: 'Take an after photo',
        photo: _photo,
        onChanged: (p) => setState(() => _photo = p),
      ),
      const SizedBox(height: 16),
      ActionButton('Mark as done', () async {
        final ok = await celebrate(
          context,
          () => Lean.of(context).finish(widget.idea, photo: _photo),
          title: 'That is one less thing slowing us down',
          body:
              '${Points.ideaFinishedAuthor} points to the person who spotted it and '
              '${Points.ideaFinishedDoer} to the person who fixed it.',
        );
        if (ok && context.mounted) Navigator.pop(context);
      }),
    ],
  );
}

class _SavingForm extends StatefulWidget {
  const _SavingForm(this.idea);
  final Idea idea;
  @override
  State<_SavingForm> createState() => _SavingFormState();
}

class _SavingFormState extends State<_SavingForm> {
  late final _amount = TextEditingController(text: widget.idea.estimate.round().toString());
  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = Lean.of(context);
    return Column(
      children: [
        TextField(
          controller: _amount,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: 'Real first-year saving',
            prefixText: store.company.currency,
            helperText: 'Change the estimate if the result was different. This goes in the total.',
          ),
        ),
        const SizedBox(height: 16),
        ActionButton('Confirm saving', () async {
          final v = parseNumber(_amount.text);
          final ok = await celebrate(
            context,
            () async {
              if (v == null) throw const LeanError('Enter an amount, such as 1200.');
              await store.confirmSaving(widget.idea, v);
            },
            title: '${money(v ?? 0, store.company.currency)} saved',
            body: 'Checked and added to what you have all saved together.',
          );
          if (ok && context.mounted) Navigator.pop(context);
        }),
      ],
    );
  }
}

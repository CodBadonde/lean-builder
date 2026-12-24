import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../rules.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';

/// Shared goals and thank-yous. There is no ranking of individuals on purpose.
class TeamTab extends StatelessWidget {
  const TeamTab({super.key});

  @override
  Widget build(BuildContext context) {
    final store = Lean.of(context);
    final text = Theme.of(context).textTheme;
    final e = store.engagement;
    // Someone who hides their name is left out of the list colleagues pick from.
    final others = store.people
        .where((p) => p.id != store.me!.id && store.displayName(p.id) == p.name)
        .toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        Text('Team', style: text.headlineLarge),
        const SizedBox(height: 16),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text('Company engagement score', style: text.titleLarge)),
                  Text('${e.score}', style: text.headlineLarge),
                  Text(' / 100', style: text.bodyLarge),
                ],
              ),
              const SizedBox(height: 14),
              _Part('People taking part', e.takingPart),
              _Part('Ideas answered within a week', e.replied),
              _Part('Approved ideas finished', e.finished),
              Text(
                'Last 90 days. Shares, not totals, so small companies have the same chance.',
                style: text.bodySmall,
              ),
            ],
          ),
        ),
        const SectionTitle('Finished this month'),
        Panel(
          child: Column(
            children: [
              for (final t in store.company.teams)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  child: Row(
                    children: [
                      Expanded(child: Text(t, style: text.titleMedium)),
                      Text('${store.finishedThisMonth(t)}', style: text.titleLarge),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SectionTitle('Thank-yous'),
        FilledButton.icon(
          onPressed: others.isEmpty
              ? null
              : () => openSheet<void>(context, 'Say thank you', (_) => [_ThanksForm(others)]),
          icon: const Icon(Icons.volunteer_activism_outlined),
          label: const Text('Thank a colleague'),
        ),
        const SizedBox(height: 12),
        if (store.thanks.isEmpty)
          EmptyNote(others.isEmpty
              ? 'Once colleagues join, you can thank them here.'
              : 'No thank-yous yet. Start with someone who helped you this week.'),
        for (final t in store.thanks.take(30))
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Panel(
              child: Row(
                children: [
                  PersonAvatar(
                    store.person(t.toId)!,
                    anonymous: store.displayName(t.toId) == 'A colleague',
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(t.message, style: text.titleMedium),
                        Text(
                          '${store.displayName(t.fromId)} to ${store.displayName(t.toId)} · '
                          '${ago(t.at, store.now())}',
                          style: text.bodySmall,
                        ),
                      ],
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

class _Part extends StatelessWidget {
  const _Part(this.label, this.value);
  final String label;
  final double value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Column(
      children: [
        Row(
          children: [
            Expanded(child: Text(label)),
            Text('${(value * 100).round()}%', style: const TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: value,
            minHeight: 9,
            color: AppColors.green,
            backgroundColor: AppColors.line,
          ),
        ),
      ],
    ),
  );
}

class _ThanksForm extends StatefulWidget {
  const _ThanksForm(this.people);
  final List<Person> people;
  @override
  State<_ThanksForm> createState() => _ThanksFormState();
}

class _ThanksFormState extends State<_ThanksForm> {
  final _message = TextEditingController();
  String? _to;

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      DropdownButtonFormField<String>(
        initialValue: _to,
        isExpanded: true,
        decoration: const InputDecoration(labelText: 'Who helped?'),
        items: [for (final p in widget.people) DropdownMenuItem(value: p.id, child: Text(p.name))],
        onChanged: (v) => _to = v,
      ),
      const SizedBox(height: 12),
      TextField(
        controller: _message,
        minLines: 2,
        maxLines: 4,
        maxLength: 200,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(labelText: 'What did they do?'),
      ),
      ActionButton('Send thank you', () async {
        final ok = await attempt(context, () async {
          if (_to == null) throw const LeanError('Pick who you are thanking.');
          await Lean.of(context).sayThanks(_to!, _message.text);
        }, done: 'Thank you sent.');
        if (ok && context.mounted) Navigator.pop(context);
      }),
    ],
  );
}

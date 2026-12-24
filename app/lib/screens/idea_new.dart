import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../rules.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';

class NewIdeaScreen extends StatefulWidget {
  const NewIdeaScreen({super.key});
  @override
  State<NewIdeaScreen> createState() => _NewIdeaScreenState();
}

class _NewIdeaScreenState extends State<NewIdeaScreen> {
  final _problem = TextEditingController();
  final _fix = TextEditingController();
  final _a = TextEditingController();
  final _b = TextEditingController();
  Uint8List? _photo;
  Waste? _waste;
  SavingKind _kind = SavingKind.none;

  @override
  void dispose() {
    for (final c in [_problem, _fix, _a, _b]) {
      c.dispose();
    }
    super.dispose();
  }

  double _estimate(LeanStore store) {
    final a = parseNumber(_a.text) ?? 0;
    final b = parseNumber(_b.text) ?? 0;
    return switch (_kind) {
      SavingKind.none => 0,
      SavingKind.time => yearlyTimeSaving(
        minutesEachTime: a,
        timesPerWeek: b,
        hourlyRate: store.company.hourlyRate,
      ),
      SavingKind.material => yearlyMaterialSaving(a),
      SavingKind.oneOff => a,
    };
  }

  Widget _number(TextEditingController c, String label, {String? prefix}) => TextField(
    controller: c,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    decoration: InputDecoration(labelText: label, prefixText: prefix),
    onChanged: (_) => setState(() {}),
  );

  @override
  Widget build(BuildContext context) {
    final store = Lean.of(context);
    final text = Theme.of(context).textTheme;
    final currency = store.company.currency;
    final estimate = _estimate(store);
    const gap = SizedBox(height: 16);
    return Scaffold(
      appBar: AppBar(title: const Text('Share an idea')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            TextField(
              controller: _problem,
              minLines: 2,
              maxLines: 5,
              maxLength: 500,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'What is wrong?',
                hintText: 'We walk to the far store for bolts ten times a shift',
              ),
            ),
            PhotoField(
              label: 'Take a photo',
              photo: _photo,
              onChanged: (p) => setState(() => _photo = p),
            ),
            gap,
            TextField(
              controller: _fix,
              minLines: 2,
              maxLines: 5,
              maxLength: 500,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'How could we fix it?',
                helperText: 'Not sure? Leave it blank and the team can help.',
              ),
            ),
            const SectionTitle('What is being wasted?'),
            LayoutBuilder(
              builder: (_, box) => Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final w in Waste.values)
                    SizedBox(
                      width: (box.maxWidth - 8) / 2,
                      child: _WasteTile(
                        waste: w,
                        selected: _waste == w,
                        onTap: () => setState(() => _waste = w),
                      ),
                    ),
                ],
              ),
            ),
            const SectionTitle('What could it save?'),
            DropdownButtonFormField<SavingKind>(
              initialValue: _kind,
              isExpanded: true,
              decoration: InputDecoration(helperText: _kind.hint),
              items: [
                for (final k in SavingKind.values)
                  DropdownMenuItem(
                    value: k,
                    child: Text(k.label),
                  ),
              ],
              onChanged: (k) => setState(() {
                _kind = k!;
                _a.clear();
                _b.clear();
              }),
            ),
            if (_kind == SavingKind.time) ...[
              gap,
              Row(
                children: [
                  Expanded(child: _number(_a, 'Minutes each time')),
                  const SizedBox(width: 10),
                  Expanded(child: _number(_b, 'Times a week')),
                ],
              ),
            ],
            if (_kind == SavingKind.material) ...[
              gap,
              _number(_a, 'Cost saved each week', prefix: currency),
            ],
            if (_kind == SavingKind.oneOff) ...[
              gap,
              _number(_a, 'Cost avoided', prefix: currency),
            ],
            if (estimate > 0) ...[
              gap,
              Panel(
                color: AppColors.greenTint,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('About ${money(estimate, currency)} in the first year',
                        style: text.titleLarge),
                    if (_kind == SavingKind.time)
                      Text(
                        'Based on ${money(store.company.hourlyRate, currency)} an hour and '
                        '$workingWeeksPerYear working weeks. A manager checks the real figure later.',
                      )
                    else
                      const Text('A rough guess is fine. A manager checks the real figure later.'),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 28),
            ActionButton('Share idea', () async {
              if (_waste == null) {
                await attempt(context, () async => throw const LeanError('Pick what is being wasted.'));
                return;
              }
              final ok = await attempt(
                context,
                () => store.shareIdea(
                  problem: _problem.text,
                  fix: _fix.text,
                  waste: _waste!,
                  savingKind: _kind,
                  estimate: estimate,
                  photo: _photo,
                ),
                done: 'Idea shared. You earned ${Points.ideaShared} points.',
              );
              if (ok && context.mounted) Navigator.pop(context);
            }),
          ],
        ),
      ),
    );
  }
}

class _WasteTile extends StatelessWidget {
  const _WasteTile({required this.waste, required this.selected, required this.onTap});
  final Waste waste;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    button: true,
    child: Material(
      color: selected ? AppColors.tape : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: selected ? AppColors.ink : AppColors.line, width: selected ? 2 : 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 116),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(waste.icon, color: AppColors.ink),
                const SizedBox(height: 6),
                Text(waste.label, style: Theme.of(context).textTheme.titleMedium),
                Text(waste.hint, style: const TextStyle(fontSize: 14, color: AppColors.ink)),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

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
  int _step = 0;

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

  void _go(int step) {
    FocusScope.of(context).unfocus();
    setState(() => _step = step);
  }

  Future<void> _share(LeanStore store) async {
    final ok = await celebrate(
      context,
      () => store.shareIdea(
        problem: _problem.text,
        fix: _fix.text,
        waste: _waste!,
        savingKind: _kind,
        estimate: _estimate(store),
        photo: _photo,
      ),
      title: 'Idea shared',
      body:
          'You earned ${Points.ideaShared} points. A manager will reply, and you can follow it '
          'on your To do screen.',
    );
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final store = Lean.of(context);
    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _go(_step - 1);
      },
      child: Scaffold(
        appBar: AppBar(title: Text('Step ${_step + 1} of 3')),
        // Rises with the keyboard, so Next is always in reach.
        bottomNavigationBar: Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
          child: Material(
            color: Colors.white,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: switch (_step) {
                  0 => ActionButton('Next', () async {
                    if (await attempt(context, () async {
                      if (_problem.text.trim().isEmpty) {
                        throw const LeanError('Say what is wrong first.');
                      }
                    })) {
                      _go(1);
                    }
                  }),
                  1 => ActionButton('Next', () async {
                    if (await attempt(context, () async {
                      if (_waste == null) throw const LeanError('Pick what is being wasted.');
                    })) {
                      _go(2);
                    }
                  }),
                  _ => ActionButton('Share idea', () => _share(store)),
                },
              ),
            ),
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TapeBar(value: (_step + 1) / 3, label: 'Progress', height: 12),
              ),
              Expanded(
                child: ListView(
                  key: ValueKey(_step),
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
                  children: switch (_step) {
                    0 => _whatIsWrong(),
                    1 => _whatIsWasted(),
                    _ => _howToFix(store),
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _question(String q) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Text(q, style: Theme.of(context).textTheme.headlineLarge),
  );

  List<Widget> _whatIsWrong() => [
    _question('What is wrong?'),
    TextField(
      controller: _problem,
      minLines: 4,
      maxLines: 6,
      maxLength: 500,
      textCapitalization: TextCapitalization.sentences,
      decoration: const InputDecoration(
        hintText: 'We walk to the far store for bolts ten times a shift',
        counterText: '',
      ),
    ),
    const SizedBox(height: 14),
    PhotoField(label: 'Take a photo', photo: _photo, onChanged: (p) => setState(() => _photo = p)),
  ];

  List<Widget> _whatIsWasted() => [
    _question('What is being wasted?'),
    LayoutBuilder(
      builder: (_, box) => Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final w in Waste.values)
            SizedBox(
              width: (box.maxWidth - 10) / 2,
              child: _WasteTile(
                waste: w,
                selected: _waste == w,
                onTap: () => setState(() => _waste = w),
              ),
            ),
        ],
      ),
    ),
  ];

  List<Widget> _howToFix(LeanStore store) {
    final text = Theme.of(context).textTheme;
    final currency = store.company.currency;
    final estimate = _estimate(store);
    const gap = SizedBox(height: 14);
    return [
      _question('How could we fix it?'),
      TextField(
        controller: _fix,
        minLines: 3,
        maxLines: 6,
        maxLength: 500,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(
          hintText: 'Not sure? Leave this blank and the team can help.',
          counterText: '',
        ),
      ),
      const SectionTitle('Would it save money?'),
      const Text('A rough guess is fine, or skip this.'),
      const SizedBox(height: 10),
      Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          for (final k in SavingKind.values)
            ChoiceChip(
              label: Text(k.label),
              selected: _kind == k,
              showCheckmark: false,
              onSelected: (_) => setState(() {
                _kind = k;
                _a.clear();
                _b.clear();
              }),
            ),
        ],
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
      if (_kind == SavingKind.oneOff) ...[gap, _number(_a, 'Cost avoided', prefix: currency)],
      if (estimate > 0) ...[
        gap,
        Panel(
          color: AppColors.greenTint,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('About ${money(estimate, currency)} in the first year', style: text.titleLarge),
              Text(
                _kind == SavingKind.time
                    ? 'Based on ${money(store.company.hourlyRate, currency)} an hour and '
                          '$workingWeeksPerYear working weeks. A manager checks the real figure later.'
                    : 'A manager checks the real figure later.',
              ),
            ],
          ),
        ),
      ],
    ];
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

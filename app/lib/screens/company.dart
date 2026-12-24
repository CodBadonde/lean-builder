import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../rules.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';

class CompanyScreen extends StatelessWidget {
  const CompanyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = Lean.of(context);
    // The company can disappear under this screen when it is deleted.
    if (store.me == null) return const Scaffold();
    final c = store.company;
    final isOwner = store.me!.role == Role.owner;
    final text = Theme.of(context).textTheme;
    final code = '${c.code.substring(0, 4)}-${c.code.substring(4)}';
    return Scaffold(
      appBar: AppBar(title: Text(c.name)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            Panel(
              color: AppColors.green,
              padding: 20,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Company code', style: TextStyle(color: Colors.white, fontSize: 16)),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: SelectableText(
                      code,
                      style: const TextStyle(
                        fontFamily: displayFont,
                        fontSize: 46,
                        fontWeight: FontWeight.w700,
                        color: AppColors.tape,
                      ),
                    ),
                  ),
                  const Text(
                    'Staff use this to ask to join. Nobody gets in until a manager approves them.',
                    style: TextStyle(color: Colors.white),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    children: [
                      TextButton.icon(
                        style: TextButton.styleFrom(foregroundColor: Colors.white),
                        onPressed: () => attempt(
                          context,
                          () => Clipboard.setData(ClipboardData(text: code)),
                          done: 'Code copied.',
                        ),
                        icon: const Icon(Icons.copy),
                        label: const Text('Copy'),
                      ),
                      TextButton.icon(
                        style: TextButton.styleFrom(foregroundColor: Colors.white),
                        onPressed: () => attempt(
                          context,
                          store.newJoinCode,
                          done: 'New code made. The old one has stopped working.',
                        ),
                        icon: const Icon(Icons.refresh),
                        label: const Text('Make a new code'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (store.pendingPeople.isNotEmpty) ...[
              const SectionTitle('Asking to join'),
              for (final p in store.pendingPeople)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.name, style: text.titleMedium),
                        Text('${p.team}, ${p.login}', style: text.bodySmall),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton(
                                onPressed: () => attempt(
                                  context,
                                  () => store.approvePerson(p),
                                  done: '${p.firstName} can now use the app.',
                                ),
                                child: const Text('Approve'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => attempt(
                                  context,
                                  () => store.removePerson(p),
                                  done: 'Request turned down.',
                                ),
                                child: const Text('Turn down'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
            ],
            SectionTitle('People, ${store.people.length}'),
            for (final p in store.people)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: PersonAvatar(p),
                title: Text(p.name),
                subtitle: Text('${p.role.label}, ${p.team}'),
                trailing: _canChange(store, p) ? const Icon(Icons.more_horiz) : null,
                onTap: _canChange(store, p) ? () => _personSheet(context, p) : null,
              ),
            SectionTitle('Teams', action: 'Add team', onAction: () => _addTeam(context)),
            Text(c.teams.join(', '), style: text.bodyLarge),
            SectionTitle('Settings', action: 'Change', onAction: () => _settings(context)),
            Text(
              'Goal: ${c.monthlyGoal} improvements finished a month\n'
              'Hourly labour cost for estimates: ${c.currency}${_plain(c.hourlyRate)}',
              style: text.bodyLarge,
            ),
            if (isOwner && !store.isDemo) ...[
              const SizedBox(height: 28),
              TextButton(
                style: TextButton.styleFrom(foregroundColor: AppColors.red),
                onPressed: () async {
                  final yes = await confirm(
                    context,
                    'Delete ${c.name}?',
                    'Every account, idea, photo and saving in this company is erased. '
                        'This cannot be undone.',
                    'Delete company',
                  );
                  if (yes && context.mounted) {
                    Navigator.of(context).popUntil((r) => r.isFirst);
                    await store.deleteCompany();
                  }
                },
                child: const Text('Delete company'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  static bool _canChange(LeanStore s, Person p) =>
      p.id != s.me!.id &&
      (s.me!.role == Role.owner || (s.me!.role == Role.manager && p.role == Role.employee));

  static String _plain(double v) => v == v.roundToDouble() ? '${v.round()}' : v.toStringAsFixed(2);

  void _personSheet(BuildContext context, Person p) {
    final store = Lean.of(context);
    openSheet<void>(
      context,
      p.name,
      (sheet) => [
        if (store.me!.role == Role.owner)
          for (final r in Role.values)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(r.label),
              subtitle: Text(switch (r) {
                Role.owner => 'Everything, including roles and deleting the company',
                Role.manager => 'Reply to ideas, check savings, approve people',
                Role.employee => 'Share ideas, comment, finish work given to them',
              }),
              trailing: p.role == r ? const Icon(Icons.check) : null,
              onTap: () {
                Navigator.pop(sheet);
                attempt(context, () => store.setRole(p, r));
              },
            ),
        if (p.role != Role.owner)
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.red),
            onPressed: () async {
              Navigator.pop(sheet);
              final yes = await confirm(
                context,
                'Remove ${p.name}?',
                'They lose access straight away and their details are erased. Their ideas stay.',
                'Remove',
              );
              if (yes && context.mounted) await attempt(context, () => store.removePerson(p));
            },
            child: const Text('Remove from company'),
          ),
      ],
    );
  }

  void _addTeam(BuildContext context) =>
      openSheet<void>(context, 'Add a team', (_) => [const _TeamForm()]);

  void _settings(BuildContext context) =>
      openSheet<void>(context, 'Settings', (_) => [const _SettingsForm()]);
}

class _TeamForm extends StatefulWidget {
  const _TeamForm();
  @override
  State<_TeamForm> createState() => _TeamFormState();
}

class _TeamFormState extends State<_TeamForm> {
  final _name = TextEditingController();
  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      TextField(
        controller: _name,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(labelText: 'Team name'),
      ),
      const SizedBox(height: 16),
      ActionButton('Add team', () async {
        final ok = await attempt(context, () => Lean.of(context).addTeam(_name.text));
        if (ok && context.mounted) Navigator.pop(context);
      }),
    ],
  );
}

class _SettingsForm extends StatefulWidget {
  const _SettingsForm();
  @override
  State<_SettingsForm> createState() => _SettingsFormState();
}

class _SettingsFormState extends State<_SettingsForm> {
  final _rate = TextEditingController();
  final _goal = TextEditingController();
  bool _filled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_filled) return;
    _filled = true;
    final c = Lean.of(context).company;
    _rate.text = CompanyScreen._plain(c.hourlyRate);
    _goal.text = '${c.monthlyGoal}';
  }

  @override
  void dispose() {
    _rate.dispose();
    _goal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = Lean.of(context);
    return Column(
      children: [
        TextField(
          controller: _goal,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Improvements to finish each month'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _rate,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: 'Hourly labour cost',
            prefixText: store.company.currency,
            helperText: 'Used to turn time into money, over $workingWeeksPerYear working weeks.',
          ),
        ),
        const SizedBox(height: 16),
        ActionButton('Save', () async {
          final ok = await attempt(context, () async {
            final rate = parseNumber(_rate.text);
            final goal = int.tryParse(_goal.text.trim());
            if (rate == null || rate == 0 || goal == null || goal < 1) {
              throw const LeanError('Enter a goal of at least 1 and an hourly cost above 0.');
            }
            await store.updateCompany(hourlyRate: rate, monthlyGoal: goal);
          }, done: 'Settings saved.');
          if (ok && context.mounted) Navigator.pop(context);
        }),
      ],
    );
  }
}

import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = Lean.of(context);
    return Scaffold(
      backgroundColor: AppColors.green,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight),
              child: IntrinsicHeight(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Padding(
                      padding: EdgeInsets.fromLTRB(24, 32, 24, 28),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Lean Builder',
                            style: TextStyle(
                              color: AppColors.tape,
                              fontSize: 19,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(height: 48),
                          Text(
                            'The people doing the work know how to fix it.',
                            style: TextStyle(
                              fontFamily: displayFont,
                              fontWeight: FontWeight.w700,
                              fontSize: 46,
                              height: 1.02,
                              color: Colors.white,
                            ),
                          ),
                          SizedBox(height: 16),
                          Text(
                            'Share an idea in seconds, see it through, and count what it saves.',
                            style: TextStyle(fontSize: 18, height: 1.35, color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                    const TapeBar(value: 1, label: 'Decoration', height: 18),
                    Expanded(
                      child: Container(
                        color: AppColors.concrete,
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            FilledButton(
                              onPressed: () => openPage(context, const CreateCompanyScreen()),
                              child: const Text('Set up my company'),
                            ),
                            const SizedBox(height: 10),
                            OutlinedButton(
                              onPressed: () => openPage(context, const JoinScreen()),
                              child: const Text('Join with a company code'),
                            ),
                            const SizedBox(height: 10),
                            TextButton(
                              onPressed: () => openPage(context, const SignInScreen()),
                              child: const Text('Sign in'),
                            ),
                            const Divider(height: 28),
                            TextButton.icon(
                              onPressed: store.openDemo,
                              icon: const Icon(Icons.factory_outlined),
                              label: const Text('Look around a demo company'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

const _testNote =
    'Test version: everything stays on this phone and is not backed up. '
    'Please do not enter real company or personal information yet.';

class _FormPage extends StatelessWidget {
  const _FormPage({required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          for (final c in children) Padding(padding: const EdgeInsets.only(bottom: 16), child: c),
        ],
      ),
    ),
  );
}

class _TestNote extends StatelessWidget {
  const _TestNote();
  @override
  Widget build(BuildContext context) =>
      const Panel(color: AppColors.tapeTint, child: Text(_testNote));
}

class _Field extends StatelessWidget {
  const _Field(
    this.controller,
    this.label, {
    this.helper,
    this.hints,
    this.caps = TextCapitalization.none,
    this.keyboard,
  });
  final TextEditingController controller;
  final String label;
  final String? helper;
  final List<String>? hints;
  final TextCapitalization caps;
  final TextInputType? keyboard;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    textCapitalization: caps,
    keyboardType: keyboard,
    autofillHints: hints,
    autocorrect: false,
    textInputAction: TextInputAction.next,
    decoration: InputDecoration(labelText: label, helperText: helper),
  );
}

class _PasswordField extends StatefulWidget {
  const _PasswordField(this.controller, {this.isNew = false});
  final TextEditingController controller;
  final bool isNew;

  @override
  State<_PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<_PasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) => TextField(
    controller: widget.controller,
    obscureText: _hidden,
    autofillHints: [widget.isNew ? AutofillHints.newPassword : AutofillHints.password],
    decoration: InputDecoration(
      labelText: 'Password',
      helperText: widget.isNew ? 'At least 8 characters' : null,
      suffixIcon: IconButton(
        tooltip: _hidden ? 'Show password' : 'Hide password',
        onPressed: () => setState(() => _hidden = !_hidden),
        icon: Icon(_hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined),
      ),
    ),
  );
}

void _backToStart(BuildContext context) => Navigator.of(context).popUntil((r) => r.isFirst);

class CreateCompanyScreen extends StatefulWidget {
  const CreateCompanyScreen({super.key});
  @override
  State<CreateCompanyScreen> createState() => _CreateCompanyScreenState();
}

class _CreateCompanyScreenState extends State<CreateCompanyScreen> {
  final _company = TextEditingController();
  final _name = TextEditingController();
  final _login = TextEditingController();
  final _password = TextEditingController();
  String _currency = '£';

  @override
  void dispose() {
    for (final c in [_company, _name, _login, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _FormPage(
    title: 'Set up my company',
    children: [
      const _TestNote(),
      _Field(_company, 'Company name', caps: TextCapitalization.words),
      SegmentedButton<String>(
        segments: const [
          ButtonSegment(value: '£', label: Text('£ Pound')),
          ButtonSegment(value: '€', label: Text('€ Euro')),
          ButtonSegment(value: r'$', label: Text(r'$ Dollar')),
        ],
        selected: {_currency},
        showSelectedIcon: false,
        onSelectionChanged: (s) => setState(() => _currency = s.first),
      ),
      _Field(_name, 'Your name', caps: TextCapitalization.words, hints: const [AutofillHints.name]),
      _Field(
        _login,
        'Email or username',
        hints: const [AutofillHints.username],
        keyboard: TextInputType.emailAddress,
      ),
      _PasswordField(_password, isNew: true),
      ActionButton('Create company', () async {
        final ok = await attempt(
          context,
          () => Lean.of(context).createCompany(
            companyName: _company.text,
            currency: _currency,
            name: _name.text,
            login: _login.text,
            password: _password.text,
          ),
        );
        if (ok && context.mounted) _backToStart(context);
      }),
    ],
  );
}

class JoinScreen extends StatefulWidget {
  const JoinScreen({super.key});
  @override
  State<JoinScreen> createState() => _JoinScreenState();
}

class _JoinScreenState extends State<JoinScreen> {
  final _code = TextEditingController();
  final _name = TextEditingController();
  final _login = TextEditingController();
  final _password = TextEditingController();
  Company? _company;
  String? _team;

  @override
  void dispose() {
    for (final c in [_code, _name, _login, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = Lean.of(context);
    final company = _company;
    if (company == null) {
      return _FormPage(
        title: 'Join your company',
        children: [
          _Field(
            _code,
            'Company code',
            helper: 'Your manager can find it under Company.',
            caps: TextCapitalization.characters,
          ),
          ActionButton('Find my company', () async {
            await attempt(context, () async {
              final c = store.findCompany(_code.text);
              setState(() {
                _company = c;
                _team = c.teams.first;
              });
            });
          }),
          const Panel(
            color: AppColors.tapeTint,
            child: Text(
              'Test version: a code only works on the phone where the company was set up.',
            ),
          ),
        ],
      );
    }
    return _FormPage(
      title: 'Join ${company.name}',
      children: [
        _Field(
          _name,
          'Your name',
          caps: TextCapitalization.words,
          hints: const [AutofillHints.name],
        ),
        DropdownButtonFormField<String>(
          initialValue: _team,
          decoration: const InputDecoration(labelText: 'Your team'),
          items: [for (final t in company.teams) DropdownMenuItem(value: t, child: Text(t))],
          onChanged: (t) => setState(() => _team = t),
        ),
        _Field(
          _login,
          'Email or username',
          helper: 'No email? Pick any username you will remember.',
          hints: const [AutofillHints.username],
          keyboard: TextInputType.emailAddress,
        ),
        _PasswordField(_password, isNew: true),
        ActionButton('Ask to join', () async {
          final ok = await attempt(
            context,
            () => store.joinCompany(
              code: company.code,
              team: _team!,
              name: _name.text,
              login: _login.text,
              password: _password.text,
            ),
          );
          if (ok && context.mounted) _backToStart(context);
        }),
      ],
    );
  }
}

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});
  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _login = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _login.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _FormPage(
    title: 'Sign in',
    children: [
      _Field(
        _login,
        'Email or username',
        hints: const [AutofillHints.username],
        keyboard: TextInputType.emailAddress,
      ),
      _PasswordField(_password),
      ActionButton('Sign in', () async {
        final ok = await attempt(
          context,
          () => Lean.of(context).signIn(_login.text, _password.text),
        );
        if (ok && context.mounted) _backToStart(context);
      }),
    ],
  );
}

class PendingScreen extends StatelessWidget {
  const PendingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = Lean.of(context);
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Column(
              children: [
                const Icon(Icons.hourglass_top, size: 64, color: AppColors.green),
                const SizedBox(height: 20),
                Text(
                  'Waiting for a manager',
                  style: text.headlineLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  'A manager at ${store.company.name} needs to approve you before you can see '
                  'anything. In this test version, sign out and sign back in as the manager on this '
                  'phone to do that.',
                  textAlign: TextAlign.center,
                  style: text.bodyLarge,
                ),
                const SizedBox(height: 24),
                OutlinedButton(onPressed: store.signOut, child: const Text('Sign out')),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

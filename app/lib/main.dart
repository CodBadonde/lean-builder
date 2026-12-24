import 'package:material_ui/material_ui.dart';

import 'models.dart';
import 'screens/shell.dart';
import 'screens/welcome.dart';
import 'store.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = LeanStore();
  await store.load();
  runApp(LeanApp(store: store));
}

class LeanApp extends StatelessWidget {
  const LeanApp({super.key, required this.store});
  final LeanStore store;

  @override
  Widget build(BuildContext context) => Lean(
    store: store,
    child: MaterialApp(
      title: 'Lean Builder',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: const _Root(),
    ),
  );
}

class _Root extends StatelessWidget {
  const _Root();

  @override
  Widget build(BuildContext context) => switch (Lean.of(context).me?.status) {
    MemberStatus.active => const Shell(),
    MemberStatus.pending => const PendingScreen(),
    _ => const WelcomeScreen(),
  };
}

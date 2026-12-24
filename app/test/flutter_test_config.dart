import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Uses the app's real fonts, so layout tests measure real text widths.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final (family, files) in [
    ('Barlow', ['Regular', 'Medium', 'SemiBold', 'Bold']),
    ('BarlowCondensed', ['SemiBold', 'Bold']),
  ]) {
    final loader = FontLoader(family);
    for (final f in files) {
      loader.addFont(File('fonts/$family-$f.ttf').readAsBytes().then(ByteData.sublistView));
    }
    await loader.load();
  }
  await testMain();
}

import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

const _iterations = 20000;

String newSalt() {
  final r = Random.secure();
  return base64Encode([for (var i = 0; i < 16; i++) r.nextInt(256)]);
}

/// PBKDF2-HMAC-SHA256, one 32-byte block. Protects passwords kept on a test
/// phone. The live version will leave password handling to the server.
String hashPassword(String password, String salt) {
  final mac = Hmac(sha256, utf8.encode(password));
  var u = mac.convert([...base64Decode(salt), 0, 0, 0, 1]).bytes;
  final out = Uint8List.fromList(u);
  for (var i = 1; i < _iterations; i++) {
    u = mac.convert(u).bytes;
    for (var k = 0; k < out.length; k++) {
      out[k] ^= u[k];
    }
  }
  return base64Encode(out);
}

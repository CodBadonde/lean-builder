import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

/// Photos live in the app's private folder, which other apps cannot read.
Future<File> _file(String id) async =>
    File('${(await getApplicationSupportDirectory()).path}/$id.jpg');

Future<void> savePhoto(String id, Uint8List bytes) async =>
    (await _file(id)).writeAsBytes(bytes, flush: true);

Future<Uint8List?> loadPhoto(String id) async {
  final f = await _file(id);
  return await f.exists() ? f.readAsBytes() : null;
}

Future<void> deletePhoto(String id) async {
  final f = await _file(id);
  if (await f.exists()) await f.delete();
}

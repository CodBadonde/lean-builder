import 'dart:typed_data';

/// Web preview only: photos last until the page is closed.
final _photos = <String, Uint8List>{};

Future<void> savePhoto(String id, Uint8List bytes) async => _photos[id] = bytes;
Future<Uint8List?> loadPhoto(String id) async => _photos[id];
Future<void> deletePhoto(String id) async => _photos.remove(id);

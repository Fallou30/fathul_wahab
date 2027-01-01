import 'dart:typed_data';

import 'data.dart';

Future<Uint8List> fileBytes(String bucket, String path) => db.storage.from(bucket).download(path);

/// Sur le web, le navigateur ouvre le lien temporaire : rien à faire ici.
Future<bool> openSaved(String bucket, String path) async => false;

Future<bool> isSaved(String bucket, String path) async => false;

Future<void> removeSaved(String bucket, String path) async {}

Future<Uri?> savedUri(String bucket, String path) async => null;

Future<void> clearFiles() async {}

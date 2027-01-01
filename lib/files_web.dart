import 'dart:typed_data';

import 'data.dart';
import 'file_memory.dart';

export 'file_memory.dart' show forget, peekFile, prefetch;

/// Sur le web, le service worker garde les fichiers pour la lecture hors connexion.
Future<Uint8List> cachedFile(
    String bucket, String path, Future<Uint8List> Function() load) async {
  final bytes = peekFile(bucket, path) ?? await load();
  remember(bucket, path, bytes);
  return bytes;
}

Future<Uint8List> fileBytes(String bucket, String path) =>
    cachedFile(bucket, path, () => db.storage.from(bucket).download(path));

Future<void> keepFile(String bucket, String path, Uint8List bytes) async =>
    remember(bucket, path, bytes);

/// Sur le web, le navigateur ouvre le lien temporaire : rien à faire ici.
Future<bool> openSaved(String bucket, String path) async => false;

Future<bool> isSaved(String bucket, String path) async => false;

Future<void> removeSaved(String bucket, String path) async {}

Future<Uri?> savedUri(String bucket, String path) async => null;

// Pas de fichiers sur le web : l'envoi en attente reste dans la file du navigateur.
Future<bool> saveBlob(String id, Uint8List bytes) async => false;

Future<Uint8List?> readBlob(String id) async => null;

Future<void> deleteBlob(String id) async {}

Future<void> clearFiles() async => forgetAll();

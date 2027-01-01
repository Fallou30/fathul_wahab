import 'dart:io';
import 'dart:typed_data';

import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

import 'data.dart';
import 'file_memory.dart';

export 'file_memory.dart' show forget, peekFile, prefetch;

Future<Directory> _folder([String name = 'fichiers']) async =>
    Directory('${(await getApplicationSupportDirectory()).path}/$name');

Future<File> _file(String bucket, String path) async =>
    File('${(await _folder()).path}/${bucket}_${path.replaceAll('/', '_')}');

Future<void> _write(File file, Uint8List bytes) async {
  await file.create(recursive: true);
  // Écrit à côté puis renommé : jamais de fichier à moitié écrit.
  final part = await File('${file.path}.part').writeAsBytes(bytes);
  await part.rename(file.path);
}

final _loading = <String, Future<Uint8List>>{};

/// En mémoire, sinon sur le téléphone, sinon obtenu avec [load] puis gardé.
Future<Uint8List> cachedFile(String bucket, String path, Future<Uint8List> Function() load) {
  final kept = peekFile(bucket, path);
  if (kept != null) return Future.value(kept);
  final key = '$bucket/$path';
  return _loading[key] ??= () async {
    try {
      final file = await _file(bucket, path);
      final Uint8List bytes;
      if (await file.exists()) {
        bytes = await file.readAsBytes();
      } else {
        bytes = await load();
        await _write(file, bytes);
      }
      remember(bucket, path, bytes);
      return bytes;
    } finally {
      _loading.remove(key);
    }
  }();
}

Future<Uint8List> fileBytes(String bucket, String path) =>
    cachedFile(bucket, path, () => db.storage.from(bucket).download(path));

/// Un fichier que l'on envoie : visible tout de suite, même avant l'envoi.
Future<void> keepFile(String bucket, String path, Uint8List bytes) async {
  await _write(await _file(bucket, path), bytes);
  remember(bucket, path, bytes);
}

Future<bool> openSaved(String bucket, String path) async {
  await fileBytes(bucket, path);
  return (await OpenFilex.open((await _file(bucket, path)).path)).type == ResultType.done;
}

Future<bool> isSaved(String bucket, String path) async => (await _file(bucket, path)).exists();

/// Retire la copie de ce téléphone seulement ; rien n'est effacé pour les autres.
Future<void> removeSaved(String bucket, String path) async {
  forget(bucket, path);
  final file = await _file(bucket, path);
  if (await file.exists()) await file.delete();
}

/// La copie du téléphone, si elle existe (vidéo lue hors connexion).
Future<Uri?> savedUri(String bucket, String path) async {
  final file = await _file(bucket, path);
  return await file.exists() ? file.uri : null;
}

// Envois en attente : à part, pour ne pas être effacés avec les copies.
Future<File> _waiting(String id) async => File('${(await _folder('attente')).path}/$id');

Future<bool> saveBlob(String id, Uint8List bytes) async {
  await _write(await _waiting(id), bytes);
  return true;
}

Future<Uint8List?> readBlob(String id) async {
  final file = await _waiting(id);
  return await file.exists() ? file.readAsBytes() : null;
}

Future<void> deleteBlob(String id) async {
  final file = await _waiting(id);
  if (await file.exists()) await file.delete();
}

Future<void> clearFiles() async {
  forgetAll();
  final folder = await _folder();
  if (await folder.exists()) await folder.delete(recursive: true);
}

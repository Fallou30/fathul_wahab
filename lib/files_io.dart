import 'dart:io';
import 'dart:typed_data';

import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

import 'data.dart';

Future<Directory> _folder() async =>
    Directory('${(await getApplicationSupportDirectory()).path}/fichiers');

Future<File> _file(String bucket, String path) async =>
    File('${(await _folder()).path}/${bucket}_${path.replaceAll('/', '_')}');

/// Lu sur le téléphone s'il y est déjà, sinon téléchargé puis gardé.
Future<Uint8List> fileBytes(String bucket, String path) async {
  final file = await _file(bucket, path);
  if (await file.exists()) return file.readAsBytes();
  final bytes = await db.storage.from(bucket).download(path);
  await file.create(recursive: true);
  // Écrit à côté puis renommé : jamais de fichier à moitié écrit.
  final part = await File('${file.path}.part').writeAsBytes(bytes);
  await part.rename(file.path);
  return bytes;
}

Future<bool> openSaved(String bucket, String path) async {
  await fileBytes(bucket, path);
  return (await OpenFilex.open((await _file(bucket, path)).path)).type == ResultType.done;
}

Future<bool> isSaved(String bucket, String path) async => (await _file(bucket, path)).exists();

/// Retire la copie de ce téléphone seulement ; rien n'est effacé pour les autres.
Future<void> removeSaved(String bucket, String path) async {
  final file = await _file(bucket, path);
  if (await file.exists()) await file.delete();
}

/// La copie du téléphone, si elle existe (vidéo lue hors connexion).
Future<Uri?> savedUri(String bucket, String path) async {
  final file = await _file(bucket, path);
  return await file.exists() ? file.uri : null;
}

Future<void> clearFiles() async {
  final folder = await _folder();
  if (await folder.exists()) await folder.delete(recursive: true);
}

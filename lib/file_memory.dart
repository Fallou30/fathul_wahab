import 'dart:typed_data';

/// Fichiers déjà lus pendant la session : réaffichés tout de suite, sans recharger.
final _kept = <String, Uint8List>{};
final _done = <String>{};
Future<void> _chain = Future.value();

Uint8List? peekFile(String bucket, String path) => _kept['$bucket/$path'];

void remember(String bucket, String path, Uint8List bytes) {
  // Les gros fichiers (vidéos) restent sur le disque seulement.
  if (bytes.length > 3 * 1024 * 1024) return;
  _kept.remove('$bucket/$path');
  _kept['$bucket/$path'] = bytes;
  var total = _kept.values.fold<int>(0, (sum, b) => sum + b.length);
  while (total > 40 * 1024 * 1024) {
    total -= _kept.remove(_kept.keys.first)!.length;
  }
}

void forget(String bucket, String path) {
  _kept.remove('$bucket/$path');
  _done.remove('$bucket/$path');
}

void forgetAll() {
  _kept.clear();
  _done.clear();
}

/// Télécharge d'avance, un fichier à la fois, ce qui doit rester visible hors connexion.
void prefetch(String bucket, Iterable<String?> paths, Future<Object?> Function(String, String) load) {
  for (final path in paths.whereType<String>()) {
    if (path.isEmpty || !_done.add('$bucket/$path')) continue;
    _chain = _chain.then((_) async {
      try {
        await load(bucket, path);
      } catch (_) {
        _done.remove('$bucket/$path'); // Nouvel essai à la prochaine lecture de la liste.
      }
    });
  }
}

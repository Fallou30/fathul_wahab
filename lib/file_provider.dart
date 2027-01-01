import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'files.dart';

/// Octets d'un fichier (seau, chemin). Déjà lu : disponible dès le premier affichage.
final fileProvider =
    FutureProvider.autoDispose.family<Uint8List, (String, String)>((ref, file) {
  final kept = peekFile(file.$1, file.$2);
  if (kept != null) return kept;
  return fileBytes(file.$1, file.$2);
});

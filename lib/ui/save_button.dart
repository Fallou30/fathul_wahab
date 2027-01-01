import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../files.dart';
import 'common.dart';

final savedProvider = FutureProvider.autoDispose
    .family<bool, (String, String)>((ref, file) => isSaved(file.$1, file.$2));

/// Garder un fichier sur le téléphone, ou l'en retirer. Absent sur le web.
class SaveButton extends ConsumerWidget {
  const SaveButton(this.bucket, this.path, {super.key});
  final String bucket, path;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (kIsWeb) return const SizedBox.shrink();
    final saved = ref.watch(savedProvider((bucket, path))).valueOrNull;
    if (saved == null) return const SizedBox.shrink();
    return TextButton.icon(
      icon: Icon(saved ? Icons.phonelink_erase : Icons.download),
      label: Text(saved ? context.t.removeFromPhone : context.t.download),
      onPressed: () async {
        await guard(context, () async {
          saved ? await removeSaved(bucket, path) : await fileBytes(bucket, path);
        });
        ref.invalidate(savedProvider((bucket, path)));
      },
    );
  }
}

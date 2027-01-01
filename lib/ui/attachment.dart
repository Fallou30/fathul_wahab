import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../files.dart';
import 'pdf_thumb.dart';
import 'save_button.dart';
import 'viewer.dart';

final imageProvider = FutureProvider.autoDispose
    .family<Uint8List, String>((ref, path) => fileBytes('attachments', path));

/// Type du fichier joint, ou null s'il n'est pas accepté.
String? mimeOf(String name) => switch (name.split('.').last.toLowerCase()) {
      'jpg' || 'jpeg' => 'image/jpeg',
      'png' => 'image/png',
      'webp' => 'image/webp',
      'pdf' => 'application/pdf',
      _ => null,
    };

class Attachment extends ConsumerWidget {
  const Attachment(this.path, this.name, {super.key});
  final String path, name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final image = mimeOf(path)?.startsWith('image/') ?? false;
    void open() => openMedia(context, 'attachments', path, name);

    final bytes = image ? ref.watch(imageProvider(path)).valueOrNull : null;
    if (bytes != null) {
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: InkWell(
          onTap: open,
          child: Image.memory(bytes,
              height: 200,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const Icon(Icons.broken_image)),
        ),
      );
    }
    final tile = ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.attach_file),
      title: Text(name),
      onTap: open,
    );
    if (image) return tile;
    final pdf = mimeOf(path) == 'application/pdf'
        ? ref.watch(imageProvider(path)).valueOrNull
        : null;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (pdf != null) InkWell(onTap: open, child: SizedBox(height: 200, child: PdfThumb(pdf))),
      tile,
      SaveButton('attachments', path),
    ]);
  }
}

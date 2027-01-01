import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data.dart';
import '../files.dart';
import 'common.dart';
import 'pdf_thumb.dart';
import 'save_button.dart';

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

// Lien temporaire préparé à l'avance : Safari bloque une page ouverte après une attente.
final attachmentUrlProvider = FutureProvider.autoDispose.family<String, String>(
    (ref, path) => db.storage.from('attachments').createSignedUrl(path, 3600));

class Attachment extends ConsumerWidget {
  const Attachment(this.path, this.name, {super.key});
  final String path, name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final url = ref.watch(attachmentUrlProvider(path)).valueOrNull;
    final image = mimeOf(path)?.startsWith('image/') ?? false;
    Future<void> open() async {
      // Téléphone : le fichier gardé. Web : le lien temporaire.
      if (!kIsWeb) {
        await guard(context, () async {
          if (!await openSaved('attachments', path)) throw StateError('ouverture');
        });
      } else if (url != null) {
        await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      }
    }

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

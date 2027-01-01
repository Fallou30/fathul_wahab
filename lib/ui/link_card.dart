
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import '../files.dart';
import '../link_preview.dart';
import 'common.dart';
import 'post_composer.dart' show directionOf;

/// Nom de fichier stable pour l'image d'un lien.
String _nameOf(String url) {
  var hash = 0;
  for (final c in url.codeUnits) {
    hash = (hash * 31 + c) & 0x3FFFFFF;
  }
  return '${hash.toRadixString(16)}_${url.length}';
}

final _linkImageProvider =
    FutureProvider.autoDispose.family<Uint8List, String>((ref, url) {
  final kept = peekFile('links', _nameOf(url));
  if (kept != null) return kept;
  return cachedFile('links', _nameOf(url), () async {
    final reply = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 10));
    if (reply.statusCode != 200 || reply.bodyBytes.length > 3 * 1024 * 1024) {
      throw StateError('image');
    }
    return reply.bodyBytes;
  });
});

/// Un lien comme dans une discussion : image, titre, description, adresse.
class LinkPreviewCard extends ConsumerWidget {
  const LinkPreviewCard(this.url,
      {super.key,
      this.title,
      this.text,
      this.image,
      this.lines = 1,
      this.onDelete,
      this.onEdit});
  final String url;

  /// Ce qui a été enregistré à la publication ; sinon l'appareil le cherche.
  final String? title, text, image;
  final VoidCallback? onDelete, onEdit;

  /// Lignes de description : davantage quand la publication n'a pas de texte.
  final int lines;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final host = Uri.tryParse(url)?.host.replaceFirst('www.', '') ?? url;
    var heading = title == host ? '' : title ?? '';
    var body = text ?? '';
    var picture = image ?? '';
    if (heading.isEmpty || body.isEmpty || picture.isEmpty) {
      final found = ref.watch(linkPreviewProvider(url)).valueOrNull;
      if (found != null) {
        if (heading.isEmpty) heading = found.title;
        if (body.isEmpty) body = found.text;
        if (picture.isEmpty) picture = found.image;
      }
    }
    if (heading.isEmpty) heading = host;
    final theme = Theme.of(context);
    const size = 72.0;
    const none = SizedBox.square(dimension: size, child: Icon(Icons.public, size: 40));

    Widget show(String source, Widget other) {
      // Web : l'image s'affiche par le navigateur, même si le site interdit de la lire.
      if (kIsWeb) {
        return Image.network(source,
            width: size,
            height: size,
            fit: BoxFit.cover,
            webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
            errorBuilder: (_, __, ___) => other);
      }
      return ref.watch(_linkImageProvider(source)).when(
          data: (bytes) => Image.memory(bytes,
              width: size, height: size, fit: BoxFit.cover, errorBuilder: (_, __, ___) => other),
          loading: () => none,
          error: (_, __) => other);
    }

    // Image de la page, sinon logo du réseau, sinon globe.
    Widget thumbnail() {
      Widget logo() => show(siteLogo(url), none);
      return picture.isEmpty ? logo() : show(picture, logo());
    }

    return Card(
      child: Column(children: [
        InkWell(
          onTap: () => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              ClipRRect(borderRadius: BorderRadius.circular(8), child: thumbnail()),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text(heading,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      textDirection: directionOf(heading),
                      style: theme.textTheme.titleSmall),
                  if (body.isNotEmpty)
                    Text(body,
                        maxLines: lines,
                        overflow: TextOverflow.ellipsis,
                        textDirection: directionOf(body),
                        style: theme.textTheme.bodySmall),
                  Text(url,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textDirection: TextDirection.ltr,
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: theme.colorScheme.primary)),
                ]),
              ),
            ]),
          ),
        ),
        if (onEdit != null || onDelete != null)
          Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            if (onEdit != null)
              IconButton(
                  tooltip: context.t.edit,
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: onEdit),
            if (onDelete != null)
              IconButton(
                  tooltip: context.t.delete,
                  icon: const Icon(Icons.delete_outline),
                  onPressed: onDelete),
          ]),
      ]),
    );
  }
}

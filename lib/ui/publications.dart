import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data.dart';
import '../file_provider.dart';
import '../files.dart';
import '../link_preview.dart';
import 'announcements_screen.dart';
import 'common.dart';
import 'link_card.dart';
import 'notifications_screen.dart';
import 'pdf_thumb.dart';
import 'post_composer.dart';
import 'save_button.dart';
import 'viewer.dart';
import 'voice.dart';
import 'voice_draft.dart';

typedef _Row = Map<String, dynamic>;

final postsProvider = FutureProvider<List<_Row>>((ref) async {
  ref.watch(accountProvider);
  // Le tri par date se fait ici : l'adresse reste la même, donc lisible hors connexion.
  final rows = await db.from('posts').select().order('created_at', ascending: false).limit(100);
  final now = DateTime.now();
  final list = rows
      .where((p) => DateTime.tryParse(p['expires_at'] as String? ?? '')?.isAfter(now) ?? true)
      .take(30)
      .toList();
  // Images, PDF et audios gardés d'avance ; les vidéos, trop lourdes, à la demande.
  prefetch(
      'posts',
      list.map((p) => p['file_path'] as String?).where(
          (path) => !(postMimes[extensionOf(path ?? '')] ?? '').startsWith('video/')),
      fileBytes);
  return list;
});
final channelsProvider = FutureProvider<List<_Row>>((ref) async {
  ref.watch(accountProvider);
  return db.from('channels').select().order('name');
});

/// Bureau des annonces, dieuwrigne, ou responsables de la commission culturelle.
bool canPublish(WidgetRef ref, Profile? me) {
  if (me == null) return false;
  final commissions = ref.watch(commissionsProvider).valueOrNull ?? const <Commission>[];
  return me.can('manage_announcements') ||
      me.has('dieuwrigne') ||
      commissions.any((c) =>
          c.label('fr').toLowerCase().contains('cultur') &&
          const ['head', 'deputy'].contains(c.roles[me.id]));
}

/// Canaux et publications. Rien ne s'affiche s'il n'y a rien.
class Publications extends ConsumerWidget {
  const Publications({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final me = db.auth.currentUser == null ? null : ref.watch(profileProvider).valueOrNull;
    final manages = me?.can('manage_announcements') ?? false;
    final posts = canPublish(ref, me);
    final channels = ref.watch(channelsProvider).valueOrNull ?? const <_Row>[];
    final list = ref.watch(postsProvider).valueOrNull ?? const <_Row>[];
    final heading = Theme.of(context).textTheme.titleMedium;

    Future<void> remove(String table, Object id, [String? path]) async {
      if (!await confirm(context, t.delete) || !context.mounted) return;
      await guard(context, () async {
        if (path != null) await db.storage.from('posts').remove([path]);
        await db.from(table).delete().eq('id', id);
      });
      ref.invalidate(table == 'posts' ? postsProvider : channelsProvider);
    }

    Future<void> editChannel([_Row? channel]) async {
      await showDialog<void>(context: context, builder: (_) => _ChannelDialog(channel));
      ref.invalidate(channelsProvider);
    }

    Future<void> compose({XFile? file, _Row? post}) async {
      await Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => PostComposer(initial: file, post: post)));
      ref.invalidate(postsProvider);
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (posts || list.isNotEmpty) ...[
        const SizedBox(height: 16),
        Text(t.publications, style: heading),
        if (posts)
          Card(
            child: ListTile(
              leading: const Icon(Icons.add_photo_alternate_outlined),
              title: Text(t.sharePost),
              onTap: () async {
                final file = await pickPostFile(context);
                if (file != null && context.mounted) await compose(file: file);
              },
              trailing: IconButton(
                  tooltip: t.writeText,
                  icon: const Icon(Icons.edit_note),
                  onPressed: () => compose()),
            ),
          ),
        for (final p in list.take(10))
          _PostCard(p,
              onEdit: posts && (manages || p['author_id'] == me?.id)
                  ? () => compose(post: p)
                  : null,
              onDelete: isAdmin(me) || (me != null && p['author_id'] == me.id)
                  ? () => remove('posts', p['id'] as Object, p['file_path'] as String?)
                  : null),
      ],
      if (channels.isNotEmpty) ...[
        const SizedBox(height: 16),
        Text(t.channels, style: heading),
        for (final c in channels)
          LinkPreviewCard(c['url'] as String,
              title: c['name'] as String?,
              text: c['link_text'] as String?,
              image: c['link_image'] as String?,
              onEdit: manages ? () => editChannel(c) : null,
              onDelete: manages ? () => remove('channels', c['id'] as Object) : null),
      ],
      if (manages)
        TextButton.icon(
            onPressed: () => editChannel(),
            icon: const Icon(Icons.add_link),
            label: Text(t.addChannel)),
    ]);
  }
}

/// Urgente ou évènement à venir. Les annonces non validées sont exclues.
bool isImportant(_Row a) {
  if (a['status'] != 'published') return false;
  final at = DateTime.tryParse(a['event_at'] as String? ?? '');
  return at != null ? at.isAfter(DateTime.now().toUtc()) : a['urgent'] == true;
}

void openAnnouncements(BuildContext context) =>
    Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (c) => Scaffold(
            appBar: AppBar(title: Text(c.t.announcements)), body: const AnnouncementsTab())));

/// Annonces urgentes et évènements à venir, en tête de l'accueil.
class ImportantNews extends ConsumerWidget {
  const ImportantNews({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = Localizations.localeOf(context).languageCode;
    final list = (ref.watch(announcementsProvider).valueOrNull ?? const <_Row>[])
        .where(isImportant)
        .take(3);
    return Column(children: [
      for (final a in list)
        Card(
          color: Theme.of(context).colorScheme.secondaryContainer,
          child: ListTile(
            leading: const Icon(Icons.campaign),
            title: Text(localized(a, 'title', lang)),
            subtitle: Text(localized(a, 'body', lang),
                maxLines: 2, overflow: TextOverflow.ellipsis),
            onTap: () => openAnnouncements(context),
          ),
        ),
    ]);
  }
}

class _PostCard extends StatelessWidget {
  const _PostCard(this.post, {this.onDelete, this.onEdit});
  final _Row post;
  final VoidCallback? onDelete, onEdit;

  @override
  Widget build(BuildContext context) {
    final path = post['file_path'] as String?;
    final name = post['file_name'] as String? ?? '';
    final mime = path == null ? '' : postMimes[extensionOf(path)] ?? '';
    final link = post['link'] as String? ?? '';
    // Avec un lien, le titre s'affiche sur la carte du lien.
    final text = [if (link.isEmpty) post['title'], post['body']]
        .where((s) => (s as String?)?.isNotEmpty ?? false)
        .join('\n');

    void openFile() => openMedia(context, 'posts', path!, name);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (mime.startsWith('image/'))
          Consumer(builder: (_, ref, __) {
            final bytes = ref.watch(fileProvider(('posts', path!))).valueOrNull;
            return bytes == null
                ? const SizedBox(height: 200, child: Center(child: CircularProgressIndicator()))
                : InkWell(
                    onTap: openFile,
                    child: Image.memory(bytes, height: 240, fit: BoxFit.cover));
          })
        else if (mime == 'application/pdf')
          Consumer(builder: (_, ref, __) {
            final bytes = ref.watch(fileProvider(('posts', path!))).valueOrNull;
            return InkWell(
              onTap: openFile,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                SizedBox(
                    height: 240,
                    child: bytes == null
                        ? const Center(child: CircularProgressIndicator())
                        : PdfThumb(bytes)),
                ListTile(leading: const Icon(Icons.picture_as_pdf), title: Text(name)),
              ]),
            );
          })
        else if (mime.startsWith('audio/'))
          ListTile(
            leading: const Icon(Icons.headphones),
            title: Text(name),
            subtitle: Align(
                alignment: AlignmentDirectional.centerStart,
                child: PlayButtons(path!, () async => (await fileBytes('posts', path), mime))),
          )
        else if (path != null)
          ListTile(
            leading: const Icon(Icons.play_circle),
            title: Text(name),
            onTap: openFile,
          ),
        if (path != null && !mime.startsWith('image/'))
          Align(alignment: AlignmentDirectional.centerStart, child: SaveButton('posts', path)),
        if (post['_pending'] == true)
          const Padding(padding: EdgeInsets.all(8), child: Icon(Icons.schedule, size: 16)),
        if (text.isNotEmpty)
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(text, textDirection: directionOf(text)),
          ),
        if (link.isNotEmpty)
          LinkPreviewCard(link,
              title: post['title'] as String?,
              text: post['link_text'] as String?,
              image: post['link_image'] as String?,
              lines: ((post['body'] ?? '') as String).isEmpty ? 3 : 1),
        if (onDelete != null)
          Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            if (onEdit != null)
              IconButton(
                  tooltip: context.t.edit,
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: onEdit),
            IconButton(
                tooltip: context.t.delete,
                icon: const Icon(Icons.delete_outline),
                onPressed: onDelete),
          ]),
      ]),
    );
  }
}

/// Une chaîne ou une page : on colle seulement son lien.
class _ChannelDialog extends StatefulWidget {
  const _ChannelDialog(this.channel);
  final _Row? channel;

  @override
  State<_ChannelDialog> createState() => _ChannelDialogState();
}

class _ChannelDialogState extends State<_ChannelDialog> {
  late final link = TextEditingController(text: widget.channel?['url'] as String?);
  late final name = TextEditingController(text: widget.channel?['name'] as String?);

  @override
  void dispose() {
    name.dispose();
    link.dispose();
    super.dispose();
  }

  Future<void> save() async {
    final found = linkPattern.firstMatch(link.text.trim())?[0];
    final url = found == null ? null : secureLink(found);
    final host = Uri.tryParse(url ?? '')?.host ?? '';
    if (host.length < 2) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.t.invalidLink)));
      return;
    }
    final ok = await guard(context, () async {
      var title = name.text.trim();
      final info = await fetchPreview(url!);
      if (title.length < 2) title = info.title.length < 2 ? host : info.title;
      // Rien de neuf pour un lien inchangé : on garde l'aperçu enregistré.
      final values = {
        'name': title,
        'url': url,
        if (url != widget.channel?['url'] || !info.isEmpty) ...{
          if (info.text.isNotEmpty) 'link_text': info.text,
          if (info.image.isNotEmpty) 'link_image': info.image,
        },
      };
      final id = widget.channel?['id'] as Object?;
      if (id == null) {
        await db.from('channels').insert(values);
      } else {
        await db.from('channels').update(values).eq('id', id);
      }
    });
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.channel == null ? context.t.addChannel : context.t.edit),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
              controller: name,
              maxLength: 80,
              decoration: InputDecoration(labelText: context.t.linkTitle, counterText: '')),
          TextField(
              controller: link,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(labelText: 'https://')),
        ]),
        actions: [
          FilledButton(
              onPressed: save,
              child: Text(widget.channel == null ? context.t.publish : context.t.save))
        ],
      );
}

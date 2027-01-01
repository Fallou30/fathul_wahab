import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data.dart';
import 'announcements_screen.dart';
import 'common.dart';
import 'notifications_screen.dart';

typedef _Row = Map<String, dynamic>;

final postsProvider = FutureProvider.autoDispose<List<_Row>>(
    (ref) async => db.from('posts').select().order('created_at', ascending: false).limit(30));
final channelsProvider = FutureProvider.autoDispose<List<_Row>>(
    (ref) async => db.from('channels').select().order('name'));

Map<String, String> _kinds(BuildContext c) => {
      'event': c.t.kindEvent,
      'khassida': 'Khassida',
      'chant': c.t.kindChant,
      'video': c.t.kindVideo,
      'dua': c.t.kindDua,
      'conference': c.t.kindConference,
    };

Future<void> _open(String url) =>
    launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

/// Canaux et publications. Rien ne s'affiche s'il n'y a rien.
class Publications extends ConsumerWidget {
  const Publications({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final me = db.auth.currentUser == null ? null : ref.watch(profileProvider).valueOrNull;
    final commissions = me == null
        ? const <Commission>[]
        : ref.watch(commissionsProvider).valueOrNull ?? const <Commission>[];
    final manages = me?.can('manage_announcements') ?? false;
    final posts = manages ||
        (me?.has('dieuwrigne') ?? false) ||
        commissions.any((c) =>
            c.label('fr').toLowerCase().contains('cultur') &&
            const ['head', 'deputy'].contains(c.roles[me?.id]));
    final channels = ref.watch(channelsProvider).valueOrNull ?? const <_Row>[];
    final list = ref.watch(postsProvider).valueOrNull ?? const <_Row>[];
    final heading = Theme.of(context).textTheme.titleMedium;

    Future<void> remove(String table, Object id) async {
      await guard(context, () => db.from(table).delete().eq('id', id));
      ref.invalidate(table == 'posts' ? postsProvider : channelsProvider);
    }

    Future<void> add({required bool channel}) async {
      await showDialog<void>(context: context, builder: (_) => _AddDialog(channel: channel));
      ref.invalidate(channel ? channelsProvider : postsProvider);
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (channels.isNotEmpty) ...[
        const SizedBox(height: 16),
        Text(t.channels, style: heading),
        Wrap(spacing: 8, children: [
          for (final c in channels)
            InputChip(
              avatar: const Icon(Icons.public, size: 18),
              label: Text(c['name'] as String),
              onPressed: () => _open(c['url'] as String),
              onDeleted: manages ? () => remove('channels', c['id'] as Object) : null,
            ),
        ]),
      ],
      if (list.isNotEmpty) ...[
        const SizedBox(height: 16),
        Text(t.publications, style: heading),
        for (final p in list.take(10))
          Card(
            child: ListTile(
              title: Text(p['title'] as String),
              subtitle: Text([_kinds(context)[p['kind']], p['body']]
                  .where((s) => (s as String?)?.isNotEmpty ?? false)
                  .join(' · ')),
              leading: Icon(p['link'] == '' ? Icons.article : Icons.play_circle),
              onTap: p['link'] == '' ? null : () => _open(p['link'] as String),
              trailing: manages || (posts && p['author_id'] == me?.id)
                  ? IconButton(
                      tooltip: t.delete,
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => remove('posts', p['id'] as Object))
                  : null,
            ),
          ),
      ],
      if (posts)
        OutlinedButton.icon(
            onPressed: () => add(channel: false),
            icon: const Icon(Icons.post_add),
            label: Text(t.addPost)),
      if (manages)
        TextButton.icon(
            onPressed: () => add(channel: true),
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

class _AddDialog extends StatefulWidget {
  const _AddDialog({required this.channel});
  final bool channel;

  @override
  State<_AddDialog> createState() => _AddDialogState();
}

class _AddDialogState extends State<_AddDialog> {
  final title = TextEditingController(), body = TextEditingController();
  final link = TextEditingController();
  String kind = 'event';
  bool public = false;

  @override
  void dispose() {
    title.dispose();
    body.dispose();
    link.dispose();
    super.dispose();
  }

  Future<void> save() async {
    final url = link.text.trim(), name = title.text.trim();
    if (name.length < 2 ||
        (url.isEmpty ? widget.channel : !url.startsWith('https://'))) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.t.titleAndLink)));
      return;
    }
    final ok = await guard(
        context,
        () => widget.channel
            ? db.from('channels').insert({'name': name, 'url': url})
            : db.from('posts').insert({
                'kind': kind,
                'title': name,
                'body': body.text.trim(),
                'link': url,
                'public': public,
              }));
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return AlertDialog(
      title: Text(widget.channel ? t.addChannel : t.addPost),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (!widget.channel)
            DropdownButtonFormField<String>(
              initialValue: kind,
              items: [
                for (final k in _kinds(context).entries)
                  DropdownMenuItem(value: k.key, child: Text(k.value)),
              ],
              onChanged: (v) => kind = v!,
            ),
          TextField(controller: title, decoration: InputDecoration(labelText: t.title)),
          if (!widget.channel)
            TextField(
                controller: body,
                maxLines: 3,
                decoration: InputDecoration(labelText: t.message)),
          TextField(controller: link, decoration: const InputDecoration(labelText: 'https://')),
          if (!widget.channel)
            SwitchListTile(
              title: Text(t.visibleToAll),
              value: public,
              onChanged: (v) => setState(() => public = v),
            ),
        ]),
      ),
      actions: [FilledButton(onPressed: save, child: Text(t.publish))],
    );
  }
}

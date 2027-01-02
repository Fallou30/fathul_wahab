import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data.dart';
import '../files.dart';
import '../offline.dart';
import 'common.dart';
import 'qadr.dart';
import 'viewer.dart';
import 'voice.dart';
import 'voice_draft.dart';

final aboutProvider = FutureProvider.autoDispose((ref) async =>
    db.from('about_sections').select('*, about_media(*)').order('position', ascending: true));
final _imageProvider = FutureProvider.autoDispose
    .family((ref, String path) => fileBytes('about', path));

class AboutTile extends StatelessWidget {
  const AboutTile({super.key});

  @override
  Widget build(BuildContext context) => Card(
        child: ListTile(
          leading: const Icon(Icons.mosque),
          title: Text(context.t.aboutDahira),
          onTap: () => Navigator.of(context)
              .push(MaterialPageRoute<void>(builder: (_) => const AboutScreen())),
        ),
      );
}

class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final admin = db.auth.currentUser != null &&
        isAdmin(ref.watch(profileProvider).valueOrNull);

    Future<void> run(Future<void> Function() action) async {
      await guard(context, action);
      ref.invalidate(aboutProvider);
    }

    Future<void> edit([Map<String, dynamic>? section]) async {
      final title = TextEditingController(text: section?['title'] as String?);
      final body = TextEditingController(text: section?['body'] as String?);
      var public = section?['public'] == true;
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => StatefulBuilder(
          builder: (c, set) => AlertDialog(
            content: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                TextField(controller: title, decoration: InputDecoration(labelText: t.title)),
                TextField(
                    controller: body,
                    minLines: 3,
                    maxLines: 10,
                    decoration: InputDecoration(labelText: t.message)),
                SwitchListTile(
                    title: Text(t.visibleToAll),
                    value: public,
                    onChanged: (v) => set(() => public = v)),
              ]),
            ),
            actions: [FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(t.publish))],
          ),
        ),
      );
      if (ok != true || title.text.trim().length < 2) return;
      final row = {'title': title.text.trim(), 'body': body.text.trim(), 'public': public};
      await run(() => section == null
          ? db.from('about_sections').insert(row)
          : db.from('about_sections').update(row).eq('id', section['id'] as String));
    }

    Future<void> addFile(String section) async {
      final file = await openFile(acceptedTypeGroups: const [
        XTypeGroup(
            label: 'Média',
            extensions: ['jpg', 'jpeg', 'png', 'webp', 'mp4', 'mp3', 'm4a', 'ogg', 'opus'],
            mimeTypes: ['image/*', 'video/*', 'audio/*']),
      ]);
      if (file == null) return;
      await run(() async {
        if (await file.length() > 50 * 1024 * 1024) throw StateError('trop lourd');
        final path = '${uuid()}.${file.name.split('.').last.toLowerCase()}';
        await db.storage.from('about').uploadBinary(path, await file.readAsBytes());
        await db.from('about_media').insert({
          'section_id': section,
          'path': path,
          'name': file.name,
          'caption': '',
        });
      });
    }

    Future<void> caption(Map<String, dynamic> m) async {
      final text = TextEditingController(text: m['caption'] as String);
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          content: TextField(
              controller: text,
              autofocus: true,
              maxLines: 3,
              minLines: 1,
              decoration: InputDecoration(labelText: t.captionLabel)),
          actions: [FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(t.publish))],
        ),
      );
      if (ok != true) return;
      await run(() => db
          .from('about_media')
          .update({'caption': text.text.trim()}).eq('id', m['id'] as String));
    }

    Widget media(Map<String, dynamic> m) {
      final path = m['path'] as String, name = m['name'] as String;
      final extension = path.split('.').last;
      final image = const ['jpg', 'jpeg', 'png', 'webp'].contains(extension);
      final audio = const ['mp3', 'm4a', 'ogg', 'opus'].contains(extension);
      final bytes = image ? ref.watch(_imageProvider(path)).valueOrNull : null;
      final video = !image && !audio;
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (video) VideoTile('about', path, name),
        if (bytes != null)
          InkWell(
              onTap: () => openMedia(context, 'about', path, name),
              child: Image.memory(bytes, height: 220, width: double.infinity, fit: BoxFit.contain)),
        if (admin || audio || (m['caption'] as String).isNotEmpty)
        ListTile(
          contentPadding: EdgeInsets.zero,
          // Deux appuis sur la légende pour la modifier (admins).
          title: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onDoubleTap: admin ? () => caption(m) : null,
            child: (m['caption'] as String).isNotEmpty
                ? Text(m['caption'] as String,
                    textAlign: audio ? TextAlign.start : TextAlign.center)
                : Text(admin ? t.captionHint : '',
                    textAlign: audio ? TextAlign.start : TextAlign.center,
                    style: TextStyle(color: Theme.of(context).hintColor)),
          ),
          leading: audio
              ? PlayButtons(path, () async => (
                        await fileBytes('about', path),
                        switch (extension) {
                          'mp3' => 'audio/mpeg',
                          'ogg' || 'opus' => 'audio/ogg',
                          _ => audioMime(extension),
                        }
                      ))
              : null,
          trailing: !admin
              ? null
              : Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(
                      tooltip: m['top'] == true ? t.moveDown : t.moveUp,
                      icon: Icon(m['top'] == true
                          ? Icons.vertical_align_bottom
                          : Icons.vertical_align_top),
                      onPressed: () => run(() => db
                          .from('about_media')
                          .update({'top': m['top'] != true}).eq('id', m['id'] as String))),
                  IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () async {
                    if (!await confirm(context, t.delete)) return;
                    await run(() async {
                      await db.storage.from('about').remove([path]);
                      await db.from('about_media').delete().eq('id', m['id'] as String);
                    });
                  }),
                ]),
        ),
      ]);
    }

    // Monte ou descend une section, puis renumérote.
    List<Widget> arrows(List<Map<String, dynamic>> all, int i) {
      Future<void> move(int to) => run(() async {
            final order = [...all];
            order.insert(to, order.removeAt(i));
            for (var n = 0; n < order.length; n++) {
              await db
                  .from('about_sections')
                  .update({'position': (n + 1) * 10}).eq('id', order[n]['id'] as String);
            }
          });
      return [
        IconButton(
            tooltip: t.moveUp,
            icon: const Icon(Icons.arrow_upward),
            onPressed: i == 0 ? null : () => move(i - 1)),
        IconButton(
            tooltip: t.moveDown,
            icon: const Icon(Icons.arrow_downward),
            onPressed: i == all.length - 1 ? null : () => move(i + 1)),
      ];
    }

    return Scaffold(
      appBar: AppBar(title: Text(t.aboutDahira)),
      floatingActionButton: admin
          ? FloatingActionButton(onPressed: edit, child: const Icon(Icons.add))
          : null,
      body: Loaded(
        ref.watch(aboutProvider),
        onRetry: () => ref.invalidate(aboutProvider),
        (sections) => ListView(padding: const EdgeInsets.fromLTRB(12, 12, 12, 88), children: [
          for (final (i, s) in sections.indexed)
            if (s['kind'] == 'qadr') ...[
              const QadrCard(),
              if (admin) OverflowBar(children: arrows(sections, i)),
            ] else
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text(s['title'] as String,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 8),
                  for (final m in s['about_media'] as List)
                    if (m['top'] == true) media(m as Map<String, dynamic>),
                  // Un texte court est centré ; un long reste à gauche, plus lisible.
                  Text(s['body'] as String,
                      textAlign: (s['body'] as String).length <= 120
                          ? TextAlign.center
                          : TextAlign.start),
                  for (final m in s['about_media'] as List)
                    if (m['top'] != true) media(m as Map<String, dynamic>),
                  if (admin)
                    OverflowBar(children: [
                      ...arrows(sections, i),
                      IconButton(icon: const Icon(Icons.edit), onPressed: () => edit(s)),
                      IconButton(
                          icon: const Icon(Icons.add_photo_alternate),
                          onPressed: () => addFile(s['id'] as String)),
                      IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () async {
                            if (!await confirm(context, t.delete)) return;
                            await run(() async {
                              final paths = [
                                for (final m in s['about_media'] as List) m['path'] as String
                              ];
                              if (paths.isNotEmpty) {
                                await db.storage.from('about').remove(paths);
                              }
                              await db.from('about_sections').delete().eq('id', s['id'] as String);
                            });
                          }),
                    ]),
                ]),
              ),
            ),
        ]),
      ),
    );
  }
}

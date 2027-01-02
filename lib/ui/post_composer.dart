import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:video_player/video_player.dart';

import '../data.dart';
import '../video_trim.dart';
import '../files.dart';
import '../link_preview.dart';
import '../offline.dart';
import 'common.dart';
import 'pdf_thumb.dart';

String clock(int s) => '${s ~/ 60}:${'${s % 60}'.padLeft(2, '0')}';

const maxPostBytes = 25 * 1024 * 1024;

const postMimes = {
  'jpg': 'image/jpeg', 'jpeg': 'image/jpeg', 'png': 'image/png', 'webp': 'image/webp',
  'mp4': 'video/mp4', 'mov': 'video/quicktime', '3gp': 'video/3gpp', 'webm': 'video/webm',
  'mp3': 'audio/mpeg', 'm4a': 'audio/mp4', 'aac': 'audio/aac', 'ogg': 'audio/ogg',
  'opus': 'audio/ogg', 'wav': 'audio/wav', 'pdf': 'application/pdf',
};

String extensionOf(String name) => name.split('.').last.toLowerCase();

/// Le sens d'écriture suit la première lettre tapée : arabe ou latin.
TextDirection directionOf(String text) {
  final first = RegExp(r'[A-Za-z\u00C0-\u024F\u0600-\u06FF\u0750-\u077F]').firstMatch(text)?[0];
  return first != null && first.codeUnitAt(0) >= 0x600 ? TextDirection.rtl : TextDirection.ltr;
}

final linkPattern = RegExp(r'(https://|http://|www\.)\S+', caseSensitive: false);

String secureLink(String raw) =>
    'https://${raw.replaceFirst(RegExp(r'^https?://', caseSensitive: false), '')}';

const _emojis = [
  '😀', '😊', '😂', '😍', '🥰', '😇', '🤲', '🙏', '👏', '👍', '💪', '🤝',
  '❤️', '💚', '✨', '⭐', '🌙', '☀️', '🌹', '🌸', '🎉', '🎊', '📢', '📣',
  '📅', '⏰', '📍', '🏠', '🕌', '📿', '📖', '🕋', '🎤', '🎧', '🎵', '📷',
  '🎥', '📄', '✅', '❗', '❓', '➡️', '⬇️', '💰', '🍚', '☕', '🇸🇳', '🔥',
];

/// Appareil photo, galerie en grandes vignettes, ou autres fichiers. Null si l'on renonce.
Future<XFile?> pickPostFile(BuildContext context) async {
  final picker = ImagePicker();
  final others = {
    for (final e in postMimes.entries)
      if (!e.value.startsWith('image/') && !e.value.startsWith('video/')) e.key: e.value,
  };
  // Le sélecteur est lancé dès l'appui : Safari le bloque après une attente.
  final choice = await showModalBottomSheet<Future<XFile?>>(
    context: context,
    showDragHandle: true,
    builder: (c) {
      Widget option(IconData icon, String label, Future<XFile?> Function() open) => Expanded(
            child: InkWell(
              onTap: () => Navigator.pop(c, open()),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 4),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  CircleAvatar(radius: 32, child: Icon(icon, size: 32)),
                  const SizedBox(height: 8),
                  Text(label, textAlign: TextAlign.center),
                ]),
              ),
            ),
          );
      return SafeArea(
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          option(Icons.photo_camera, c.t.takePicture,
              () => picker.pickImage(source: ImageSource.camera, maxWidth: 2048, imageQuality: 85)),
          option(Icons.photo_library, c.t.photosVideos,
              () => picker.pickMedia(maxWidth: 2048, imageQuality: 85)),
          option(
              Icons.description,
              c.t.documentAudio,
              () => openFile(acceptedTypeGroups: [
                    XTypeGroup(
                        label: 'documents',
                        extensions: others.keys.toList(),
                        mimeTypes: others.values.toSet().toList()),
                  ])),
        ]),
      );
    },
  );
  if (choice == null || !context.mounted) return null;
  XFile? picked;
  await guard(context, () async => picked = await choice);
  return picked;
}

/// Aperçu, légende et durée, comme un statut. Avec [post], modifie une publication.
class PostComposer extends StatefulWidget {
  const PostComposer({super.key, this.initial, this.post});
  final XFile? initial;
  final Map<String, dynamic>? post;

  @override
  State<PostComposer> createState() => _PostComposerState();
}

class _PostComposerState extends State<PostComposer> {
  final text = TextEditingController(), title = TextEditingController();
  XFile? file;
  int start = 0;
  Uint8List? image, pdf;
  VideoPlayerController? video;
  bool public = false, busy = false, emojis = false;
  int days = 1, initialDays = 1;

  @override
  void initState() {
    super.initState();
    final post = widget.post;
    if (post != null) {
      text.text = [post['body'], post['link']]
          .where((s) => (s as String?)?.isNotEmpty ?? false)
          .join('\n');
      title.text = (post['title'] ?? '') as String;
      public = post['public'] == true;
      final end = DateTime.tryParse(post['expires_at'] as String? ?? '');
      // Sans date de fin (anciennes publications) : 0, rien ne change si l'on n'y touche pas.
      days = initialDays = end == null
          ? 0
          : (end.difference(DateTime.now()).inHours / 24).ceil().clamp(1, 365);
      loadExisting();
    }
    final initial = widget.initial;
    if (initial != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => accept(initial));
    }
  }

  /// Montre le fichier déjà publié.
  Future<void> loadExisting() async {
    final path = widget.post?['file_path'] as String?;
    if (path == null) return;
    final mime = postMimes[extensionOf(path)] ?? '';
    try {
      if (mime.startsWith('image/') || mime == 'application/pdf') {
        final bytes = await fileBytes('posts', path);
        if (!mounted || file != null) return;
        setState(() => mime == 'application/pdf' ? pdf = bytes : image = bytes);
      } else if (mime.startsWith('video/')) {
        final uri = await savedUri('posts', path) ??
            Uri.parse(await db.storage.from('posts').createSignedUrl(path, 3600));
        final player = VideoPlayerController.networkUrl(uri);
        await player.initialize();
        if (!mounted || file != null) return player.dispose();
        setState(() => video = player);
      }
    } catch (e) {
      debugPrint('$e'); // Hors connexion : seul le nom du fichier s'affiche.
    }
  }

  @override
  void dispose() {
    text.dispose();
    title.dispose();
    video?.dispose();
    super.dispose();
  }

  void say(String message) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));

  Future<void> pick() async {
    final picked = await pickPostFile(context);
    if (picked != null && mounted) await accept(picked);
  }

  Future<void> accept(XFile picked) async {
    final mime = postMimes[extensionOf(picked.name)];
    final size = await picked.length();
    if (!mounted) return;
    if (mime == null) return say(context.t.unsupportedFile);

    VideoPlayerController? player;
    if (mime.startsWith('video/')) {
      player = VideoPlayerController.networkUrl(
          kIsWeb ? Uri.parse(picked.path) : Uri.file(picked.path));
      try {
        await player.initialize();
      } catch (e) {
        debugPrint('$e');
        await player.dispose();
        if (mounted) say(context.t.unsupportedFile);
        return;
      }
    }
    // Une seconde de marge : un clip « d'une minute » dépasse souvent de quelques images.
    final tooLong = (player?.value.duration.inSeconds ?? 0) > 60;
    // Sur le téléphone, la vidéo est découpée et compressée à l'envoi au lieu d'être refusée.
    final trims = canTrimVideo && player != null;
    if (!mounted || (!trims && (tooLong || size > maxPostBytes))) {
      await player?.dispose();
      if (mounted) {
        say(tooLong
            ? context.t.videoTooLong
            : context.t.fileTooBig((size / 1048576).ceil()));
      }
      return;
    }
    final bytes = mime.startsWith('image/') || mime == 'application/pdf'
        ? await picked.readAsBytes()
        : null;
    if (!mounted) {
      await player?.dispose();
      return;
    }
    final old = video;
    setState(() {
      file = picked;
      start = 0;
      image = mime.startsWith('image/') ? bytes : null;
      pdf = mime == 'application/pdf' ? bytes : null;
      video = player;
    });
    await old?.dispose();
  }

  Future<void> publish() async {
    var body = text.text.trim();
    final found = linkPattern.firstMatch(body)?[0];
    if (found != null) body = body.replaceFirst(found, '').trim();
    final post = widget.post;
    if (body.isEmpty && found == null && file == null && post?['file_path'] == null) return;
    final end = DateTime.now().toUtc().add(Duration(days: days)).toIso8601String();
    setState(() => busy = true);
    var upload = file;
    final player = video;
    final seconds = player?.value.duration.inSeconds ?? 0;
    if (canTrimVideo && upload != null && player != null) {
      if (seconds > 60 || await upload.length() > maxPostBytes) {
        if (!mounted) return;
        XFile? cut;
        final done = await guard(context, () async {
          cut = await trimVideo(file!.path, start, seconds);
        });
        final size = done ? await cut!.length() : 0;
        if (!mounted) return;
        if (!done || size > maxPostBytes) {
          setState(() => busy = false);
          if (done) say(context.t.fileTooBig((size / 1048576).ceil()));
          return;
        }
        upload = cut;
      }
    }
    if (!mounted) return;
    final ok = await guard(context, () async {
      final link = found == null ? '' : secureLink(found);
      // Le titre saisi, sinon celui de la page. L'aperçu n'est cherché que pour un nouveau lien.
      var heading = title.text.trim();
      final changed = link != (post?['link'] ?? '');
      final info = link.isNotEmpty && changed ? await fetchPreview(link) : const LinkInfo();
      if (heading.isEmpty) heading = info.title;
      final preview = {
        if (info.text.isNotEmpty) 'link_text': info.text,
        if (info.image.isNotEmpty) 'link_image': info.image,
      };
      if (post != null) {
        await db.from('posts').update({
          'title': heading,
          'body': body,
          'link': link,
          'public': public,
          if (days != initialDays) 'expires_at': end,
          // Un lien remplacé ne garde pas l'image de l'ancien.
          if (changed && info.text.isEmpty && (post['link_text'] ?? '') != '') 'link_text': '',
          if (changed && info.image.isEmpty && (post['link_image'] ?? '') != '') 'link_image': '',
          ...preview,
        }).eq('id', post['id'] as Object);
      }
      String? path;
      if (upload != null) {
        final extension = extensionOf(upload.name);
        path = '${db.auth.currentUser!.id}/${DateTime.now().microsecondsSinceEpoch}.$extension';
      }
      if (post != null) {
        if (path == null) return;
        // Nouveau fichier : la ligne, puis l'envoi, puis l'ancien est effacé.
        final id = post['id'] as Object;
        final old = post['file_path'] as String?;
        // Variable non nulle : ni « ! » ni promotion, quel que soit l'analyseur.
        final XFile sent = upload!;
        final bytes = await sent.readAsBytes();
        await keepFile('posts', path, bytes);
        await db.from('posts').update({'file_path': path, 'file_name': sent.name}).eq('id', id);
        try {
          await db.storage.from('posts').uploadBinary(path, bytes,
              fileOptions: FileOptions(contentType: postMimes[extensionOf(sent.name)]));
        } catch (_) {
          await db
              .from('posts')
              .update({'file_path': old, 'file_name': post['file_name']}).eq('id', id);
          rethrow;
        }
        if (old != null) {
          try {
            await db.storage.from('posts').remove([old]);
          } catch (e) {
            debugPrint('$e'); // Fichier orphelin : sans gravité.
          }
        }
        return;
      }
      // La ligne d'abord : la lecture du fichier dépend d'elle. Identifiant fixé ici
      // pour que l'envoi puisse attendre le réseau.
      final id = uuid();
      final bytes = path == null ? null : await upload!.readAsBytes();
      if (path != null) await keepFile('posts', path, bytes!);
      await db.from('posts').insert({
        'id': id,
        'title': heading,
        ...preview,
        'body': body,
        'link': link,
        'public': public,
        'expires_at': end,
        'file_path': path,
        'file_name': upload?.name,
      });
      if (path == null) return;
      try {
        await db.storage.from('posts').uploadBinary(path, bytes!,
            fileOptions: FileOptions(contentType: postMimes[extensionOf(upload!.name)]));
      } catch (_) {
        await db.from('posts').delete().eq('id', id);
        rethrow;
      }
    });
    if (!mounted) return;
    setState(() => busy = false);
    if (ok) Navigator.pop(context);
  }

  void insert(String emoji) {
    final value = text.value;
    final at = value.selection.isValid
        ? value.selection
        : TextSelection.collapsed(offset: value.text.length);
    text.value = TextEditingValue(
      text: value.text.replaceRange(at.start, at.end, emoji),
      selection: TextSelection.collapsed(offset: at.start + emoji.length),
    );
  }

  Widget preview(BuildContext context) {
    final player = video;
    if (image != null) return Image.memory(image!, fit: BoxFit.contain);
    if (pdf != null) {
      return Column(children: [
        Expanded(child: PdfThumb(pdf!)),
        Text(file?.name ?? (widget.post?['file_name'] ?? '') as String,
            maxLines: 1, overflow: TextOverflow.ellipsis),
      ]);
    }
    if (player != null) {
      final length = player.value.duration.inSeconds;
      final video = Center(
        child: AspectRatio(
          aspectRatio: player.value.aspectRatio,
          child: GestureDetector(
            onTap: () => setState(() => player.value.isPlaying ? player.pause() : player.play()),
            child: Stack(alignment: Alignment.center, children: [
              VideoPlayer(player),
              if (!player.value.isPlaying)
                const Icon(Icons.play_circle, size: 64, color: Colors.white),
            ]),
          ),
        ),
      );
      if (!canTrimVideo || file == null || length <= 60) return video;
      // Choisir la minute à publier.
      return Column(children: [
        Expanded(child: video),
        Slider(
          value: start.toDouble(),
          max: (length - 60).toDouble(),
          onChanged: busy
              ? null
              : (v) {
                  setState(() => start = v.round());
                  player.seekTo(Duration(seconds: start));
                },
        ),
        Text('${clock(start)} → ${clock(start + 60)}', textDirection: TextDirection.ltr),
      ]);
    }
    final name = file?.name ?? widget.post?['file_name'] as String?;
    if (name == null) return const SizedBox.shrink();
    return Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.insert_drive_file, size: 64),
        Text(name, textAlign: TextAlign.center),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final editing = widget.post != null;
    return Scaffold(
      appBar: AppBar(title: Text(editing ? t.editPost : t.addPost), actions: [
        IconButton(
              tooltip: t.changeFile,
              onPressed: busy ? null : pick,
              icon: const Icon(Icons.attach_file)),
      ]),
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: Stack(children: [
              Positioned.fill(child: preview(context)),
              PositionedDirectional(
                end: 8,
                bottom: 8,
                child: FilledButton.tonalIcon(
                  onPressed: busy ? null : pick,
                  icon: const Icon(Icons.attach_file),
                  label: Text(file != null || widget.post?['file_path'] != null
                      ? t.changeFile
                      : t.addFile),
                ),
              ),
            ]),
          ),
          // Le titre n'est proposé que pour un lien.
          ListenableBuilder(
            listenable: Listenable.merge([text, title]),
            builder: (_, __) => linkPattern.hasMatch(text.text) || title.text.isNotEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: TextField(
                      controller: title,
                      maxLength: 120,
                      decoration: InputDecoration(labelText: t.linkTitle, counterText: ''),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            IconButton(
                onPressed: days > 1 ? () => setState(() => days--) : null,
                icon: const Icon(Icons.remove_circle_outline)),
            TextButton(
                onPressed: chooseDays,
                child: Text(t.visibleDays(days == 0 ? '∞' : '$days'))),
            IconButton(
                onPressed: days < 365 ? () => setState(() => days++) : null,
                icon: const Icon(Icons.add_circle_outline)),
          ]),
          SwitchListTile(
              dense: true,
              title: Text(t.visibleToAll),
              value: public,
              onChanged: (v) => setState(() => public = v)),
          if (emojis)
            SizedBox(
              height: 150,
              child: SingleChildScrollView(
                child: Wrap(children: [
                  for (final e in _emojis)
                    InkWell(
                      onTap: () => insert(e),
                      child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: Text(e, style: const TextStyle(fontSize: 24))),
                    ),
                ]),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 8, 8),
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              IconButton(
                  tooltip: t.emojis,
                  onPressed: () => setState(() => emojis = !emojis),
                  icon: const Icon(Icons.emoji_emotions_outlined)),
              Expanded(
                child: ValueListenableBuilder(
                  valueListenable: text,
                  builder: (_, value, __) => TextField(
                    controller: text,
                    minLines: 1,
                    maxLines: 4,
                    textDirection: directionOf(value.text),
                    decoration:
                        InputDecoration(hintText: t.caption, border: const OutlineInputBorder()),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                tooltip: editing ? t.save : t.publish,
                onPressed: busy ? null : publish,
                icon: busy
                    ? const SizedBox.square(
                        dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : Icon(editing ? Icons.check : Icons.send),
              ),
            ]),
          ),
        ]),
      ),
    );
  }

  /// Saisir directement un nombre de jours.
  Future<void> chooseDays() async {
    var typed = days == 0 ? '' : '$days';
    final chosen = await showDialog<int>(
      context: context,
      builder: (c) => AlertDialog(
        content: TextFormField(
          initialValue: typed,
          autofocus: true,
          keyboardType: TextInputType.number,
          onChanged: (v) => typed = v,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: Text(c.t.cancel)),
          FilledButton(
              onPressed: () => Navigator.pop(c, int.tryParse(typed.trim())),
              child: const Text('OK')),
        ],
      ),
    );
    if (chosen != null && mounted) setState(() => days = chosen.clamp(1, 365));
  }
}

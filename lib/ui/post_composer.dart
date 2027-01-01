import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:video_player/video_player.dart';

import '../data.dart';
import 'common.dart';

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

class PostComposer extends StatefulWidget {
  const PostComposer({super.key});

  @override
  State<PostComposer> createState() => _PostComposerState();
}

class _PostComposerState extends State<PostComposer> {
  final text = TextEditingController();
  XFile? file;
  Uint8List? image;
  VideoPlayerController? video;
  bool public = false, busy = false;

  @override
  void dispose() {
    text.dispose();
    video?.dispose();
    super.dispose();
  }

  void say(String message) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));

  Future<void> pick() async {
    final picked = await openFile(acceptedTypeGroups: [
      XTypeGroup(
          label: 'media',
          extensions: postMimes.keys.toList(),
          mimeTypes: postMimes.values.toSet().toList()),
    ]);
    if (picked == null) return;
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
    if (!mounted || tooLong || size > maxPostBytes) {
      await player?.dispose();
      if (mounted) {
        say(tooLong
            ? context.t.videoTooLong
            : context.t.fileTooBig((size / 1048576).ceil()));
      }
      return;
    }
    final bytes = mime.startsWith('image/') ? await picked.readAsBytes() : null;
    if (!mounted) {
      await player?.dispose();
      return;
    }
    final old = video;
    setState(() {
      file = picked;
      image = bytes;
      video = player;
    });
    await old?.dispose();
  }

  Future<void> publish() async {
    var body = text.text.trim();
    final found = linkPattern.firstMatch(body)?[0];
    if (found != null) body = body.replaceFirst(found, '').trim();
    if (body.isEmpty && found == null && file == null) return;
    setState(() => busy = true);
    final ok = await guard(context, () async {
      String? path;
      if (file != null) {
        final extension = extensionOf(file!.name);
        path = '${db.auth.currentUser!.id}/${DateTime.now().microsecondsSinceEpoch}.$extension';
      }
      // La ligne d'abord : la lecture du fichier dépend d'elle.
      final row = await db.from('posts').insert({
        'body': body,
        'link': found == null ? '' : secureLink(found),
        'public': public,
        'file_path': path,
        'file_name': file?.name,
      }).select('id').single();
      if (path == null) return;
      try {
        await db.storage.from('posts').uploadBinary(path, await file!.readAsBytes(),
            fileOptions: FileOptions(contentType: postMimes[extensionOf(file!.name)]));
      } catch (_) {
        await db.from('posts').delete().eq('id', row['id'] as Object);
        rethrow;
      }
    });
    if (!mounted) return;
    setState(() => busy = false);
    if (ok) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final player = video;
    return Scaffold(
      appBar: AppBar(title: Text(t.addPost)),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        if (image != null)
          Image.memory(image!, height: 280, fit: BoxFit.contain)
        else if (player != null)
          SizedBox(
            height: 280,
            child: Center(
              child: AspectRatio(
                aspectRatio: player.value.aspectRatio,
                child: GestureDetector(
                  onTap: () => setState(
                      () => player.value.isPlaying ? player.pause() : player.play()),
                  child: Stack(alignment: Alignment.center, children: [
                    VideoPlayer(player),
                    if (!player.value.isPlaying)
                      const Icon(Icons.play_circle, size: 64, color: Colors.white),
                  ]),
                ),
              ),
            ),
          )
        else if (file != null)
          ListTile(leading: const Icon(Icons.insert_drive_file), title: Text(file!.name)),
        OutlinedButton.icon(
            onPressed: busy ? null : pick,
            icon: const Icon(Icons.attach_file),
            label: Text(t.addFile)),
        const SizedBox(height: 12),
        ValueListenableBuilder(
          valueListenable: text,
          builder: (_, value, __) => TextField(
            controller: text,
            minLines: 2,
            maxLines: 8,
            textDirection: directionOf(value.text),
            decoration: InputDecoration(hintText: t.postHint, border: const OutlineInputBorder()),
          ),
        ),
        SwitchListTile(
            title: Text(t.visibleToAll),
            value: public,
            onChanged: (v) => setState(() => public = v)),
        FilledButton.icon(
          onPressed: busy ? null : publish,
          icon: busy
              ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.send),
          label: Text(t.publish),
        ),
      ]),
    );
  }
}

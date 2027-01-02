import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:video_player/video_player.dart';

import '../data.dart';
import '../files.dart';
import 'common.dart';
import 'post_composer.dart';

/// Ouvre une image, un PDF ou une vidéo dans l'application, avec le retour en haut.
Future<void> openMedia(BuildContext context, String bucket, String path, String name) =>
    guard(context, () async {
      final mime = postMimes[extensionOf(path)] ?? '';
      final Widget screen;
      if (mime.startsWith('video/')) {
        screen = _VideoScreen(
            await savedUri(bucket, path) ??
                Uri.parse(await db.storage.from(bucket).createSignedUrl(path, 3600)),
            name);
      } else {
        final bytes = await fileBytes(bucket, path);
        screen = mime == 'application/pdf' ? _PdfScreen(bytes, name) : _ImageScreen(bytes, name);
      }
      if (context.mounted) _push(context, screen);
    });

void _push(BuildContext context, Widget screen) =>
    unawaited(Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen)));

Widget _page(String title, Widget body) => Scaffold(
    backgroundColor: Colors.black,
    appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(title, overflow: TextOverflow.ellipsis)),
    body: SafeArea(child: body));

/// Image en plein écran, zoom avec deux doigts.
class _ImageScreen extends StatelessWidget {
  const _ImageScreen(this.bytes, this.name);
  final Uint8List bytes;
  final String name;

  @override
  Widget build(BuildContext context) => _page(
      name,
      InteractiveViewer(
          maxScale: 5, child: Center(child: Image.memory(bytes, fit: BoxFit.contain))));
}

/// Toutes les pages du PDF. Toucher une page pour l'agrandir.
class _PdfScreen extends StatefulWidget {
  const _PdfScreen(this.bytes, this.name);
  final Uint8List bytes;
  final String name;

  @override
  State<_PdfScreen> createState() => _PdfScreenState();
}

class _PdfScreenState extends State<_PdfScreen> {
  final pages = <Uint8List>[];
  StreamSubscription<void>? rendering;
  bool done = false;

  @override
  void initState() {
    super.initState();
    rendering = Printing.raster(widget.bytes, dpi: 130)
        .asyncMap((page) => page.toPng())
        .listen((png) {
      if (mounted) setState(() => pages.add(png));
    }, onDone: finish, onError: (Object e) {
      debugPrint('$e');
      finish();
    });
  }

  void finish() {
    if (mounted) setState(() => done = true);
  }

  @override
  void dispose() {
    rendering?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _page(
      widget.name,
      ListView(children: [
        for (final (i, png) in pages.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: GestureDetector(
              onTap: () => _push(context, _ImageScreen(png, '${widget.name} · ${i + 1}')),
              child: Image.memory(png, fit: BoxFit.fitWidth),
            ),
          ),
        if (!done)
          const Padding(
              padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator())),
        if (done && pages.isEmpty)
          const Padding(
              padding: EdgeInsets.all(24),
              child: Icon(Icons.broken_image, size: 64, color: Colors.white)),
      ]));
}

class _VideoScreen extends StatefulWidget {
  const _VideoScreen(this.uri, this.name);
  final Uri uri;
  final String name;

  @override
  State<_VideoScreen> createState() => _VideoScreenState();
}

class _VideoScreenState extends State<_VideoScreen> {
  late final player = VideoPlayerController.networkUrl(widget.uri);
  bool failed = false;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      await player.initialize();
      if (!mounted) return;
      setState(() {});
      await player.play();
    } catch (e) {
      debugPrint('$e');
      if (mounted) setState(() => failed = true);
    }
  }

  @override
  void dispose() {
    player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _page(
      widget.name,
      Center(
        child: failed
            ? const Icon(Icons.broken_image, size: 64, color: Colors.white)
            : ValueListenableBuilder(
                valueListenable: player,
                builder: (_, value, __) => !value.isInitialized
                    ? const CircularProgressIndicator()
                    : Column(mainAxisSize: MainAxisSize.min, children: [
                        Flexible(
                          child: AspectRatio(
                            aspectRatio: value.aspectRatio,
                            child: GestureDetector(
                              onTap: () => value.isPlaying ? player.pause() : player.play(),
                              child: Stack(alignment: Alignment.center, children: [
                                VideoPlayer(player),
                                if (!value.isPlaying)
                                  const Icon(Icons.play_circle, size: 72, color: Colors.white),
                              ]),
                            ),
                          ),
                        ),
                        VideoProgressIndicator(player,
                            allowScrubbing: true, padding: const EdgeInsets.all(16)),
                      ]),
              ),
      ));
}

/// Vidéo dans la page, comme sur YouTube : image 16:9, bouton lecture, durée, plein écran.
class VideoTile extends StatefulWidget {
  const VideoTile(this.bucket, this.path, this.name, {super.key});
  final String bucket, path, name;

  @override
  State<VideoTile> createState() => _VideoTileState();
}

class _VideoTileState extends State<VideoTile> {
  VideoPlayerController? player;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final uri = await savedUri(widget.bucket, widget.path) ??
          Uri.parse(await db.storage.from(widget.bucket).createSignedUrl(widget.path, 3600));
      if (!mounted) return;
      final next = VideoPlayerController.networkUrl(uri);
      player = next;
      await next.initialize();
      if (mounted) setState(() {});
    } catch (e) {
      debugPrint('$e'); // Sans réseau : le cadre reste, un appui réessaie.
    }
  }

  @override
  void dispose() {
    player?.dispose();
    super.dispose();
  }

  void toggle() {
    final current = player;
    if (current == null || !current.value.isInitialized) {
      current?.dispose();
      player = null;
      load();
    } else {
      current.value.isPlaying ? current.pause() : current.play();
    }
  }

  String clock(Duration d) =>
      '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final current = player;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: AspectRatio(
          aspectRatio: 16 / 9,
          child: ColoredBox(
            color: Colors.black,
            child: current == null
                ? IconButton(
                    onPressed: toggle,
                    icon: const Icon(Icons.play_circle, size: 64, color: Colors.white))
                : ValueListenableBuilder(
                    valueListenable: current,
                    builder: (context, value, _) => GestureDetector(
                      onTap: toggle,
                      child: Stack(alignment: Alignment.center, children: [
                        if (value.isInitialized)
                          AspectRatio(
                              aspectRatio: value.aspectRatio, child: VideoPlayer(current)),
                        if (!value.isPlaying)
                          const Icon(Icons.play_circle, size: 64, color: Colors.white),
                        if (value.isInitialized) ...[
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            child: VideoProgressIndicator(current, allowScrubbing: true),
                          ),
                          Positioned(
                            left: 8,
                            bottom: 12,
                            child: Text(clock(value.duration),
                                style: const TextStyle(
                                    color: Colors.white, backgroundColor: Colors.black54)),
                          ),
                          Positioned(
                            right: 0,
                            bottom: 4,
                            child: IconButton(
                              icon: const Icon(Icons.fullscreen, color: Colors.white),
                              onPressed: () {
                                current.pause();
                                openMedia(context, widget.bucket, widget.path, widget.name);
                              },
                            ),
                          ),
                        ],
                      ]),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

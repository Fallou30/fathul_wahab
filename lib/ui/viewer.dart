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

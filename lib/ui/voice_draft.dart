import 'package:audioplayers/audioplayers.dart';
import 'package:cross_file/cross_file.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import 'common.dart';

typedef Draft = ({Uint8List bytes, String extension});

final _player = AudioPlayer();

final _current = ValueNotifier<String?>(null);

/// Lecture, pause, arrêt et reprise au début. Un seul audio à la fois.
class PlayButtons extends StatelessWidget {
  const PlayButtons(this.id, this.load, {super.key, this.compact = false});
  final bool compact;
  final String id;
  final Future<(Uint8List, String)> Function() load;

  Future<void> start(BuildContext context) => guard(context, () async {
        _current.value = id;
        final (bytes, mime) = await load();
        if (_current.value == id) await playBytes(bytes, mime);
      });

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
      valueListenable: _current,
      builder: (context, current, _) => StreamBuilder(
          stream: _player.onPlayerStateChanged,
          builder: (context, _) {
            final state = current == id ? _player.state : PlayerState.stopped;
            final active = state == PlayerState.playing || state == PlayerState.paused;
            final row = Row(mainAxisSize: MainAxisSize.min, children: [
              IconButton(
                iconSize: 32,
                tooltip: context.t.listen,
                icon: Icon(state == PlayerState.playing
                    ? Icons.pause
                    : active ? Icons.play_arrow : Icons.volume_up),
                onPressed: () => switch (state) {
                  PlayerState.playing => _player.pause(),
                  PlayerState.paused => _player.resume(),
                  _ => start(context),
                },
              ),
              if (active && !compact) ...[
                IconButton(icon: const Icon(Icons.stop), onPressed: _player.stop),
                IconButton(
                    icon: const Icon(Icons.replay),
                    onPressed: () async {
                      await _player.stop();
                      if (context.mounted) await start(context);
                    }),
              ],
            ]);
            if (!active || compact) return row;
            return Column(mainAxisSize: MainAxisSize.min, children: [row, const _Progress()]);
          }));
}

class _Progress extends StatelessWidget {
  const _Progress();

  @override
  Widget build(BuildContext context) => SizedBox(
      width: 140,
      child: StreamBuilder<Duration>(
          stream: _player.onPositionChanged,
          builder: (_, position) => FutureBuilder<Duration?>(
              future: _player.getDuration(),
              builder: (_, total) {
                final length = total.data?.inMilliseconds ?? 0;
                final at = position.data?.inMilliseconds ?? 0;
                return LinearProgressIndicator(
                    value: length > 0 ? (at / length).clamp(0.0, 1.0) : 0);
              })));
}

String audioMime(String extension) => extension.endsWith('webm') ? 'audio/webm' : 'audio/mp4';

Future<void> playBytes(Uint8List bytes, String mime) => _player.play(kIsWeb
    ? UrlSource(Uri.dataFromBytes(bytes, mimeType: mime).toString())
    : BytesSource(bytes, mimeType: mime));

/// Audio enregistré avant la publication : écouter, refaire ou retirer.
class VoiceDraft extends StatefulWidget {
  const VoiceDraft({super.key, required this.value, required this.onChanged});
  final Draft? value;
  final ValueChanged<Draft?> onChanged;

  @override
  State<VoiceDraft> createState() => _VoiceDraftState();
}

class _VoiceDraftState extends State<VoiceDraft> {
  final recorder = AudioRecorder();
  bool recording = false, busy = false;
  String extension = 'm4a';

  @override
  void dispose() {
    recorder.dispose();
    super.dispose();
  }

  Future<void> toggle() async {
    setState(() => busy = true);
    await guard(context, () async {
      if (!recording) {
        if (!await recorder.hasPermission()) throw StateError('microphone');
        final aac = await recorder.isEncoderSupported(AudioEncoder.aacLc);
        extension = aac ? 'm4a' : 'webm';
        final folder = kIsWeb ? '' : '${(await getTemporaryDirectory()).path}/';
        await recorder.start(
            RecordConfig(
                encoder: aac ? AudioEncoder.aacLc : AudioEncoder.opus,
                bitRate: 32000,
                numChannels: 1),
            path: '${folder}draft.$extension');
        recording = true;
      } else {
        final file = await recorder.stop();
        recording = false;
        if (file == null) return;
        widget.onChanged((bytes: await XFile(file).readAsBytes(), extension: extension));
      }
    });
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final draft = widget.value;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      OutlinedButton.icon(
        onPressed: busy ? null : toggle,
        icon: Icon(recording ? Icons.stop_circle : Icons.mic),
        label: Text(recording ? t.stopDraft : t.record),
      ),
      if (draft != null && !recording)
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          PlayButtons('draft', () async => (draft.bytes, audioMime(draft.extension))),
          IconButton(
            tooltip: t.delete,
            icon: const Icon(Icons.delete_outline),
            onPressed: () => widget.onChanged(null),
          ),
        ]),
    ]);
  }
}

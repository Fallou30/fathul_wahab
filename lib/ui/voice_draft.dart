import 'package:audioplayers/audioplayers.dart';
import 'package:cross_file/cross_file.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import 'common.dart';

typedef Draft = ({Uint8List bytes, String extension});

final _player = AudioPlayer();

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
    return Row(children: [
      Expanded(
        child: OutlinedButton.icon(
          onPressed: busy ? null : toggle,
          icon: Icon(recording ? Icons.stop_circle : Icons.mic),
          label: Text(recording ? t.stopDraft : t.record),
        ),
      ),
      if (draft != null && !recording) ...[
        IconButton(
          tooltip: t.listen,
          icon: const Icon(Icons.play_arrow),
          onPressed: () => playBytes(draft.bytes, audioMime(draft.extension)),
        ),
        IconButton(
          tooltip: t.delete,
          icon: const Icon(Icons.delete_outline),
          onPressed: () => widget.onChanged(null),
        ),
      ],
    ]);
  }
}

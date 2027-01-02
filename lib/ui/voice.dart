import 'package:cross_file/cross_file.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data.dart';
import '../files.dart';
import 'common.dart';
import 'save_button.dart';
import 'speak_button.dart';
import 'voice_draft.dart';


/// Audios des écrans, dans l'ordre des onglets.
const screenClips = [
  'screen:home', 'screen:announcements', 'screen:planning', 'screen:members', 'screen:commissions',
];

/// Tous les audios (clé -> fichier), lus en une fois et téléchargés d'avance.
final clipsProvider = FutureProvider<Map<String, String>>((ref) async {
  ref.watch(accountProvider);
  final rows = await db.from('voice_clips').select('key, path');
  final clips = {for (final r in rows) r['key'] as String: r['path'] as String};
  prefetch('voices', clips.values, fileBytes);
  return clips;
});

/// Haut-parleur pour écouter, micro pour enregistrer (un appui démarre, un autre envoie).
class VoiceButtons extends ConsumerStatefulWidget {
  const VoiceButtons(this.clip, {super.key, this.canRecord = false, this.savable = false, this.compact = false, this.text});

  /// Texte lu par une voix automatique tant qu'aucun vocal n'est enregistré.
  final String? text;
  final String clip;
  final bool canRecord, savable;

  /// Dans la barre du haut : un seul bouton, lecture ou pause.
  final bool compact;

  @override
  ConsumerState<VoiceButtons> createState() => _VoiceButtonsState();
}

class _VoiceButtonsState extends ConsumerState<VoiceButtons> {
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
            path: '${folder}voice.$extension');
        recording = true;
      } else {
        final file = await recorder.stop();
        recording = false;
        if (file == null) return;
        final path =
            '${db.auth.currentUser!.id}/${DateTime.now().millisecondsSinceEpoch}.$extension';
        final bytes = await XFile(file).readAsBytes();
        await keepFile('voices', path, bytes);
        await db.storage.from('voices').uploadBinary(path, bytes,
            fileOptions:
                FileOptions(contentType: extension == 'm4a' ? 'audio/mp4' : 'audio/webm'));
        await db.from('voice_clips').upsert(
            {'key': widget.clip, 'path': path, 'author_id': db.auth.currentUser!.id});
        ref.invalidate(clipsProvider);
      }
    });
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final path = ref.watch(clipsProvider).valueOrNull?[widget.clip];
    final row = Row(mainAxisSize: MainAxisSize.min, children: [
      if (path == null && (widget.text?.trim().isNotEmpty ?? false)) SpeakButton(widget.text!),
      if (path != null)
        PlayButtons(widget.clip, compact: widget.compact, () async {
          final bytes = await fileBytes('voices', path);
          if (mounted) ref.invalidate(savedProvider(('voices', path)));
          return (bytes, audioMime(path));
        }),
      if (widget.canRecord && path != null)
        IconButton(
          tooltip: context.t.delete,
          icon: const Icon(Icons.delete_outline),
          onPressed: () async {
            final yes = await confirm(context, context.t.delete);
            if (!yes || !context.mounted) return;
            await guard(context, () => db.from('voice_clips').delete().eq('key', widget.clip));
            ref.invalidate(clipsProvider);
          },
        ),
      if (widget.canRecord)
        IconButton(
          tooltip: recording ? context.t.stopRecording : context.t.record,
          icon: Icon(recording ? Icons.stop_circle : Icons.mic,
              color: recording ? Colors.red : null),
          onPressed: busy ? null : toggle,
        ),
    ]);
    if (!widget.savable || path == null) return row;
    return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [row, SaveButton('voices', path)]);
  }
}

/// Les rappels répétitifs, enregistrés une fois par un responsable des annonces.
class ReminderVoices extends ConsumerWidget {
  const ReminderVoices({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(profileProvider).valueOrNull;
    final t = context.t;
    if (me == null || !(isAdmin(me) || me.has('dieuwrigne'))) {
      return const SizedBox.shrink();
    }
    return Card(
      child: ExpansionTile(title: Text(t.reminderVoices), children: [
        for (final e in {
          'thursday': t.nThursday,
          'host_assigned': t.voiceHostAssigned,
          'host_reminder': t.voiceHostReminder,
          'event_reminder': t.voiceEvent,
          'task': t.nTask,
          'task_due': t.nTaskDue,
          screenClips[0]: t.home,
          screenClips[1]: t.announcements,
          screenClips[2]: t.planning,
          screenClips[3]: t.members,
          screenClips[4]: t.commissions,
        }.entries)
          // Les boutons sous le texte : le lecteur ouvert ne l'écrase plus.
          ListTile(
              title: Text(e.value),
              subtitle: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: VoiceButtons(e.key, canRecord: true))),
      ]),
    );
  }
}

bool isAdmin(Profile? me) =>
    me != null && me.accepted && (me.isSuperAdmin || me.permissions.isNotEmpty);

import 'dart:math';

import 'package:file_selector/file_selector.dart';
import 'package:video_compress/video_compress.dart';

const canTrimVideo = true;

/// Garde au plus une minute à partir de [start] et compresse, comme un statut.
Future<XFile> trimVideo(String path, int start, int total) async {
  final info = await VideoCompress.compressVideo(
    path,
    quality: VideoQuality.MediumQuality,
    startTime: start,
    // Malgré son nom, « duration » est sur Android le nombre de secondes retirées à la fin.
    duration: max(0, total - start - 60),
    includeAudio: true,
  );
  final out = info?.path;
  if (out == null) throw StateError('video');
  return XFile(out);
}

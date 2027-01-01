import 'package:file_selector/file_selector.dart';

/// Le navigateur ne sait pas découper une vidéo.
const canTrimVideo = false;

Future<XFile> trimVideo(String path, int start, int total) => throw UnsupportedError('web');

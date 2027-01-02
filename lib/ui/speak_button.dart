import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';

import 'common.dart';

/// Les voix automatiques n'existent pas en wolof : on lit alors la version française.
String speechLanguage(BuildContext context) =>
    Localizations.localeOf(context).languageCode == 'ar' ? 'ar' : 'fr';

final _tts = FlutterTts();
final _speaking = ValueNotifier<String?>(null);

/// Lecture à voix haute par la voix du téléphone ou du navigateur, gratuite.
class SpeakButton extends StatelessWidget {
  const SpeakButton(this.text, {super.key});
  final String text;

  Future<void> toggle() async {
    final stop = _speaking.value == text;
    await _tts.stop();
    _speaking.value = stop ? null : text;
    if (stop) return;
    void done() => _speaking.value = null;
    _tts.setCompletionHandler(done);
    _tts.setCancelHandler(() {});
    _tts.setErrorHandler((_) => done());
    final arabic = RegExp(r'[\u0600-\u06FF]').hasMatch(text);
    await _tts.setLanguage(arabic ? 'ar-SA' : 'fr-FR');
    await _tts.speak(text);
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: _speaking,
        builder: (context, current, _) => IconButton(
          tooltip: context.t.readAloud,
          icon: Icon(current == text ? Icons.stop_circle : Icons.record_voice_over),
          onPressed: () => guard(context, toggle),
        ),
      );
}

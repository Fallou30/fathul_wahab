import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

/// Titre d'une vidéo YouTube, ou null (autre site, hors connexion, vidéo privée).
Future<String?> fetchLinkTitle(String url) async {
  final host = Uri.tryParse(url)?.host ?? '';
  if (!RegExp(r'(^|\.)(youtube\.com|youtu\.be)$').hasMatch(host)) return null;
  // Le second service sert si le navigateur refuse la réponse de YouTube (web).
  for (final api in [
    Uri.https('www.youtube.com', '/oembed', {'url': url, 'format': 'json'}),
    Uri.https('noembed.com', '/embed', {'url': url}),
  ]) {
    try {
      final reply = await http.get(api).timeout(const Duration(seconds: 5));
      if (reply.statusCode != 200) continue;
      final title = (jsonDecode(utf8.decode(reply.bodyBytes)) as Map)['title'];
      if (title is String && title.trim().length > 1) return title.trim();
    } catch (e) {
      debugPrint('$e');
    }
  }
  return null;
}

/// Pour les liens publiés sans titre : demandé une fois par session.
final linkTitleProvider =
    FutureProvider.family<String?, String>((ref, url) => fetchLinkTitle(url));

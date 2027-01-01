import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'data.dart';
import 'link_title.dart';

/// Ce qu'on montre d'un lien : titre, description et image.
class LinkInfo {
  const LinkInfo({this.title = '', this.text = '', this.image = ''});
  final String title, text, image;
  bool get isEmpty => title.isEmpty && text.isEmpty && image.isEmpty;
}

String _decode(String raw) => raw
    .replaceAllMapped(RegExp(r'&#(x?)([0-9a-fA-F]+);'), (m) {
      final code = int.tryParse(m[2]!, radix: m[1]!.isEmpty ? 10 : 16);
      return code == null || code > 0x10FFFF ? m[0]! : String.fromCharCode(code);
    })
    .replaceAll('&quot;', '"')
    .replaceAll('&apos;', "'")
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&nbsp;', ' ')
    .replaceAll('&amp;', '&')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

String _cut(String s, int max) => s.length <= max ? s : '${s.substring(0, max - 1)}…';

/// Lit les balises de partage (Open Graph) d'une page.
LinkInfo parsePage(String html, Uri base) {
  final meta = <String, String>{};
  for (final tag in RegExp(r'<meta\s[^>]*>', caseSensitive: false).allMatches(html)) {
    final attributes = {
      for (final a in RegExp('([a-zA-Z:]+)\\s*=\\s*(?:"([^"]*)"|\'([^\']*)\')').allMatches(tag[0]!))
        a[1]!.toLowerCase(): a[2] ?? a[3] ?? '',
    };
    final key = (attributes['property'] ?? attributes['name'] ?? '').toLowerCase();
    final value = attributes['content'] ?? '';
    if (key.isNotEmpty && value.isNotEmpty) meta.putIfAbsent(key, () => value);
  }
  String first(List<String> keys) =>
      _decode(keys.map((k) => meta[k]).whereType<String>().firstOrNull ?? '');
  var title = first(['og:title', 'twitter:title']);
  if (title.isEmpty) {
    title = _decode(
        RegExp(r'<title[^>]*>([^<]*)</title>', caseSensitive: false).firstMatch(html)?[1] ?? '');
  }
  var image = first(['og:image', 'og:image:url', 'twitter:image']);
  if (image.isNotEmpty) {
    try {
      final full = base.resolve(image);
      image = full.scheme == 'https' ? '$full' : '';
    } on FormatException {
      image = '';
    }
  }
  return LinkInfo(
      title: _cut(title, 200),
      text: _cut(first(['og:description', 'twitter:description', 'description']), 300),
      image: image);
}

/// Vignette d'une vidéo YouTube, connue sans lire la page.
String youtubeImage(Uri url) {
  final host = url.host.replaceFirst(RegExp(r'^(www|m)\.'), '');
  final parts = url.pathSegments;
  final id = switch (host) {
    'youtu.be' => parts.firstOrNull,
    'youtube.com' => url.queryParameters['v'] ??
        (parts.length > 1 && const ['live', 'shorts', 'embed'].contains(parts.first)
            ? parts[1]
            : null),
    _ => null,
  };
  return id == null || !RegExp(r'^[\w-]{11}$').hasMatch(id)
      ? ''
      : 'https://i.ytimg.com/vi/$id/hqdefault.jpg';
}

/// Lecture directe de la page (téléphone : le navigateur l'interdit sur le web).
Future<LinkInfo> _read(Uri url) async {
  final client = http.Client();
  try {
    // Les réseaux sociaux ne donnent leurs balises qu'aux robots d'aperçu.
    final request = http.Request('GET', url)
      ..headers['user-agent'] = url.host.contains('facebook') || url.host.contains('fb.')
          ? 'facebookexternalhit/1.1'
          : 'TelegramBot (like TwitterBot)';
    final response = await client.send(request).timeout(const Duration(seconds: 8));
    if (response.statusCode != 200 ||
        !(response.headers['content-type'] ?? '').contains('html')) {
      return const LinkInfo();
    }
    final bytes = <int>[];
    await for (final chunk in response.stream.timeout(const Duration(seconds: 8))) {
      bytes.addAll(chunk);
      if (bytes.length > 2 * 1024 * 1024) break;
    }
    return parsePage(utf8.decode(bytes, allowMalformed: true), url);
  } finally {
    client.close();
  }
}

Future<LinkInfo> fetchPreview(String link) async {
  final url = Uri.tryParse(link);
  if (url == null || url.host.isEmpty) return const LinkInfo();
  var found = const LinkInfo();
  try {
    if (!kIsWeb) {
      found = await _read(url);
    } else {
      // Sur le web, la fonction « preview » lit la page (membres acceptés).
      final reply = await db.functions.invoke('preview', body: {'url': link});
      final data = reply.data as Map;
      found = LinkInfo(
          title: '${data['title'] ?? ''}',
          text: '${data['description'] ?? ''}',
          image: '${data['image'] ?? ''}');
    }
  } catch (e) {
    debugPrint('aperçu : $e');
  }
  final picture = youtubeImage(url);
  var title = found.title;
  // YouTube renvoie parfois une page sans titre : son service de titres le donne.
  if (picture.isNotEmpty && (title.isEmpty || title.endsWith('YouTube'))) {
    title = await fetchLinkTitle(link) ?? title;
  }
  return LinkInfo(
      title: title, text: found.text, image: found.image.isEmpty ? picture : found.image);
}

/// Aperçu gardé sur l'appareil : revu hors connexion et sans nouvelle demande.
final linkPreviewProvider = FutureProvider.family<LinkInfo, String>((ref, link) async {
  final prefs = await SharedPreferences.getInstance();
  final key = 'cache:link2:$link';
  final saved = prefs.getString(key);
  if (saved != null) {
    final m = jsonDecode(saved) as Map<String, dynamic>;
    return LinkInfo(
        title: m['t'] as String, text: m['d'] as String, image: m['i'] as String);
  }
  final info = await fetchPreview(link);
  if (!info.isEmpty) {
    await prefs.setString(
        key, jsonEncode({'t': info.title, 'd': info.text, 'i': info.image}));
  }
  return info;
});

/// Logo du réseau (Telegram, YouTube…), quand la page ne donne pas d'image.
String siteLogo(String link) {
  var host = Uri.tryParse(link)?.host.replaceFirst(RegExp(r'^(www|m)\.'), '') ?? '';
  host = const {
        't.me': 'telegram.org',
        'youtu.be': 'youtube.com',
        'fb.watch': 'facebook.com',
        'fb.me': 'facebook.com',
        'wa.me': 'whatsapp.com',
        'chat.whatsapp.com': 'whatsapp.com',
      }[host] ??
      host;
  return 'https://www.google.com/s2/favicons?sz=128&domain=$host';
}

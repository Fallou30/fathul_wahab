import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'data.dart';
import 'files.dart';

String uuid() {
  final r = Random.secure();
  final h = List.generate(32, (_) => r.nextInt(16).toRadixString(16)).join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-4${h.substring(13, 16)}-'
      'a${h.substring(17, 20)}-${h.substring(20)}';
}

/// État affiché dans la barre : hors connexion, actions en attente, résultat du dernier envoi.
class OfflineState extends ChangeNotifier {
  bool offline = false;
  int pending = 0, sent = 0, refused = 0;
  void changed() => notifyListeners();
}

final offlineState = OfflineState();

/// Garde les lectures en mémoire et met les écritures en file quand le réseau manque.
class OfflineClient extends http.BaseClient {
  final _inner = http.Client();
  bool _flushing = false;
  Timer? _timer;
  StreamSubscription<AuthState>? _auth;

  OfflineClient() {
    instance = this;
  }
  static OfflineClient? instance;

  String get _user => db.auth.currentUser?.id ?? '';

  Future<List<Map<String, dynamic>>> _queue(SharedPreferences p) async =>
      List<Map<String, dynamic>>.from(jsonDecode(p.getString('outbox') ?? '[]') as List);

  Future<void> _save(SharedPreferences p, List<Map<String, dynamic>> q) async {
    if (!await p.setString('outbox', jsonEncode(q))) throw StateError('stockage plein');
    offlineState.pending = q.where((e) => e['u'] == _user).length;
    offlineState.changed();
  }

  void start() {
    _timer ??= Timer.periodic(const Duration(seconds: 10), (_) => flush());
    // Les données gardées (téléphones compris) sont effacées à la déconnexion.
    _auth ??= db.auth.onAuthStateChange.listen((s) async {
      if (s.event != AuthChangeEvent.signedOut) return;
      final p = await SharedPreferences.getInstance();
      await clearFiles();
      for (final k in p.getKeys().where((k) => k.startsWith('cache:')).toList()) {
        await p.remove(k);
      }
    });
    flush();
  }

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final path = request.url.path, method = request.method;
    final rest = path.startsWith('/rest/v1/');
    final upload = path.startsWith('/storage/v1/object/') &&
        !path.contains('/object/sign') &&
        !path.contains('/object/list') &&
        (method == 'POST' || method == 'PUT');
    final erase = path.startsWith('/storage/v1/object/') && method == 'DELETE';
    // Ces fonctions ne font que lire, même si Supabase les appelle en POST.
    const readRpc = [
      '/rpc/planning', '/rpc/member_directory', '/rpc/my_cell_members',
      '/rpc/cell_names', '/rpc/get_hosting', '/rpc/attendance_members',
      '/rpc/my_weekly', '/rpc/campaign_summary', '/rpc/thursday_list', '/rpc/money_totals',
      '/rpc/collector_list', '/rpc/dahira_today', '/rpc/my_obligations',
      '/rpc/my_sass_collectors', '/rpc/my_sass_members', '/rpc/count_targets',
    ];
    final read = rest && (method == 'GET' || readRpc.any(path.endsWith));
    // Tout le reste (connexion, liens de fichiers...) exige le réseau.
    final write = !read &&
        (rest || upload || erase) &&
        // Jamais différés : il faut la réponse du serveur.
        !const ['generate_planning', 'ensure_planning', 'tidy', 'register_device', 'delete_my_account', 'delete_member']
            .any((f) => path.endsWith('/rpc/$f'));
    if (!read && !write) return _inner.send(request);

    var body = await request.finalize().toBytes();
    final headers = Map<String, String>.from(request.headers);
    // Identifiant fixé ici : un second envoi ne crée pas d'annonce en double.
    if (method == 'POST' && path.endsWith('/rest/v1/announcements')) {
      final json = jsonDecode(utf8.decode(body));
      if (json is Map) {
        final r = Random.secure();
        final h = List.generate(32, (_) => r.nextInt(16).toRadixString(16)).join();
        json['id'] ??= '${h.substring(0, 8)}-${h.substring(8, 12)}-4${h.substring(13, 16)}-'
            'a${h.substring(17, 20)}-${h.substring(20)}';
        body = utf8.encode(jsonEncode(json));
      }
    }
    final p = await SharedPreferences.getInstance();
    final key = 'cache:$_user:$method ${request.url} ${headers['accept']} '
        '${read ? utf8.decode(body) : ''}';

    // Tant que la file n'est pas vide, on garde l'ordre des actions.
    final waiting = write && (await _queue(p)).any((e) => e['u'] == _user);
    if (!waiting) {
      try {
        final copy = http.Request(method, request.url)
          ..headers.addAll(headers)
          ..bodyBytes = body;
        final response = await _inner
            .send(copy)
            .then(http.Response.fromStream)
            .timeout(Duration(seconds: upload ? 60 : 15));
        offlineState.offline = false;
        offlineState.changed();
        if (read && response.statusCode < 300) {
          try {
            await p.setString(key, response.body);
          } catch (_) {} // Cache plein : la lecture en ligne reste valable.
        }
        if (read && response.statusCode < 300) {
          return _reply(request, response.statusCode,
              utf8.encode(await _withPending(p, request.url, response.body)), response.headers);
        }
        return _reply(request, response.statusCode, response.bodyBytes, response.headers);
      } catch (e) {
        if (e is! http.ClientException && e is! TimeoutException) rethrow;
        offlineState.offline = true;
        offlineState.changed();
        if (read) {
          final cached = p.getString(key);
          // Jamais consulté : une liste vide plutôt qu'une erreur.
          if (cached == null && (headers['accept'] ?? '').contains('pgrst.object')) rethrow;
          return _reply(
              request, 200, utf8.encode(await _withPending(p, request.url, cached ?? '[]')));
        }
      }
    }
    final id = '${DateTime.now().microsecondsSinceEpoch}';
    // Sur le téléphone, le contenu d'un fichier est mis à part : la file reste légère.
    final apart = upload && await saveBlob(id, body);
    final q = await _queue(p);
    q.add({
      'id': id,
      'u': _user,
      'm': method,
      'url': '${request.url}',
      'h': headers,
      if (apart) 'f': true else 'b': base64Encode(body),
    });
    await _save(p, q);
    if (upload) return _reply(request, 200, utf8.encode('{"Key":"attente","Id":"attente"}'));
    if (erase) return _reply(request, 200, utf8.encode('[]'));
    return _reply(request, method == 'POST' ? 201 : 204, const []);
  }

  /// Ajoute aux listes ce qui attend d'être envoyé, marqué « _pending » (icône horloge).
  Future<String> _withPending(SharedPreferences p, Uri url, String body) async {
    final table = url.pathSegments.last;
    if (table != 'announcements' && table != 'posts') return body;
    final queue = (await _queue(p)).where((e) => e['u'] == _user && e['m'] == 'POST').toList();
    if (queue.isEmpty) return body;
    final rows = jsonDecode(body);
    if (rows is! List) return body;
    for (final e in queue) {
      final target = Uri.parse(e['url'] as String).pathSegments.last;
      if (e['b'] == null || (target != table && target != 'event_responses')) continue;
      final data = jsonDecode(utf8.decode(base64Decode(e['b'] as String)));
      if (data is! Map) continue;
      if (target == table) {
        rows.insert(0, {
          ...data,
          // Le fichier n'est pas encore en ligne : pas d'aperçu cassé.
          'file_path': null,
          'attachment_path': null,
          'author_id': _user,
          'created_at': DateTime.now().toUtc().toIso8601String(),
          '_pending': true,
        });
      } else if (table == 'announcements') {
        for (final row in rows) {
          if (row['id'] != data['announcement_id']) continue;
          final answers = List.of((row['event_responses'] ?? []) as List)
            ..removeWhere((r) => r['member_id'] == data['member_id'])
            ..add(data);
          row['event_responses'] = answers;
          row['_pending'] = true;
        }
      }
    }
    return jsonEncode(rows);
  }

  http.StreamedResponse _reply(http.BaseRequest request, int status, List<int> body,
          [Map<String, String>? headers]) =>
      http.StreamedResponse(Stream.value(body), status,
          request: request,
          contentLength: body.length,
          headers: headers ?? {'content-type': 'application/json; charset=utf-8'});

  /// Envoie les actions en attente, dans l'ordre.
  Future<void> flush() async {
    if (_flushing || _user.isEmpty) return;
    _flushing = true;
    try {
      final p = await SharedPreferences.getInstance();
      var sent = 0, refused = 0;
      while (true) {
        final mine = (await _queue(p)).where((e) => e['u'] == _user);
        offlineState.pending = mine.length;
        if (mine.isEmpty) break;
        final item = mine.first;
        if (db.auth.currentSession?.isExpired ?? true) await db.auth.refreshSession();
        final body = item['f'] == true
            ? await readBlob(item['id'] as String)
            : base64Decode(item['b'] as String);
        var status = 410; // Fichier disparu du téléphone : action abandonnée.
        if (body != null) {
          final request = http.Request(item['m'] as String, Uri.parse(item['url'] as String))
            ..headers.addAll(Map<String, String>.from(item['h'] as Map))
            ..bodyBytes = body;
          request.headers['Authorization'] = 'Bearer ${db.auth.currentSession!.accessToken}';
          status = (await _inner.send(request).timeout(const Duration(minutes: 5))).statusCode;
        }
        if (status == 401 || status >= 500) break;
        status < 300 || status == 409 ? sent++ : refused++;
        final q = await _queue(p)
          ..removeWhere((e) => e['id'] == item['id']);
        await _save(p, q);
        await deleteBlob(item['id'] as String);
        offlineState.offline = false;
      }
      offlineState.sent = sent;
      offlineState.refused = refused;
      offlineState.changed();
    } catch (e) {
      debugPrint('file d’attente : $e'); // Nouvel essai dans 10 secondes.
    } finally {
      _flushing = false;
    }
  }
}

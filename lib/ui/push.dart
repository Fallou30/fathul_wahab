// ignore_for_file: deprecated_member_use
import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data.dart';
import '../firebase_options.dart';
import 'common.dart';

// Clé publique « Web Push » : console Firebase > Cloud Messaging.
const _vapidKey = 'BKYQ9-xRY4A1BMAQRIYcgrmpGugPe5tiZ-__aBd48cgJFpUydCfZHdDDzwWFI8Ux5V3-TQpteSe4ZktBvWmGz20';

StreamSubscription<String>? _refresh;
StreamSubscription<AuthState>? _auth;

/// Enregistre ce téléphone pour recevoir les notifications, application fermée.
/// Sur le web, l'autorisation n'est demandée qu'après un appui ([ask]) : Safari l'exige.
/// Renvoie vrai quand ce téléphone est enregistré.
Future<bool> startPush({bool ask = false}) async {
  if (!kIsWeb && defaultTargetPlatform != TargetPlatform.android) return false;
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    }
    final messaging = FirebaseMessaging.instance;
    if (kIsWeb && !await messaging.isSupported()) return false;
    final settings = !kIsWeb || ask
        ? await messaging.requestPermission()
        : await messaging.getNotificationSettings();
    if (settings.authorizationStatus != AuthorizationStatus.authorized) return false;
    // La langue choisie dans l'application, pas celle du téléphone (le wolof n'y est pas).
    Future<void> save(String token) async {
      final prefs = await SharedPreferences.getInstance();
      await db.rpc('register_device', params: {
        'device_token': token,
        'device_lang': prefs.getString('locale') ?? 'fr',
      });
    }
    String? worker;
    if (kIsWeb) {
      const o = DefaultFirebaseOptions.web;
      // Chemin relatif : le site est dans un sous-dossier de github.io.
      worker = Uri(path: 'firebase-messaging-sw.js', queryParameters: {
        'apiKey': o.apiKey,
        'appId': o.appId,
        'messagingSenderId': o.messagingSenderId,
        'projectId': o.projectId,
      }).toString();
    }
    final token = await messaging.getToken(
        vapidKey: kIsWeb ? _vapidKey : null, serviceWorkerScriptPath: worker);
    if (token == null) return false;
    await save(token);
    _refresh ??= messaging.onTokenRefresh.listen(save);
    // À la déconnexion, ce téléphone ne doit plus rien recevoir.
    _auth ??= db.auth.onAuthStateChange.listen((state) async {
      if (state.event == AuthChangeEvent.signedOut) {
        await messaging.deleteToken();
      }
    });
    return true;
  } catch (e) {
    debugPrint('push: $e'); // L'application reste utilisable sans notifications.
    return false;
  }
}

/// Bouton « activer les notifications » de la version web, caché une fois activées.
class EnablePushButton extends StatefulWidget {
  const EnablePushButton({super.key});

  @override
  State<EnablePushButton> createState() => _EnablePushButtonState();
}

class _EnablePushButtonState extends State<EnablePushButton> {
  bool enabled = !kIsWeb;

  @override
  void initState() {
    super.initState();
    if (kIsWeb) register();
  }

  Future<void> register({bool ask = false}) async {
    final ok = await startPush(ask: ask);
    if (ok && mounted) setState(() => enabled = true);
  }

  @override
  Widget build(BuildContext context) => enabled
      ? const SizedBox.shrink()
      : IconButton(
          tooltip: context.t.notifications,
          icon: const Icon(Icons.notification_add),
          onPressed: () => register(ask: true),
        );
}
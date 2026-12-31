import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import 'common.dart';

const _version = String.fromEnvironment('APP_VERSION');
const _repo = 'Fallou30/fathul_wahab';

/// Sur Android, signale qu'une version plus récente est publiée sur GitHub.
class UpdateBanner extends StatefulWidget {
  const UpdateBanner({super.key, required this.child});
  final Widget child;

  @override
  State<UpdateBanner> createState() => _UpdateBannerState();
}

class _UpdateBannerState extends State<UpdateBanner> {
  bool available = false;

  @override
  void initState() {
    super.initState();
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android && _version.isNotEmpty) {
      check();
    }
  }

  Future<void> check() async {
    try {
      final r = await http.get(Uri.https('api.github.com', '/repos/$_repo/releases/latest'));
      if (r.statusCode != 200) return;
      final tag = (jsonDecode(r.body) as Map)['tag_name'];
      if (mounted && tag != 'v$_version') setState(() => available = true);
    } catch (e) {
      debugPrint('$e'); // Hors connexion : on réessaiera au prochain lancement.
    }
  }

  @override
  Widget build(BuildContext context) => Column(children: [
        Expanded(child: widget.child),
        if (available)
          Material(
            child: SafeArea(
              top: false,
              child: ListTile(
                title: Text(context.t.updateAvailable),
                trailing: TextButton(
                  onPressed: () => launchUrl(
                    // Les anciens téléphones (32 bits) prennent le second fichier.
                    Uri.https('github.com', '/$_repo/releases/latest'),
                    mode: LaunchMode.externalApplication,
                  ),
                  child: Text(context.t.download),
                ),
              ),
            ),
          ),
      ]);
}

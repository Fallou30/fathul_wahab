import 'package:flutter/material.dart';

import '../offline.dart';
import 'common.dart';

/// Barre « en attente de connexion », puis message quand l'envoi est fait.
class OfflineBar extends StatefulWidget {
  const OfflineBar({super.key, required this.onSent});
  final VoidCallback onSent;

  @override
  State<OfflineBar> createState() => _OfflineBarState();
}

class _OfflineBarState extends State<OfflineBar> {
  @override
  void initState() {
    super.initState();
    offlineState.addListener(update);
    OfflineClient.instance?.start();
  }

  @override
  void dispose() {
    offlineState.removeListener(update);
    super.dispose();
  }

  void update() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final s = offlineState;
        if (s.sent > 0 || s.refused > 0) {
          final text = s.refused > 0
              ? context.t.syncRefused('${s.refused}')
              : context.t.syncDone('${s.sent}');
          s.sent = s.refused = 0;
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
          widget.onSent();
        }
        setState(() {});
      });

  @override
  Widget build(BuildContext context) {
    final s = offlineState;
    if (!s.offline && s.pending == 0) return const SizedBox.shrink();
    return MaterialBanner(
      leading: const Icon(Icons.cloud_off),
      content: Text(s.pending > 0 ? context.t.waiting('${s.pending}') : context.t.offlineMode),
      actions: const [SizedBox.shrink()],
    );
  }
}

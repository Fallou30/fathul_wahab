import 'package:flutter/material.dart';

import '../offline.dart';
import 'common.dart';

/// Icône d'attente : visible seulement quand des actions ne sont pas encore parties.
class PendingButton extends StatefulWidget {
  const PendingButton({super.key, required this.onSent});
  final VoidCallback onSent;

  @override
  State<PendingButton> createState() => _PendingButtonState();
}

class _PendingButtonState extends State<PendingButton> {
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
        // Un envoi réussi est silencieux ; un refus doit être signalé.
        if (s.sent > 0 || s.refused > 0) {
          if (s.refused > 0) say(context.t.syncRefused('${s.refused}'));
          s.sent = s.refused = 0;
          widget.onSent();
        }
        setState(() {});
      });

  void say(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  @override
  Widget build(BuildContext context) {
    final count = offlineState.pending;
    if (count == 0) return const SizedBox.shrink();
    return IconButton(
      tooltip: context.t.waiting('$count'),
      onPressed: () {
        say(context.t.waiting('$count'));
        OfflineClient.instance?.flush();
      },
      icon: Badge(label: Text('$count'), child: const Icon(Icons.schedule_send)),
    );
  }
}

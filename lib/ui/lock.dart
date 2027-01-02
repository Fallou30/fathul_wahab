import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';

import 'common.dart';

DateTime? _openedAt;

/// Écrans d'argent : empreinte (ou code du téléphone) sur Android, valable 2 minutes.
/// Sans verrouillage sur le téléphone, ou sur le web, l'écran s'ouvre directement.
class Locked extends StatefulWidget {
  const Locked(this.child, {super.key});
  final Widget child;

  @override
  State<Locked> createState() => _LockedState();
}

class _LockedState extends State<Locked> {
  late bool open = kIsWeb ||
      (_openedAt != null && DateTime.now().difference(_openedAt!).inMinutes < 2);

  @override
  void initState() {
    super.initState();
    if (!open) WidgetsBinding.instance.addPostFrameCallback((_) => unlock());
  }

  Future<void> unlock() async {
    var ok = false;
    try {
      final auth = LocalAuthentication();
      ok = !await auth.isDeviceSupported() ||
          await auth.authenticate(
              localizedReason: context.t.unlockMoney,
              options: const AuthenticationOptions(stickyAuth: true));
    } catch (e) {
      debugPrint('$e');
    }
    if (ok && mounted) {
      _openedAt = DateTime.now();
      setState(() => open = true);
    }
  }

  @override
  Widget build(BuildContext context) => open
      ? widget.child
      : Scaffold(
          appBar: AppBar(),
          body: Center(
              child: IconButton(
                  iconSize: 72, icon: const Icon(Icons.fingerprint), onPressed: unlock)),
        );
}

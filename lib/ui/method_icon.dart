import 'package:flutter/material.dart';

import 'common.dart';

/// Logo Wave (assets/pay/wave.png) ou billets pour les espèces ; le nom s'affiche au survol
/// ou par un appui long.
class MethodIcon extends StatelessWidget {
  const MethodIcon(this.method, {super.key, this.size = 24});
  final String method;
  final double size;

  @override
  Widget build(BuildContext context) => switch (method) {
        'cash' => Tooltip(message: context.t.cash, child: Icon(Icons.payments, size: size)),
        'om' => Tooltip(message: 'Orange Money', child: Icon(Icons.phone_android, size: size)),
        _ => Tooltip(
            message: 'Wave',
            child: Image.asset('assets/pay/wave.png',
                width: size,
                height: size,
                errorBuilder: (_, __, ___) => Icon(Icons.account_balance_wallet, size: size)),
          ),
      };
}

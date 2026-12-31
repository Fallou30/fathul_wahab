import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data.dart';
import 'common.dart';

/// Dans les réglages : recevoir ou non sur le téléphone et par e-mail.
/// La liste dans l'application reste toujours complète.
class NotificationPrefsCard extends ConsumerWidget {
  const NotificationPrefsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final me = ref.watch(profileProvider).valueOrNull;
    if (me == null) return const SizedBox.shrink();

    Widget choice(String column, String label, bool value) => SwitchListTile(
          title: Text(label),
          value: value,
          onChanged: (v) async {
            await guard(context, () => db.from('profiles').update({column: v}).eq('id', me.id));
            ref.invalidate(profileProvider);
          },
        );

    return Card(
      child: Column(children: [
        choice('notify_push', t.pushChannel, me.notifyPush),
        choice('notify_email', t.emailChannel, me.notifyEmail),
      ]),
    );
  }
}

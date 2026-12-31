import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data.dart';
import 'common.dart';

/// Ce que l'accueil montre selon les rôles de la personne.
class RoleCards extends ConsumerWidget {
  const RoleCards({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final me = ref.watch(profileProvider).valueOrNull;
    if (me == null) return const SizedBox.shrink();
    final cell = ref.watch(myCellMembersProvider).valueOrNull ?? const [];
    final cards = <(String, String)>[
      if (me.isSuperAdmin)
        (t.superAdmin, t.adminHelp)
      else if (me.permissions.isNotEmpty)
        (t.administrator, t.adminHelp),
      if (me.has('dieuwrigne')) (t.dieuwrigne, t.dieuwrigneHelp),
      if (me.has('treasurer')) (t.treasurer, t.moneyHelp),
      if (me.has('collector')) (t.collector, t.moneyHelp),
      if (me.has('auditor')) (t.auditor, t.moneyHelp),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (cards.isNotEmpty) Text(t.myRoles, style: Theme.of(context).textTheme.titleMedium),
      for (final (title, help) in cards)
        Card(child: ListTile(title: Text(title), subtitle: Text(help))),
      if (cell.isNotEmpty) ...[
        const SizedBox(height: 16),
        Text(t.cellLeader, style: Theme.of(context).textTheme.titleMedium),
        for (final m in cell)
          ListTile(
            title: Text(m['full_name'] as String),
            subtitle: SelectableText('${m['phone']} · ${m['cell_name']}'),
          ),
      ],
    ]);
  }
}

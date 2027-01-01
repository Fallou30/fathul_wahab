import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data.dart';
import 'common.dart';
import 'commissions_screen.dart';
import 'members_screen.dart';

Map<String, String> dutyLabels(BuildContext context) => {
      'dieuwrigne': context.t.dieuwrigne,
      'treasurer': context.t.treasurer,
      'collector': context.t.collector,
      'auditor': context.t.auditor,
    };

/// Range un membre dans une cellule (ou aucune).
Future<void> chooseCell(BuildContext context, WidgetRef ref, Profile member) async {
  List<Cell> cells = const [];
  final loaded = await guard(context, () async {
    final rows = await db.from('cells').select().order('name', ascending: true);
    cells = rows.map(Cell.new).toList();
  });
  if (!loaded || !context.mounted) return;
  final choice = await showDialog<String>(
    context: context,
    builder: (dialog) => SimpleDialog(
      title: Text(member.fullName),
      children: [
        for (final (id, name) in [('', context.t.none), for (final c in cells) (c.id, c.name)])
          SimpleDialogOption(
            onPressed: () => Navigator.pop(dialog, id),
            child: Text(id == (member.cellId ?? '') ? '✓ $name' : name),
          ),
      ],
    ),
  );
  if (choice == null || !context.mounted) return;
  await guard(
      context,
      () => db.rpc('set_cell',
          params: {'member': member.id, 'cell': choice.isEmpty ? null : choice}));
}

class CellsSection extends ConsumerWidget {
  const CellsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final admin = ref.watch(profileProvider).valueOrNull?.can('manage_members') ?? false;
    final cells = ref.watch(cellsProvider).valueOrNull ?? const <Cell>[];
    final people = ref.watch(directoryProvider).valueOrNull ?? const <Profile>[];
    final names = {for (final p in people) p.id: p.fullName};

    Future<void> run(Future<void> Function() action) async {
      await guard(context, action);
      ref.invalidate(cellsProvider);
    }

    // Les cellules sont facultatives : rien à afficher s'il n'y en a pas.
    if (cells.isEmpty && !admin) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(t.cells, style: Theme.of(context).textTheme.titleMedium),
      for (final c in cells)
        Card(
          child: ListTile(
            title: Text(c.name),
            subtitle: Text(names[c.leaderId] ?? t.noLeader),
            trailing: !admin
                ? null
                : IconButton(
                    tooltip: t.chooseLeader,
                    icon: const Icon(Icons.person_search),
                    onPressed: () async {
                      final choice = await showDialog<(String, String)>(
                        context: context,
                        builder: (_) => PickMember(people, canChooseRole: false),
                      );
                      if (choice == null) return;
                      await run(() =>
                          db.from('cells').update({'leader_id': choice.$1}).eq('id', c.id));
                    },
                  ),
          ),
        ),
      if (admin)
        TextButton.icon(
          icon: const Icon(Icons.add),
          label: Text(t.newCell),
          onPressed: () async {
            final name = await askText(context, t.name);
            if (name != null && name.length > 1) {
              await run(() => db.from('cells').insert({'name': name}));
            }
          },
        ),
    ]);
  }
}

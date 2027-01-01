import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data.dart';
import 'common.dart';
import 'members_screen.dart';
import 'profile.dart';

class MemberCategory {
  MemberCategory(Map<String, dynamic> m)
      : id = m['id'] as String,
        name = m['name'] as String,
        members = {
          for (final r in (m['category_members'] ?? const []) as List)
            (r as Map)['member_id'] as String,
        };

  final String id, name;
  final Set<String> members;
}

final categoriesProvider = FutureProvider.autoDispose<List<MemberCategory>>((ref) async {
  final rows =
      await db.from('categories').select('id, name, category_members(member_id)').order('name', ascending: true);
  return rows.map(MemberCategory.new).toList();
});

/// Catégories libres (hommes, femmes, jeunes…) pour confier des tâches à un groupe.
class CategoriesSection extends ConsumerWidget {
  const CategoriesSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final admin = ref.watch(profileProvider).valueOrNull?.can('manage_members') ?? false;
    final categories = ref.watch(categoriesProvider).valueOrNull ?? const <MemberCategory>[];
    final people = ref.watch(directoryProvider).valueOrNull ?? const <Profile>[];

    Future<void> run(Future<void> Function() action) async {
      await guard(context, action);
      ref.invalidate(categoriesProvider);
    }

    Future<void> choose(MemberCategory c) async {
      final chosen = await showDialog<Set<String>>(
          context: context, builder: (_) => PickMembers(people, c.members));
      if (chosen == null) return;
      await run(() async {
        final added = chosen.difference(c.members);
        if (added.isNotEmpty) {
          await db.from('category_members').insert(
              [for (final id in added) {'category_id': c.id, 'member_id': id}]);
        }
        for (final id in c.members.difference(chosen)) {
          await db.from('category_members').delete().eq('category_id', c.id).eq('member_id', id);
        }
      });
    }

    if (categories.isEmpty && !admin) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SizedBox(height: 16),
      Text(t.categories, style: Theme.of(context).textTheme.titleMedium),
      for (final c in categories)
        Card(
          child: ListTile(
            title: Text(c.name),
            subtitle: Text('${c.members.length} · ${t.members}'),
            trailing: !admin
                ? null
                : Row(mainAxisSize: MainAxisSize.min, children: [
                    IconButton(
                        tooltip: t.members,
                        icon: const Icon(Icons.group_add),
                        onPressed: () => choose(c)),
                    IconButton(
                        tooltip: t.delete,
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () async {
                          if (await confirmAction(context, '${t.delete} : ${c.name}')) {
                            await run(() => db.from('categories').delete().eq('id', c.id));
                          }
                        }),
                  ]),
          ),
        ),
      if (admin)
        TextButton.icon(
          icon: const Icon(Icons.add),
          label: Text(t.newCategory),
          onPressed: () async {
            final name = await askText(context, t.name);
            if (name != null && name.length > 1) {
              await run(() => db.from('categories').insert({'name': name}));
            }
          },
        ),
    ]);
  }
}

/// Cocher plusieurs membres.
class PickMembers extends StatefulWidget {
  const PickMembers(this.people, this.selected, {super.key});
  final List<Profile> people;
  final Set<String> selected;

  @override
  State<PickMembers> createState() => _PickMembersState();
}

class _PickMembersState extends State<PickMembers> {
  late final chosen = widget.selected.toSet();
  String query = '';

  @override
  Widget build(BuildContext context) {
    final list = widget.people
        .where((p) => p.fullName.toLowerCase().contains(query.toLowerCase()))
        .toList();
    return Dialog(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          TextField(
            decoration: InputDecoration(labelText: context.t.search),
            onChanged: (v) => setState(() => query = v),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: list.length,
              itemBuilder: (_, i) => CheckboxListTile(
                title: Text(list[i].fullName),
                value: chosen.contains(list[i].id),
                onChanged: (v) => setState(
                    () => v == true ? chosen.add(list[i].id) : chosen.remove(list[i].id)),
              ),
            ),
          ),
          FilledButton(
              onPressed: () => Navigator.pop(context, chosen), child: Text(context.t.confirm)),
        ]),
      ),
    );
  }
}

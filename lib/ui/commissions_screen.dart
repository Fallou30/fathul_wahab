import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data.dart';
import 'bureau.dart';
import 'categories.dart';
import 'cells.dart';
import 'common.dart';
import 'members_screen.dart';

class CommissionsTab extends ConsumerWidget {
  const CommissionsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final me = ref.watch(profileProvider).valueOrNull;
    final admin = me?.can('manage_commissions') ?? false;
    final names = {
      for (final p in ref.watch(directoryProvider).valueOrNull ?? <Profile>[]) p.id: p,
    };
    final roleNames = {'head': t.head, 'deputy': t.deputy, 'member': t.member};

    Future<void> run(Future<void> Function() action) async {
      await guard(context, action);
      ref.invalidate(commissionsProvider);
    }

    Future<void> addMember(Commission c) async {
      final candidates = names.values.where((p) => !c.roles.containsKey(p.id)).toList();
      final choice = await showDialog<(String, String)>(
        context: context,
        builder: (_) => PickMember(candidates, canChooseRole: admin),
      );
      if (choice == null) return;
      await run(() => db.from('commission_members').insert(
          {'commission_id': c.id, 'member_id': choice.$1, 'role': choice.$2}));
    }

    return Scaffold(
      floatingActionButton: !admin
          ? null
          : FloatingActionButton.extended(
              icon: const Icon(Icons.add),
              label: Text(t.newCommission),
              onPressed: () async {
                final name = await askText(context, t.name);
                if (name != null && name.length > 1) {
                  await run(() => db.from('commissions').insert({'name': name}));
                }
              },
            ),
      body: Loaded<List<Commission>>(
        ref.watch(commissionsProvider),
        onRetry: () => ref.invalidate(commissionsProvider),
        (commissions) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
          children: [
            const BureauSection(),
            for (final c in commissions)
              Builder(builder: (_) {
                final head = const ['head', 'deputy'].contains(c.roles[me?.id]);
                return Card(
                  child: ExpansionTile(
                    title: Text(c.label(Localizations.localeOf(context).languageCode)),
                    subtitle: Text('${c.roles.length} · ${t.members}'),
                    children: [
                      for (final r in c.roles.entries)
                        ListTile(
                          title: Text(names[r.key]?.fullName ?? '…'),
                          subtitle: Text(roleNames[r.value]!),
                          trailing: admin || (head && r.value == 'member')
                              ? IconButton(
                                  tooltip: t.remove,
                                  icon: const Icon(Icons.close),
                                  onPressed: () => run(() => db
                                      .from('commission_members')
                                      .delete()
                                      .eq('commission_id', c.id)
                                      .eq('member_id', r.key)),
                                )
                              : null,
                        ),
                      if (admin || head)
                        TextButton.icon(
                          onPressed: () => addMember(c),
                          icon: const Icon(Icons.person_add),
                          label: Text(t.add),
                        ),
                    ],
                  ),
                );
              }),
            const SizedBox(height: 16),
            const CellsSection(),
            const CategoriesSection(),
          ],
        ),
      ),
    );
  }
}

class PickMember extends StatefulWidget {
  const PickMember(this.candidates, {super.key, required this.canChooseRole});
  final List<Profile> candidates;
  final bool canChooseRole;

  @override
  State<PickMember> createState() => _PickMemberState();
}

class _PickMemberState extends State<PickMember> {
  String query = '';
  String role = 'member';

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final list = widget.candidates
        .where((p) => p.fullName.toLowerCase().contains(query.toLowerCase()))
        .toList();
    return Dialog(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          if (widget.canChooseRole)
            SegmentedButton<String>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(value: 'member', label: Text(t.member)),
                ButtonSegment(value: 'head', label: Text(t.head)),
                ButtonSegment(value: 'deputy', label: Text(t.deputy)),
              ],
              selected: {role},
              onSelectionChanged: (s) => setState(() => role = s.first),
            ),
          TextField(
            decoration: InputDecoration(labelText: t.search),
            onChanged: (v) => setState(() => query = v),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: list.length,
              itemBuilder: (_, i) => ListTile(
                title: Text(list[i].fullName),
                subtitle: Text(list[i].neighbourhood),
                onTap: () => Navigator.pop(context, (list[i].id, role)),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

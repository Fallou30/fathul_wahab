import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data.dart';
import 'commissions_screen.dart';
import 'common.dart';
import 'members_screen.dart';
import 'profile.dart';

final bureauProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  return db.from('bureau').select().order('rank', ascending: true);
});

/// Les membres du bureau, nommés par le super admin, visibles par tous.
class BureauSection extends ConsumerWidget {
  const BureauSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final admin = ref.watch(profileProvider).valueOrNull?.isSuperAdmin ?? false;
    final bureau = ref.watch(bureauProvider).valueOrNull ?? const <Map<String, dynamic>>[];
    final people = ref.watch(directoryProvider).valueOrNull ?? const <Profile>[];
    final byId = {for (final p in people) p.id: p};

    Future<void> run(Future<void> Function() action) async {
      await guard(context, action);
      ref.invalidate(bureauProvider);
    }

    Future<void> add() async {
      final taken = {for (final b in bureau) b['member_id']};
      final choice = await showDialog<(String, String)>(
        context: context,
        builder: (_) => PickMember(people.where((p) => !taken.contains(p.id)).toList(),
            canChooseRole: false),
      );
      if (choice == null || !context.mounted) return;
      final position = await askText(context, t.position);
      if (position == null || position.length < 2) return;
      final rank = bureau.isEmpty ? 0 : (bureau.last['rank'] as int) + 1;
      await run(() => db
          .from('bureau')
          .insert({'member_id': choice.$1, 'title': position, 'rank': rank}));
    }

    if (bureau.isEmpty && !admin) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(t.bureau, style: Theme.of(context).textTheme.titleMedium),
      for (final b in bureau)
        Card(
          child: ListTile(
            leading: Avatar(
                byId[b['member_id']]?.photoPath, byId[b['member_id']]?.fullName ?? ''),
            title: Text(byId[b['member_id']]?.fullName ?? '…'),
            subtitle: Text(b['title'] as String),
            trailing: !admin
                ? null
                : IconButton(
                    tooltip: t.remove,
                    icon: const Icon(Icons.close),
                    onPressed: () => run(() => db
                        .from('bureau')
                        .delete()
                        .eq('member_id', b['member_id'] as String)),
                  ),
          ),
        ),
      if (admin)
        TextButton.icon(
          icon: const Icon(Icons.person_add),
          label: Text(t.addToBureau),
          onPressed: add,
        ),
      const SizedBox(height: 16),
    ]);
  }
}

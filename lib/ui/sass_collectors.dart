import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data.dart';
import 'categories.dart';
import 'common.dart';
import 'members_screen.dart' show askText;
import 'method_icon.dart';
import 'money_screen.dart';

List<Row_> _rows(dynamic r) =>
    [for (final e in r as List) Map<String, dynamic>.from(e as Map)];

final mySassCollectorsProvider = FutureProvider.autoDispose.family<List<Row_>, String>(
    (ref, id) async => _rows(await db.rpc('my_sass_collectors', params: {'p_campaign': id})));

final mySassMembersProvider = FutureProvider.autoDispose<List<Row_>>(
    (ref) async => _rows(await db.rpc('my_sass_members')));

final _assignedProvider = FutureProvider.autoDispose.family<List<Row_>, String>((ref, id) async =>
    _rows(await db.from('campaign_collectors').select().eq('campaign_id', id)));

final _peopleProvider = FutureProvider.autoDispose<List<Row_>>((ref) async => _rows(await db
    .from('profiles')
    .select('id, full_name, phone')
    .eq('status', 'accepted')
    .order('full_name', ascending: true)));

/// Le trésorier désigne un collecteur et son numéro pour chaque catégorie.
class SassCollectorsScreen extends ConsumerWidget {
  const SassCollectorsScreen(this.campaign, {super.key});
  final String campaign;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final assigned = ref.watch(_assignedProvider(campaign)).valueOrNull ?? const <Row_>[];
    final people = ref.watch(_peopleProvider).valueOrNull ?? const <Row_>[];

    Future<void> choose(String category, String? member) async {
      String? phone;
      if (member != null) {
        final known = people.firstWhere((p) => p['id'] == member)['phone'] as String? ?? '';
        phone = await askText(context, t.collectorWave, initial: known);
        if (phone == null || !context.mounted) return;
      }
      await guard(context, () async {
        if (member == null) {
          await db
              .from('campaign_collectors')
              .delete()
              .eq('campaign_id', campaign)
              .eq('category_id', category);
        } else {
          await db.from('campaign_collectors').upsert({
            'campaign_id': campaign,
            'category_id': category,
            'member_id': member,
            'phone': phone,
          });
        }
      });
      ref.invalidate(_assignedProvider(campaign));
    }

    return Scaffold(
      appBar: AppBar(title: Text(t.collectors)),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        for (final c in ref.watch(categoriesProvider).valueOrNull ?? const <MemberCategory>[])
          Builder(builder: (_) {
            final current = assigned.where((a) => a['category_id'] == c.id).firstOrNull;
            final id = current?['member_id'] as String? ?? '';
            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: DropdownButtonFormField<String>(
                key: ValueKey('${c.id}:$id:${people.length}'),
                initialValue: people.any((p) => p['id'] == id) ? id : '',
                isExpanded: true,
                decoration: InputDecoration(
                    labelText: c.name, helperText: current?['phone'] as String?),
                items: [
                  DropdownMenuItem(value: '', child: Text(t.noCollector)),
                  for (final p in people)
                    DropdownMenuItem(
                        value: p['id'] as String, child: Text(p['full_name'] as String)),
                ],
                onChanged: (v) => choose(c.id, v!.isEmpty ? null : v),
              ),
            );
          }),
      ]),
    );
  }
}

/// Visible seulement pour un membre chargé de collecter un sass.
class MySassButton extends ConsumerWidget {
  const MySassButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(mySassMembersProvider).valueOrNull?.isEmpty ?? true) {
      return const SizedBox.shrink();
    }
    return FilledButton.tonalIcon(
      icon: const Icon(Icons.groups),
      label: Text(context.t.mySass),
      onPressed: () => Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => const MySassScreen())),
    );
  }
}

class MySassScreen extends ConsumerWidget {
  const MySassScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final rows = ref.watch(mySassMembersProvider).valueOrNull ?? const <Row_>[];
    final campaigns = {for (final r in rows) r['campaign_id'] as String: r['title'] as String};

    Future<void> run(Future<dynamic> Function() action) async {
      await guard(context, () async {
        await action();
      });
      ref.invalidate(mySassMembersProvider);
    }

    Future<int?> askAmount(String initial) async =>
        int.tryParse(await askText(context, t.amount, initial: initial) ?? '');

    Future<void> confirmPending(Row_ r) => run(() async {
          final waiting = await db
              .from('payments')
              .select('id')
              .eq('campaign_id', r['campaign_id'] as String)
              .eq('member_id', r['member_id'] as String)
              .eq('collector_id', db.auth.currentUser!.id)
              .eq('status', 'pending');
          for (final p in waiting) {
            await db.rpc('decide_payment',
                params: {'p_payment': p['id'], 'p_ok': true, 'p_note': ''});
          }
        });

    Future<void> record(Row_ r, String method) async {
      final rest = (r['due'] as int) - (r['paid'] as num).toInt();
      final amount = await askAmount(rest > 0 ? '$rest' : '');
      if (amount == null) return;
      await run(() => db.rpc('record_payment', params: {
            'p_request': newRequestId(),
            'p_member': r['member_id'],
            'p_campaign': r['campaign_id'],
            'p_amount': amount,
            'p_method': method,
          }));
    }

    Future<void> notify(String campaign) async {
      var unpaid = true;
      var message = '';
      final send = await showDialog<bool>(
        context: context,
        builder: (dialog) => StatefulBuilder(
          builder: (_, setState) => AlertDialog(
            title: Text(t.sendNotice),
            content: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(maxLength: 300, maxLines: 3, onChanged: (v) => message = v),
              CheckboxListTile(
                  title: Text(t.onlyUnpaid),
                  value: unpaid,
                  onChanged: (v) => setState(() => unpaid = v!)),
            ]),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialog), child: Text(t.cancel)),
              FilledButton(
                  onPressed: () => Navigator.pop(dialog, true), child: Text(t.confirm)),
            ],
          ),
        ),
      );
      if (send != true || !context.mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      await guard(context, () async {
        final count = await db.rpc('notify_sass',
            params: {'p_campaign': campaign, 'p_message': message, 'p_unpaid': unpaid}) as int;
        messenger.showSnackBar(SnackBar(content: Text(t.noticeSent(count))));
      });
    }

    Future<void> hand(String campaign) async {
      final amount = await askAmount('');
      if (amount == null) return;
      await run(() => db.from('handovers').insert({'campaign_id': campaign, 'amount': amount}));
    }

    return Scaffold(
      appBar: AppBar(title: Text(t.mySass)),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        for (final c in campaigns.entries) ...[
          Text(c.value, style: Theme.of(context).textTheme.titleMedium),
          Wrap(spacing: 8, children: [
            OutlinedButton.icon(
                icon: const Icon(Icons.notifications),
                label: Text(t.sendNotice),
                onPressed: () => notify(c.key)),
            OutlinedButton.icon(
                icon: const Icon(Icons.account_balance),
                label: Text(t.handToTreasurer),
                onPressed: () => hand(c.key)),
          ]),
          for (final r in rows.where((r) => r['campaign_id'] == c.key))
            ListTile(
              title: Text(r['full_name'] as String),
              subtitle: Text('${francs(r['paid'])} / ${francs(r['due'])}'
                  '${(r['pending'] as num) > 0 ? ' · ${t.toCheck} ${francs(r['pending'])}' : ''}'),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                if ((r['pending'] as num) > 0)
                  IconButton(
                      tooltip: t.confirm,
                      icon: const Icon(Icons.check_circle),
                      onPressed: () => confirmPending(r)),
                for (final m in const ['cash', 'wave'])
                  IconButton(icon: MethodIcon(m), onPressed: () => record(r, m)),
              ]),
            ),
          const Divider(),
        ],
      ]),
    );
  }
}

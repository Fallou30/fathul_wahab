import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data.dart';
import '../dates.dart';
import 'announcements_screen.dart';
import 'categories.dart';
import 'commissions_screen.dart';
import 'cash_export.dart';
import 'common.dart';
import 'members_screen.dart';
import 'method_icon.dart';
import 'money_screen.dart';
import 'voice.dart';
import 'voice_draft.dart';
import 'notifications_screen.dart' show localized;
import 'programs.dart';
import 'sass_collectors.dart';
import 'profile.dart';

Row_ _map(dynamic r) => Map<String, dynamic>.from(r as Map);

final thursdayListProvider =
    FutureProvider.autoDispose.family<List<Row_>, DateTime>((ref, day) async {
  final rows = await db.rpc('thursday_list', params: {'p_day': isoDay(day)}) as List;
  return rows.map(_map).toList();
});

/// Les paiements que la base me laisse voir, par état.
final paymentsByStatusProvider =
    FutureProvider.autoDispose.family<List<Row_>, String>((ref, status) async {
  return db
      .from('payments')
      .select('*, campaigns(title)')
      .eq('status', status)
      .order('created_at', ascending: status == 'pending')
      .limit(100);
});

final handoversProvider = FutureProvider.autoDispose<List<Row_>>((ref) async {
  return db.from('handovers').select().order('created_at', ascending: false).limit(30);
});

final expensesProvider = FutureProvider.autoDispose<List<Row_>>((ref) async {
  return db.from('expenses').select().order('spent_on', ascending: false).limit(100);
});

final moneyTotalsProvider = FutureProvider.autoDispose<Row_?>((ref) async {
  final rows = await db.rpc('money_totals') as List;
  return rows.isEmpty ? null : _map(rows.first);
});

Map<String, String> _names(WidgetRef ref) => {
      for (final p in ref.watch(directoryProvider).valueOrNull ?? const <Profile>[])
        p.id: p.fullName,
    };

void _refresh(WidgetRef ref) {
  ref.invalidate(thursdayListProvider);
  ref.invalidate(paymentsByStatusProvider);
  ref.invalidate(handoversProvider);
  ref.invalidate(expensesProvider);
  ref.invalidate(moneyTotalsProvider);
  refreshMoney(ref);
}

class CollectionScreen extends ConsumerWidget {
  const CollectionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final superAdmin = ref.watch(profileProvider).valueOrNull?.isSuperAdmin ?? false;
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(t.cashDesk),
          actions: [
            IconButton(
                tooltip: t.refresh,
                icon: const Icon(Icons.refresh),
                onPressed: () => _refresh(ref)),
            if (superAdmin)
              IconButton(
                tooltip: t.moneySettings,
                icon: const Icon(Icons.tune),
                onPressed: () async {
                  await Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => const MoneySettingsScreen()));
                  ref.invalidate(moneySettingsProvider);
                },
              ),
          ],
          bottom: TabBar(
              tabs: [Tab(text: t.thursdayTab), Tab(text: t.toCheck), Tab(text: t.cashDesk)]),
        ),
        body: const TabBarView(children: [_ThursdayTab(), _PendingTab(), _DeskTab()]),
      ),
    );
  }
}

/// Montant, et au besoin le moyen de paiement.
Future<(int, String)?> askAmount(BuildContext context, String title,
    {int unit = 0, List<String> methods = const []}) {
  var value = unit > 0 ? '$unit' : '';
  var method = methods.isEmpty ? '' : methods.first;
  final field = TextEditingController(text: value);
  return showDialog<(int, String)>(
    context: context,
    builder: (dialog) => StatefulBuilder(
      builder: (_, setState) => AlertDialog(
        title: Text(title),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          if (methods.isNotEmpty)
            Wrap(spacing: 8, children: [
              for (final m in methods)
                ChoiceChip(
                    label: MethodIcon(m),
                    selected: method == m,
                    onSelected: (_) => setState(() => method = m)),
            ]),
          if (unit > 0)
            Wrap(spacing: 8, children: [
              for (final n in const [1, 5, 10])
                ActionChip(
                    label: Text(francs(unit * n)),
                    onPressed: () => setState(() => field.text = '${unit * n}')),
            ]),
          TextField(
            controller: field,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(labelText: context.t.amount),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialog), child: Text(context.t.cancel)),
          FilledButton(
              onPressed: () {
                final n = int.tryParse(field.text) ?? 0;
                if (n > 0) Navigator.pop(dialog, (n, method));
              },
              child: Text(context.t.confirm)),
        ],
      ),
    ),
  );
}

/// Le jeudi : qui a donné en espèces, qui a envoyé par Wave, qui est à jour.
class _ThursdayTab extends ConsumerStatefulWidget {
  const _ThursdayTab();

  @override
  ConsumerState<_ThursdayTab> createState() => _ThursdayTabState();
}

class _ThursdayTabState extends ConsumerState<_ThursdayTab> {
  DateTime? chosenDay;
  String query = '';

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final lang = Localizations.localeOf(context).languageCode;
    final me = ref.watch(profileProvider).valueOrNull;
    final collector =
        (me?.isSuperAdmin ?? false) || (me?.has('treasurer') ?? false) || (me?.has('collector') ?? false);
    final unit = ref.watch(moneySettingsProvider).valueOrNull?['weekly_amount'] as int? ?? 100;
    // Jusqu'à deux jours après : le dahira passé. Ensuite : le prochain.
    final today = DateTime.now();
    final dahiraDay = ref.watch(dahiraDayProvider);
    final since = (today.weekday - dahiraDay + 7) % 7;
    final day = chosenDay ??
        DateTime(today.year, today.month, today.day + (since <= 2 ? -since : 7 - since));

    Future<void> record(Row_ row) async {
      final choice = await askAmount(context, row['full_name'] as String,
          unit: unit, methods: const ['cash', 'wave']);
      if (choice == null || !mounted) return;
      final now = DateTime.now();
      await guard(
          context,
          () => db.rpc('record_payment', params: {
                'p_request': newRequestId(),
                'p_member': row['member_id'],
                'p_campaign': null,
                'p_amount': choice.$1,
                'p_method': choice.$2,
                'p_day': isoDay(day.isAfter(now) ? now : day),
              }));
      if (mounted) _refresh(ref);
    }

    return Column(children: [
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        IconButton(
            icon: const Icon(Icons.chevron_left),
            onPressed: () =>
                setState(() => chosenDay = DateTime(day.year, day.month, day.day - 7))),
        Text(formatDay(day, lang), style: Theme.of(context).textTheme.titleMedium),
        IconButton(
            icon: const Icon(Icons.chevron_right),
            onPressed: () =>
                setState(() => chosenDay = DateTime(day.year, day.month, day.day + 7))),
      ]),
      Expanded(
        child: Loaded<List<Row_>>(
          ref.watch(thursdayListProvider(day)),
          onRetry: () => ref.invalidate(thursdayListProvider),
          (rows) {
            num sum(String key) => rows.fold<num>(0, (total, r) => total + (r[key] as num));
            final shown = rows
                .where((r) =>
                    (r['full_name'] as String).toLowerCase().contains(query.toLowerCase()))
                .toList();
            return ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: shown.length + 1,
              itemBuilder: (_, i) {
                if (i == 0) {
                  return Column(children: [
                    Text('${t.cash} : ${francs(sum('cash'))} · '
                        '${t.mobile} : ${francs(sum('mobile'))}'),
                    Text('${t.covered} : '
                        '${rows.where((r) => r['covered'] == true).length} / ${rows.length}'),
                    TextField(
                      decoration: InputDecoration(labelText: t.search),
                      onChanged: (v) => setState(() => query = v),
                    ),
                  ]);
                }
                final r = shown[i - 1];
                final until = r['covered_until'] as String?;
                return ListTile(
                  leading: Icon(
                      r['covered'] == true ? Icons.check_circle : Icons.radio_button_unchecked),
                  title: Text(r['full_name'] as String),
                  subtitle: Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
                    if (until != null) Text(t.paidUntil(formatDay(DateTime.parse(until), lang))),
                    for (final (method, value) in [('cash', r['cash']), ('wave', r['mobile'])])
                      if ((value as num) > 0)
                        Row(mainAxisSize: MainAxisSize.min, children: [
                          MethodIcon(method, size: 18),
                          Text(' ${francs(value)}'),
                        ]),
                    if ((r['pending'] as num) > 0) Text('${t.toCheck} ${francs(r['pending'])}'),
                  ]),
                  trailing: !collector
                      ? null
                      : IconButton(
                          tooltip: t.recordCash,
                          icon: const Icon(Icons.add_card),
                          onPressed: () => record(r),
                        ),
                );
              },
            );
          },
        ),
      ),
    ]);
  }
}

/// Les envois signalés par les membres, à comparer avec son compte Wave.
class _PendingTab extends ConsumerWidget {
  const _PendingTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final lang = Localizations.localeOf(context).languageCode;
    final me = ref.watch(profileProvider).valueOrNull;
    final treasurer = (me?.isSuperAdmin ?? false) || (me?.has('treasurer') ?? false);
    final collector = treasurer || (me?.has('collector') ?? false);
    final names = _names(ref);

    return Loaded<List<Row_>>(
      ref.watch(paymentsByStatusProvider('pending')),
      onRetry: () => ref.invalidate(paymentsByStatusProvider),
      (rows) => rows.isEmpty
          ? Center(child: Text(t.none))
          : ListView(padding: const EdgeInsets.all(12), children: [
              for (final p in rows)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${names[p['member_id']] ?? '…'} · ${francs(p['amount'])}',
                          style: Theme.of(context).textTheme.titleMedium),
                      Text([
                        (p['campaigns'] as Map?)?['title'] as String? ?? t.weeklyFee,
                        formatDay(DateTime.parse(p['paid_on'] as String), lang),
                        if ((p['reference'] as String).isNotEmpty) p['reference'] as String,
                      ].join(' · ')),
                      MethodIcon(p['method'] as String),
                      if (p['campaign_id'] == null ? collector : treasurer)
                        Wrap(spacing: 8, children: [
                          for (final ok in const [true, false])
                            OutlinedButton(
                              onPressed: () async {
                                await guard(
                                    context,
                                    () => db.rpc('decide_payment', params: {
                                          'p_payment': p['id'],
                                          'p_ok': ok,
                                          'p_note': '',
                                        }));
                                _refresh(ref);
                              },
                              child: Text(ok ? t.confirm : t.reject),
                            ),
                        ]),
                    ]),
                  ),
                ),
            ]),
    );
  }
}

/// Versements du collecteur, collectes, dépenses et solde.
class _DeskTab extends ConsumerWidget {
  const _DeskTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final lang = Localizations.localeOf(context).languageCode;
    final me = ref.watch(profileProvider).valueOrNull;
    final treasurer = (me?.isSuperAdmin ?? false) || (me?.has('treasurer') ?? false);
    final auditor = treasurer || (me?.has('auditor') ?? false);
    final collector = treasurer || (me?.has('collector') ?? false);
    // Seul le trésorier confirme qu'il a reçu l'argent.
    final receiver = me?.has('treasurer') ?? false;
    final collectors = ref.watch(collectorsProvider).valueOrNull ?? const <Row_>[];
    if (treasurer && (me?.can('manage_members') ?? false)) ref.watch(allProfilesProvider);
    final names = _names(ref);
    final title = Theme.of(context).textTheme.titleMedium;
    final handovers = ref.watch(handoversProvider).valueOrNull ?? const <Row_>[];
    final campaigns = ref.watch(campaignsProvider).valueOrNull ?? const <Row_>[];
    final expenses =
        auditor ? ref.watch(expensesProvider).valueOrNull ?? const <Row_>[] : const <Row_>[];
    final confirmed = auditor
        ? ref.watch(paymentsByStatusProvider('confirmed')).valueOrNull ?? const <Row_>[]
        : const <Row_>[];
    final totals = auditor ? ref.watch(moneyTotalsProvider).valueOrNull : null;

    Future<void> run(Future<void> Function() action) async {
      await guard(context, action);
      _refresh(ref);
    }

    String date(Object? iso) => formatDay(DateTime.parse(iso as String), lang);

    return ListView(padding: const EdgeInsets.all(12), children: [
      if (totals != null)
        Card(
          child: ListTile(
            trailing: (me?.isSuperAdmin ?? false) ||
                    (me?.has('treasurer') ?? false) ||
                    (me?.has('auditor') ?? false)
                ? IconButton(
                    tooltip: 'PDF',
                    icon: const Icon(Icons.picture_as_pdf),
                    onPressed: () => guard(context, exportCash))
                : null,
            title: Text(
                '${t.balance} : ${francs((totals['collected'] as num) - (totals['spent'] as num))}'),
            subtitle: Text('${t.collected} : ${francs(totals['collected'])} · '
                '${t.spent} : ${francs(totals['spent'])}'),
          ),
        ),
      Text(t.handovers, style: title),
      for (final h in handovers)
        ListTile(
          title: Text('${francs(h['amount'])} · ${date(h['day'])}'),
          subtitle: Text([
            campaigns
                    .where((c) => c['id'] == h['campaign_id'])
                    .map((c) => c['title'] as String)
                    .firstOrNull ??
                (h['campaign_id'] == null ? t.weeklyCollection : '…'),
            names[h['collector_id']] ?? '…',
            h['confirmed_by'] == null ? t.toCheck : t.confirmed,
          ].join(' · ')),
          trailing: receiver && h['confirmed_by'] == null
              ? FilledButton(
                  onPressed: () => run(() => db
                      .from('handovers')
                      .update({'confirmed_by': me!.id}).eq('id', h['id'] as String)),
                  child: Text(t.received))
              : null,
        ),
      if (collector)
        OutlinedButton.icon(
          icon: const Icon(Icons.handshake),
          label: Text(t.handover),
          onPressed: () async {
            final target = await _pickCampaign(context,
                campaigns.where((c) => c['closed'] != true).toList(), t.weeklyCollection,
                title: t.handoverFor);
            if (target == null || !context.mounted) return;
            final choice = await askAmount(context, t.handover);
            if (choice == null || !context.mounted) return;
            await run(() => db.from('handovers').insert({
                  'day': isoDay(DateTime.now()),
                  'amount': choice.$1,
                  'campaign_id': target.isEmpty ? null : target,
                }));
          },
        ),
      if (treasurer) ...[
        const SizedBox(height: 16),
        Text(t.collectors, style: title),
        for (final c in collectors)
          ListTile(
            title: Text(c['full_name'] as String),
            subtitle: Text(c['phone'] as String, textDirection: TextDirection.ltr),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              IconButton(
                  tooltip: t.collectorWave,
                  icon: const Icon(Icons.edit),
                  onPressed: () async {
                    final number =
                        await askText(context, t.collectorWave, initial: c['phone'] as String);
                    if (number == null || number.length < 6) return;
                    await run(() => db
                        .from('collectors')
                        .update({'phone': number}).eq('member_id', c['member_id'] as String));
                    ref.invalidate(collectorsProvider);
                  }),
              IconButton(
                  tooltip: t.remove,
                  icon: const Icon(Icons.close),
                  onPressed: () async {
                    await run(() => db
                        .from('collectors')
                        .delete()
                        .eq('member_id', c['member_id'] as String));
                    ref.invalidate(collectorsProvider);
                  }),
            ]),
          ),
        OutlinedButton.icon(
          icon: const Icon(Icons.person_add),
          label: Text(t.addCollector),
          onPressed: () async {
            // Les fiches complètes (avec numéro) si j'y ai droit, sinon l'annuaire.
            final people = (me?.can('manage_members') ?? false)
                ? (await ref.read(allProfilesProvider.future)).where((p) => p.accepted).toList()
                : await ref.read(directoryProvider.future);
            if (!context.mounted) return;
            final member = await showDialog<(String, String)>(
                context: context,
                builder: (_) => PickMember(
                    people.where((p) => !collectors.any((c) => c['member_id'] == p.id)).toList(),
                    canChooseRole: false));
            if (member == null || !context.mounted) return;
            final number = await askText(context, t.collectorWave,
                initial: people.firstWhere((p) => p.id == member.$1).phone);
            if (number == null || number.length < 6) return;
            await run(
                () => db.from('collectors').insert({'member_id': member.$1, 'phone': number}));
            ref.invalidate(collectorsProvider);
          },
        ),
      ],
      const SizedBox(height: 16),
      Text(t.campaigns, style: title),
      for (final c in campaigns)
        Card(
          child: ExpansionTile(
            title: Text(c['title'] as String),
            subtitle: Text([
              '${francs(c['collected'])}${c['goal'] == null ? '' : ' / ${francs(c['goal'])}'}',
              // Nombre de personnes qui ont versé, sur le nombre concerné.
              '${c['payers']} / ${c['expected']}',
              if (c['closed'] == true) t.closedCampaign,
            ].join(' · ')),
            children: [
              ...progress(context, c),
              if (treasurer && c['closed'] != true) ...[
                TextButton.icon(
                  icon: const Icon(Icons.add_card),
                  label: Text(t.recordPayment),
                  onPressed: () async {
                    final people =
                        ref.read(directoryProvider).valueOrNull ?? const <Profile>[];
                    final member = await showDialog<(String, String)>(
                        context: context,
                        builder: (_) => PickMember(people, canChooseRole: false));
                    if (member == null || !context.mounted) return;
                    final choice = await askAmount(
                        context, names[member.$1] ?? c['title'] as String,
                        methods: const ['cash', 'wave', 'om']);
                    if (choice == null || !context.mounted) return;
                    await run(() => db.rpc('record_payment', params: {
                          'p_request': newRequestId(),
                          'p_member': member.$1,
                          'p_campaign': c['id'],
                          'p_amount': choice.$1,
                          'p_method': choice.$2,
                          'p_day': isoDay(DateTime.now()),
                        }));
                  },
                ),
                VoiceButtons('campaign:${c['id']}',
                    text: '${c['title']}. ${c['details']}',
                    canRecord: treasurer || (me != null && isAdmin(me))),
                if (ref.watch(_byCategoryProvider).valueOrNull?.contains(c['id']) ?? false)
                  TextButton.icon(
                    icon: const Icon(Icons.group_add),
                    label: Text(t.collectors),
                    onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                        builder: (_) => SassCollectorsScreen(c['id'] as String))),
                  ),
                TextButton.icon(
                  icon: const Icon(Icons.lock),
                  label: Text(t.closeCampaign),
                  onPressed: () async {
                    if (await confirmAction(context, t.closeCampaign)) {
                      await run(() => db
                          .from('campaigns')
                          .update({'closed': true}).eq('id', c['id'] as String));
                    }
                  },
                ),
              ],
            ],
          ),
        ),
      if (treasurer)
        FilledButton.icon(
          icon: const Icon(Icons.add),
          label: Text(t.newCampaign),
          onPressed: () async {
            await Navigator.of(context)
                .push(MaterialPageRoute<void>(builder: (_) => const CampaignForm()));
            _refresh(ref);
          },
        ),
      if (auditor) ...[
        const SizedBox(height: 16),
        Text(t.expenses, style: title),
        for (final e in expenses)
          ListTile(
            title: Text('${francs(e['amount'])} · ${e['label']}',
                style: e['cancelled'] == true
                    ? const TextStyle(decoration: TextDecoration.lineThrough)
                    : null),
            subtitle: Text(date(e['spent_on'])),
            trailing: treasurer && e['cancelled'] != true
                ? IconButton(
                    tooltip: t.cancel,
                    icon: const Icon(Icons.close),
                    onPressed: () async {
                      if (await confirmAction(context, '${t.cancel} : ${e['label']}')) {
                        await run(() => db
                            .from('expenses')
                            .update({'cancelled': true}).eq('id', e['id'] as String));
                      }
                    },
                  )
                : null,
          ),
        if (treasurer)
          OutlinedButton.icon(
            icon: const Icon(Icons.remove_circle_outline),
            label: Text(t.newExpense),
            onPressed: () async {
              final label = await askText(context, t.expenseLabel);
              if (label == null || label.length < 2 || !context.mounted) return;
              final choice = await askAmount(context, label);
              if (choice == null || !context.mounted) return;
              final campaign = await _pickCampaign(
                  context, campaigns.where((c) => c['closed'] != true).toList(), t.cashDesk);
              if (campaign == null || !context.mounted) return;
              await run(() => db.from('expenses').insert({
                    'label': label,
                    'amount': choice.$1,
                    'campaign_id': campaign.isEmpty ? null : campaign,
                  }));
            },
          ),
        const SizedBox(height: 16),
        Text(t.confirmed, style: title),
        for (final p in confirmed)
          ListTile(
            leading: MethodIcon(p['method'] as String),
            title: Text('${names[p['member_id']] ?? '…'} · ${francs(p['amount'])}'),
            subtitle: Text([
              (p['campaigns'] as Map?)?['title'] as String? ?? t.weeklyFee,
              date(p['paid_on']),
            ].join(' · ')),
            trailing: treasurer
                ? IconButton(
                    tooltip: t.cancelPayment,
                    icon: const Icon(Icons.close),
                    onPressed: () async {
                      final reason = await askText(context, t.reason);
                      if (reason == null || reason.isEmpty || !context.mounted) return;
                      await run(() => db.rpc('cancel_payment',
                          params: {'p_payment': p['id'], 'p_note': reason}));
                    },
                  )
                : null,
          ),
      ],
    ]);
  }
}

/// Rattacher à une collecte : « » pour le premier choix (caisse, dahira), null si on abandonne.
Future<String?> _pickCampaign(BuildContext context, List<Row_> campaigns, String first,
    {String? title}) {
  if (campaigns.isEmpty) return Future.value('');
  return showDialog<String>(
    context: context,
    builder: (dialog) => SimpleDialog(
      title: Text(title ?? context.t.campaigns),
      children: [
        SimpleDialogOption(onPressed: () => Navigator.pop(dialog, ''), child: Text(first)),
        for (final c in campaigns)
          SimpleDialogOption(
              onPressed: () => Navigator.pop(dialog, c['id'] as String),
              child: Text(c['title'] as String)),
      ],
    ),
  );
}

final _byCategoryProvider = FutureProvider.autoDispose<Set<String>>((ref) async => {
      for (final r in await db.from('campaigns').select('id').eq('by_category', true).eq('kind', 'sass'))
        r['id'] as String
    });

/// Clé : « colonne:valeur », vide pour tout le dahira.
final _targetsProvider = FutureProvider.autoDispose.family<int, String>((ref, key) async {
  final parts = key.split(':');
  String? only(String column) => parts.first == column ? parts.last : null;
  return await db.rpc('count_targets', params: {
    'p_commission': only('commission_id'),
    'p_cell': only('cell_id'),
    'p_duty': only('duty'),
    'p_gender': only('gender'),
    'p_category': only('category_id'),
  }) as int;
});

class CampaignForm extends ConsumerStatefulWidget {
  const CampaignForm({super.key});

  @override
  ConsumerState<CampaignForm> createState() => _CampaignFormState();
}

class _CampaignFormState extends ConsumerState<CampaignForm> {
  final title = TextEditingController();
  final details = TextEditingController();
  final amount = TextEditingController();
  final goal = TextEditingController();
  final beneficiary = TextEditingController();
  String kind = 'sass';
  String purpose = 'project';
  String audience = '';
  DateTime? due;
  bool busy = false;
  String program = '';
  Draft? voice;
  bool byCategory = false;
  bool solicit = false;
  final helpers = <String, TextEditingController>{};
  final helperNames = <String, String>{};
  final shares = <String, TextEditingController>{};

  @override
  void dispose() {
    for (final c in [title, details, amount, goal, beneficiary, ...shares.values, ...helpers.values]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> chooseHelpers() async {
    final people = await ref.read(directoryProvider.future);
    if (!mounted) return;
    final chosen = await showDialog<Set<String>>(
        context: context, builder: (_) => PickMembers(people, helpers.keys.toSet()));
    if (chosen == null || !mounted) return;
    setState(() {
      helpers.removeWhere((id, _) => !chosen.contains(id));
      for (final p in people.where((p) => chosen.contains(p.id))) {
        helpers.putIfAbsent(p.id, TextEditingController.new);
        helperNames[p.id] = p.fullName;
      }
    });
  }

  Future<void> newCategory() async {
    final name = await askText(context, context.t.name);
    if (name == null || name.length < 2 || !mounted) return;
    String? id;
    await guard(context, () async {
      id = (await db.from('categories').insert({'name': name}).select('id').single())['id']
          as String;
    });
    ref.invalidate(categoriesProvider);
    if (id != null && mounted) await chooseMembers(id!, <String>{});
  }

  Future<void> chooseMembers(String category, Set<String> current) async {
    final people = await ref.read(directoryProvider.future);
    if (!mounted) return;
    final chosen = await showDialog<Set<String>>(
        context: context, builder: (_) => PickMembers(people, current));
    if (chosen == null || !mounted) return;
    await guard(context, () async {
      final added = chosen.difference(current);
      if (added.isNotEmpty) {
        await db.from('category_members').insert(
            [for (final m in added) {'category_id': category, 'member_id': m}]);
      }
      for (final m in current.difference(chosen)) {
        await db.from('category_members').delete().eq('category_id', category).eq('member_id', m);
      }
    });
    ref.invalidate(categoriesProvider);
  }

  Future<void> save() async {
    // Un sass a un montant par membre ; un adiya n'en demande aucun.
    final each = int.tryParse(amount.text) ?? 0;
    final split = kind == 'sass' && byCategory;
    final asked = kind == 'adiya' && solicit;
    final totals = {
      for (final e in shares.entries)
        if ((int.tryParse(e.value.text) ?? 0) > 0) e.key: int.parse(e.value.text),
    };
    if (title.text.trim().length < 2 ||
        (asked && helpers.isEmpty) ||
        (kind == 'sass' && (split ? totals.isEmpty : each < 1))) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.t.required)));
      return;
    }
    setState(() => busy = true);
    final parts = audience.split(':');
    final ok = await guard(context, () async {
      final String id = asked
            ? await db.rpc('create_solicitation', params: {
                'p_title': title.text.trim(),
                'p_details': details.text.trim(),
                'p_due': due == null ? null : isoDay(due!),
                'p_program': program.isEmpty ? null : program,
                'p_goal': int.tryParse(goal.text),
                'p_people': {
                  for (final e in helpers.entries) e.key: int.tryParse(e.value.text) ?? 0,
                },
              })
            as String
            : split
            ? await db.rpc('create_category_sass', params: {
                'p_title': title.text.trim(),
                'p_details': details.text.trim(),
                'p_purpose': program.isEmpty ? purpose : 'event',
                'p_beneficiary': program.isEmpty ? beneficiary.text.trim() : '',
                'p_due': due == null ? null : isoDay(due!),
                'p_program': program.isEmpty ? null : program,
                'p_sex': null,
                'p_shares': totals,
              })
            as String
            : (await db.from('campaigns').insert({
              'program_id': program.isEmpty ? null : program,
              'title': title.text.trim(),
              'details': details.text.trim(),
              'kind': kind,
              'purpose': program.isEmpty ? purpose : 'event',
              'amount': kind == 'sass' ? each : null,
              'goal': kind == 'sass' ? null : int.tryParse(goal.text),
              'beneficiary': program.isEmpty ? beneficiary.text.trim() : '',
              'due': due == null ? null : isoDay(due!),
              if (audience.isNotEmpty) parts.first: parts.last,
            }).select('id').single())['id'] as String;
      final clip = voice;
      if (clip == null) return;
      // La collecte existe déjà : un vocal qui échoue se réenregistre depuis sa carte.
      try {
        final me = db.auth.currentUser!.id;
        final path = '$me/${DateTime.now().microsecondsSinceEpoch}.${clip.extension}';
        await db.storage.from('voices').uploadBinary(path, clip.bytes,
            fileOptions: FileOptions(contentType: audioMime(clip.extension)));
        await db.from('voice_clips').upsert({'key': 'campaign:$id', 'path': path, 'author_id': me});
        ref.invalidate(clipsProvider);
      } catch (e) {
        debugPrint('$e');
      }
    });
    if (!mounted) return;
    setState(() => busy = false);
    if (ok) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final lang = Localizations.localeOf(context).languageCode;
    final targets = audienceOptions(context,
        everyone: true,
        commissions: ref.watch(commissionsProvider).valueOrNull ?? const <Commission>[],
        cells: ref.watch(cellsProvider).valueOrNull ?? const <Cell>[])
      ..addAll([
        ('gender:m', t.male),
        ('gender:f', t.female),
        for (final c in ref.watch(categoriesProvider).valueOrNull ?? const <MemberCategory>[])
          ('category_id:${c.id}', '${t.categories} : ${c.name}'),
      ]);

    Widget number(TextEditingController c, String label) => TextField(
        key: ObjectKey(c),
        controller: c,
        keyboardType: TextInputType.number,
        inputFormatters: [DigitsFormatter()],
        decoration: InputDecoration(labelText: label));

    return Scaffold(
      appBar: AppBar(title: Text(t.newCampaign)),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        TextField(
            controller: title,
            readOnly: program.isNotEmpty,
            decoration: InputDecoration(labelText: t.title)),
        TextField(
            controller: details,
            minLines: 2,
            maxLines: 6,
            decoration: InputDecoration(labelText: t.details)),
        const SizedBox(height: 12),
        SegmentedButton<String>(
          showSelectedIcon: false,
          segments: [
            ButtonSegment(value: 'sass', label: Text(t.sass)),
            ButtonSegment(value: 'adiya', label: Text(t.adiya)),
          ],
          selected: {kind},
          onSelectionChanged: (s) => setState(() => kind = s.first),
        ),
        if (kind == 'sass') ...[
          SwitchListTile(
              title: Text(t.amountByCategory),
              value: byCategory,
              onChanged: (v) => setState(() => byCategory = v)),
          if (!byCategory)
            TextField(
                controller: amount,
                keyboardType: TextInputType.number,
                inputFormatters: [DigitsFormatter()],
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(labelText: t.eachMember))
          else ...[
            if (ref.watch(categoriesProvider).hasError)
              Text('${ref.watch(categoriesProvider).error}'),
            for (final c in ref.watch(categoriesProvider).valueOrNull ?? const <MemberCategory>[])
              Builder(key: ValueKey(c.id), builder: (_) {
                final field = shares.putIfAbsent(c.id, TextEditingController.new);
                final total = int.tryParse(field.text) ?? 0;
                final count = c.members.length;
                return Row(children: [
                  Expanded(
                    child: TextField(
                      controller: field,
                      keyboardType: TextInputType.number,
                      inputFormatters: [DigitsFormatter()],
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: '${c.name} ($count)',
                        helperText: total > 0
                            ? '${t.eachMember} : $count × $total = ${francs(total * count)}'
                            : t.eachMember,
                      ),
                    ),
                  ),
                  IconButton(
                      tooltip: t.members,
                      icon: const Icon(Icons.group_add),
                      onPressed: () => chooseMembers(c.id, c.members)),
                ]);
              }),
            TextButton.icon(
                icon: const Icon(Icons.add),
                label: Text(t.newCategory),
                onPressed: newCategory),
            Text(
                '${t.totalGoal} : ${francs([
                  for (final c
                      in ref.watch(categoriesProvider).valueOrNull ?? const <MemberCategory>[])
                    (int.tryParse(shares[c.id]?.text ?? '') ?? 0) * c.members.length
                ].fold<int>(0, (a, b) => a + b))}',
                style: Theme.of(context).textTheme.titleMedium),
          ],
        ],
        if (kind == 'adiya') ...[
          SwitchListTile(
              title: Text(t.solicit),
              value: solicit,
              onChanged: (v) => setState(() => solicit = v)),
          if (solicit) ...[
            OutlinedButton.icon(
                icon: const Icon(Icons.group_add),
                label: Text(t.members),
                onPressed: chooseHelpers),
            for (final e in helpers.entries)
              number(e.value, '${helperNames[e.key]} (${t.amount})'),
          ],
        ],
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: program,
          isExpanded: true,
          decoration: InputDecoration(labelText: t.program),
          items: [
            DropdownMenuItem(value: '', child: Text(t.none)),
            for (final p in ref.watch(programsProvider).valueOrNull ?? const <Map<String, dynamic>>[])
              DropdownMenuItem(value: p['id'] as String, child: Text(localized(p, 'name', lang))),
          ],
          onChanged: (v) => setState(() {
            program = v!;
            final chosen = (ref.read(programsProvider).valueOrNull ?? const [])
                .where((p) => p['id'] == v)
                .firstOrNull;
            title.text = chosen == null ? '' : localized(chosen, 'name', lang);
          }),
        ),
        const SizedBox(height: 12),
        if (program.isEmpty)
        DropdownButtonFormField<String>(
          initialValue: purpose,
          decoration: InputDecoration(labelText: t.purpose),
          items: [
            DropdownMenuItem(value: 'project', child: Text(t.project)),
            DropdownMenuItem(value: 'event', child: Text(t.event)),
            DropdownMenuItem(value: 'social', child: Text(t.social)),
          ],
          onChanged: (v) => setState(() => purpose = v!),
        ),
        if (kind == 'adiya') number(goal, t.goal),
        if (kind == 'sass' && !byCategory)
          Builder(builder: (_) {
            final count = ref.watch(_targetsProvider(audience)).valueOrNull;
            final each = int.tryParse(amount.text) ?? 0;
            return ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(t.totalGoal),
              subtitle: count == null ? null : Text('$count × ${francs(each)}'),
              trailing: count == null
                  ? null
                  : Text(francs(count * each), style: Theme.of(context).textTheme.titleMedium),
            );
          }),
        if (program.isEmpty)
        TextField(
            controller: beneficiary,
            decoration: InputDecoration(labelText: t.beneficiary)),
        const SizedBox(height: 12),
        if (!(kind == 'sass' && byCategory) && !(kind == 'adiya' && solicit))
        DropdownButtonFormField<String>(
          initialValue: audience,
          isExpanded: true,
          decoration: InputDecoration(labelText: t.audience),
          items: [
            for (final (value, label) in targets)
              DropdownMenuItem(value: value, child: Text(label)),
          ],
          onChanged: (v) => setState(() => audience = v!),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          icon: const Icon(Icons.event),
          label: Text(due == null ? t.dueDate : formatDay(due!, lang)),
          onPressed: () async {
            final now = DateTime.now();
            final chosen = await showDatePicker(
                context: context,
                initialDate: now,
                firstDate: now,
                lastDate: now.add(const Duration(days: 730)));
            if (chosen != null && mounted) setState(() => due = chosen);
          },
        ),
        const SizedBox(height: 12),
        VoiceDraft(value: voice, onChanged: (v) => setState(() => voice = v)),
        const SizedBox(height: 24),
        FilledButton(onPressed: busy ? null : save, child: Text(t.publish)),
      ]),
    );
  }
}

/// Numéros et montant, réservés au super admin.
class MoneySettingsScreen extends ConsumerStatefulWidget {
  const MoneySettingsScreen({super.key});

  @override
  ConsumerState<MoneySettingsScreen> createState() => _MoneySettingsScreenState();
}

class _MoneySettingsScreenState extends ConsumerState<MoneySettingsScreen> {
  static const keys = ['weekly_amount', 'treasurer_name', 'treasurer_wave', 'treasurer_om'];
  int weekday = 4;
  late final members = db.from('profiles').select().eq('status', 'accepted').order('full_name', ascending: true);
  final fields = {for (final k in keys) k: TextEditingController()};
  bool filled = false;

  @override
  void dispose() {
    for (final c in fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> save() async {
    final weekly = int.tryParse(fields['weekly_amount']!.text.trim()) ?? 0;
    if (weekly < 1) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.t.required)));
      return;
    }
    final ok = await guard(
        context,
        () => db.from('money_settings').update({
              for (final k in keys) k: fields[k]!.text.trim(),
              'weekly_amount': weekly,
              'dahira_weekday': weekday,
            }).eq('id', true));
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final lang = Localizations.localeOf(context).languageCode;
    final labels = {
      'weekly_amount': t.weeklyAmount,
      'treasurer_name': t.treasurerName,
      'treasurer_wave': t.treasurerWave,
      'treasurer_om': t.treasurerOm,
    };
    return Scaffold(
      appBar: AppBar(title: Text(t.moneySettings)),
      body: Loaded<Row_>(
        ref.watch(moneySettingsProvider),
        onRetry: () => ref.invalidate(moneySettingsProvider),
        (settings) {
          if (!filled) {
            filled = true;
            for (final k in keys) {
              fields[k]!.text = '${settings[k]}';
            }
            weekday = settings['dahira_weekday'] as int? ?? 4;
            if (fields['treasurer_name']!.text.isEmpty) {
              members.then((list) {
                final m = list
                    .where((m) => (m['duties'] as List? ?? const []).contains('treasurer'))
                    .firstOrNull;
                if (m == null || !mounted) return;
                fields['treasurer_name']!.text = '${m['full_name']}';
                for (final k in ['treasurer_wave', 'treasurer_om']) {
                  if (fields[k]!.text.isEmpty) fields[k]!.text = '${m['phone'] ?? ''}';
                }
              });
            }
          }
          return ListView(padding: const EdgeInsets.all(16), children: [
            DropdownButtonFormField<int>(
              initialValue: weekday,
              decoration: InputDecoration(labelText: t.dahiraDay),
              items: [
                for (var d = 1; d <= 7; d++)
                  DropdownMenuItem(value: d, child: Text(weekdayName(d, lang))),
              ],
              onChanged: (v) => setState(() => weekday = v!),
            ),
            // Choisir un membre remplit le nom et le numéro, qui restent modifiables.
            FutureBuilder(
              future: members,
              builder: (_, snapshot) => DropdownButtonFormField<int>(
                decoration: InputDecoration(labelText: t.chooseTreasurer),
                items: [
                  for (final (i, m) in (snapshot.data ?? const []).indexed)
                    DropdownMenuItem(value: i, child: Text('${m['full_name']}')),
                ],
                onChanged: (i) {
                  final m = snapshot.data![i!];
                  fields['treasurer_name']!.text = '${m['full_name']}';
                  for (final k in ['treasurer_wave', 'treasurer_om']) {
                    fields[k]!.text = '${m['phone'] ?? ''}';
                  }
                },
              ),
            ),
            for (final k in keys)
              TextField(
                controller: fields[k],
                keyboardType: k.endsWith('name') ? TextInputType.name : TextInputType.phone,
                decoration: InputDecoration(labelText: labels[k]),
              ),
            const SizedBox(height: 24),
            FilledButton(onPressed: save, child: Text(t.save)),
          ]);
        },
      ),
    );
  }
}

/// Chiffres seulement. Accepte aussi la rangée d'un clavier AZERTY sans Majuscule
/// et les chiffres arabes, que le filtre simple effaçait sans rien dire.
class DigitsFormatter extends TextInputFormatter {
  static const _other = ['à0٠', '&1١', 'é2٢', '"3٣', "'4٤", '(5٥', '-6٦', 'è7٧', '_8٨', 'ç9٩'];

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.split('').map((ch) {
      if ('0123456789'.contains(ch)) return ch;
      final i = _other.indexWhere((group) => group.contains(ch));
      return i < 0 ? '' : '$i';
    }).join();
    return TextEditingValue(
        text: digits, selection: TextSelection.collapsed(offset: digits.length));
  }
}

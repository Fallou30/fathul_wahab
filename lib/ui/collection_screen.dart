import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data.dart';
import '../dates.dart';
import 'announcements_screen.dart';
import 'commissions_screen.dart';
import 'common.dart';
import 'members_screen.dart';
import 'money_screen.dart';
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
                    label: Text(methodLabel(context, m)),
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
  // Vendredi et samedi : le jeudi passé. Les autres jours : le prochain (ou aujourd'hui).
  DateTime day = () {
    final now = DateTime.now();
    final since = (now.weekday - DateTime.thursday + 7) % 7;
    return DateTime(now.year, now.month, now.day + (since <= 2 ? -since : 7 - since));
  }();
  String query = '';

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final lang = Localizations.localeOf(context).languageCode;
    final me = ref.watch(profileProvider).valueOrNull;
    final collector =
        (me?.isSuperAdmin ?? false) || (me?.has('treasurer') ?? false) || (me?.has('collector') ?? false);
    final unit = ref.watch(moneySettingsProvider).valueOrNull?['weekly_amount'] as int? ?? 100;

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
                setState(() => day = DateTime(day.year, day.month, day.day - 7))),
        Text(formatDay(day, lang), style: Theme.of(context).textTheme.titleMedium),
        IconButton(
            icon: const Icon(Icons.chevron_right),
            onPressed: () =>
                setState(() => day = DateTime(day.year, day.month, day.day + 7))),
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
                  subtitle: Text([
                    if (until != null) t.paidUntil(formatDay(DateTime.parse(until), lang)),
                    if ((r['cash'] as num) > 0) '${t.cash} ${francs(r['cash'])}',
                    if ((r['mobile'] as num) > 0) 'Wave ${francs(r['mobile'])}',
                    if ((r['pending'] as num) > 0) '${t.toCheck} ${francs(r['pending'])}',
                  ].join(' · ')),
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
                        methodLabel(context, p['method'] as String),
                        formatDay(DateTime.parse(p['paid_on'] as String), lang),
                        if ((p['reference'] as String).isNotEmpty) p['reference'] as String,
                      ].join(' · ')),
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
            names[h['collector_id']] ?? '…',
            h['confirmed_by'] == null ? t.toCheck : t.confirmed,
          ].join(' · ')),
          trailing: treasurer && h['confirmed_by'] == null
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
            final choice = await askAmount(context, t.handover);
            if (choice == null || !context.mounted) return;
            await run(() => db
                .from('handovers')
                .insert({'day': isoDay(DateTime.now()), 'amount': choice.$1}));
          },
        ),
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
                  context, campaigns.where((c) => c['closed'] != true).toList());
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
            title: Text('${names[p['member_id']] ?? '…'} · ${francs(p['amount'])}'),
            subtitle: Text([
              (p['campaigns'] as Map?)?['title'] as String? ?? t.weeklyFee,
              methodLabel(context, p['method'] as String),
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

/// Rattacher une dépense : « » pour la caisse générale, null si on abandonne.
Future<String?> _pickCampaign(BuildContext context, List<Row_> campaigns) {
  if (campaigns.isEmpty) return Future.value('');
  return showDialog<String>(
    context: context,
    builder: (dialog) => SimpleDialog(
      title: Text(context.t.campaigns),
      children: [
        SimpleDialogOption(
            onPressed: () => Navigator.pop(dialog, ''), child: Text(context.t.cashDesk)),
        for (final c in campaigns)
          SimpleDialogOption(
              onPressed: () => Navigator.pop(dialog, c['id'] as String),
              child: Text(c['title'] as String)),
      ],
    ),
  );
}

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
  String audience = '';
  DateTime? due;
  bool busy = false;

  @override
  void dispose() {
    for (final c in [title, details, amount, goal, beneficiary]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> save() async {
    if (title.text.trim().length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.t.required)));
      return;
    }
    setState(() => busy = true);
    final parts = audience.split(':');
    final ok = await guard(
        context,
        () => db.from('campaigns').insert({
              'title': title.text.trim(),
              'details': details.text.trim(),
              'kind': kind,
              'amount': int.tryParse(amount.text),
              'goal': int.tryParse(goal.text),
              'beneficiary': beneficiary.text.trim(),
              'due': due == null ? null : isoDay(due!),
              if (audience.isNotEmpty) parts.first: parts.last,
            }));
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
        cells: ref.watch(cellsProvider).valueOrNull ?? const <Cell>[]);

    Widget number(TextEditingController c, String label) => TextField(
        controller: c,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: InputDecoration(labelText: label));

    return Scaffold(
      appBar: AppBar(title: Text(t.newCampaign)),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        TextField(controller: title, decoration: InputDecoration(labelText: t.title)),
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
            ButtonSegment(value: 'project', label: Text(t.project)),
          ],
          selected: {kind},
          onSelectionChanged: (s) => setState(() => kind = s.first),
        ),
        number(amount, t.perMember),
        number(goal, t.goal),
        TextField(
            controller: beneficiary,
            decoration: InputDecoration(labelText: t.beneficiary)),
        const SizedBox(height: 12),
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
  static const keys = [
    'weekly_amount', 'collector_name', 'collector_wave',
    'treasurer_name', 'treasurer_wave', 'treasurer_om',
  ];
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
            }).eq('id', true));
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final labels = {
      'weekly_amount': t.weeklyAmount,
      'collector_name': t.collectorName,
      'collector_wave': t.collectorWave,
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
          }
          return ListView(padding: const EdgeInsets.all(16), children: [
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

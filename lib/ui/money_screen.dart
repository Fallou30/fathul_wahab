import 'dart:math';

import 'package:android_intent_plus/android_intent.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data.dart';
import '../dates.dart';
import 'collection_screen.dart';
import 'common.dart';
import 'lock.dart';
import 'method_icon.dart';
import 'voice.dart';
import 'sass_collectors.dart';

typedef Row_ = Map<String, dynamic>;

Row_ _map(dynamic r) => Map<String, dynamic>.from(r as Map);

/// Numéros et montant du jeudi. Saisis par le super admin, jamais écrits dans le code.
final moneySettingsProvider = FutureProvider.autoDispose<Row_>(
    (ref) async => _map(await db.from('money_settings').select().single()));

/// Le jour du dahira (1 = lundi … 7 = dimanche), jeudi tant que la base n'a pas répondu.
/// Tient compte des reports et des annulations.
final dahiraTodayProvider = FutureProvider.autoDispose<bool>((ref) async {
  ref.watch(accountProvider);
  return await db.rpc('dahira_today') as bool;
});

final dahiraDayProvider = Provider.autoDispose<int>(
    (ref) => ref.watch(moneySettingsProvider).valueOrNull?['dahira_weekday'] as int? ?? 4);

final collectorsProvider = FutureProvider.autoDispose<List<Row_>>((ref) async {
  final rows = await db.rpc('collector_list') as List;
  return rows.map(_map).toList();
});

final myWeeklyProvider = FutureProvider.autoDispose<Row_?>((ref) async {
  final rows = await db.rpc('my_weekly') as List;
  return rows.isEmpty ? null : _map(rows.first);
});

final campaignsProvider = FutureProvider.autoDispose<List<Row_>>((ref) async {
  final rows = await db.rpc('campaign_summary') as List;
  return rows.map(_map).toList();
});

final myPaymentsProvider = FutureProvider.autoDispose<List<Row_>>((ref) async {
  final id = db.auth.currentUser!.id;
  return db
      .from('payments')
      .select('*, campaigns(title)')
      .eq('member_id', id)
      .order('created_at', ascending: false)
      .limit(50);
});

/// Identifiant d'un envoi, pour qu'un paiement renvoyé après une coupure ne compte qu'une fois.
String newRequestId() {
  final r = Random.secure();
  final h = List.generate(32, (_) => r.nextInt(16).toRadixString(16)).join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-4${h.substring(13, 16)}-'
      'a${h.substring(17, 20)}-${h.substring(20)}';
}

String francs(Object? amount) => '${amount ?? 0} F';

String methodLabel(BuildContext context, String method) => switch (method) {
      'cash' => context.t.cash,
      'om' => 'Orange Money',
      _ => 'Wave',
    };

String paymentStatus(BuildContext context, String status) => switch (status) {
      'confirmed' => context.t.confirmed,
      'rejected' => context.t.refused,
      'cancelled' => context.t.cancelled,
      _ => context.t.toCheck,
    };

/// Ouvre l'application Wave sur Android. Ailleurs, le membre l'ouvre lui-même.
Future<bool> openWave() async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return false;
  try {
    final intent = AndroidIntent(
      action: 'android.intent.action.MAIN',
      category: 'android.intent.category.LAUNCHER',
      package: 'com.wave.personal',
    );
    if (await intent.canResolveActivity() != true) return false;
    await intent.launch();
    return true;
  } catch (e) {
    debugPrint('$e');
    return false;
  }
}

void refreshMoney(WidgetRef ref) {
  ref.invalidate(myWeeklyProvider);
  ref.invalidate(campaignsProvider);
  ref.invalidate(myPaymentsProvider);
  ref.invalidate(mySassMembersProvider);
}

bool handlesMoney(Profile? me) =>
    me != null &&
    (me.isSuperAdmin || me.has('treasurer') || me.has('collector') || me.has('auditor'));

/// Sur l'accueil : suis-je à jour ?
class MoneyCard extends ConsumerWidget {
  const MoneyCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final weekly = ref.watch(myWeeklyProvider).valueOrNull;
    final due = (ref.watch(campaignsProvider).valueOrNull ?? const <Row_>[]).any((c) =>
        c['closed'] != true &&
        c['amount'] != null &&
        (c['my_paid'] as num) + (c['my_pending'] as num) < (c['amount'] as num));
    final payToday = weekly?['pay_today'] == true;
    final collects = (ref.watch(mySassMembersProvider).valueOrNull ?? const <Row_>[]).isNotEmpty;
    if (!payToday && !due && !collects && !handlesMoney(ref.watch(profileProvider).valueOrNull)) {
      return const SizedBox.shrink();
    }
    Future<void> open(Widget page) async {
      await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
      refreshMoney(ref);
    }

    return Card(
      child: Column(children: [
        ListTile(
          leading: const Icon(Icons.payments),
          title: Text(t.money),
          subtitle: Text(weeklyStatus(context, weekly) == context.t.notPaid
              ? context.t.seeDues
              : weeklyStatus(context, weekly)),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => open(const Locked(MoneyScreen())),
        ),
        if (payToday)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: FilledButton.icon(
              icon: const Icon(Icons.send),
              label: Text('${t.pay} · ${t.weeklyFee}'),
              onPressed: () => open(const PayScreen(null)),
            ),
          ),
      ]),
    );
  }
}

String weeklyStatus(BuildContext context, Row_? weekly) {
  if (weekly == null) return '';
  // Jour du dahira, rien de confirmé et pourtant plus à payer : l'envoi attend sa vérification.
  if (weekly['next_covered'] != true &&
      weekly['pay_today'] != true &&
      weekly['next_day'] == isoDay(DateTime.now())) {
    return context.t.sentWaiting;
  }
  final until = weekly['covered_until'] as String?;
  if (weekly['next_covered'] != true || until == null) return context.t.notPaid;
  return context.t.paidUntil(
      formatDay(DateTime.parse(until), Localizations.localeOf(context).languageCode));
}

class MoneyScreen extends ConsumerWidget {
  const MoneyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final lang = Localizations.localeOf(context).languageCode;
    final me = ref.watch(profileProvider).valueOrNull;
    final weekly = ref.watch(myWeeklyProvider).valueOrNull;
    final campaigns = ref.watch(campaignsProvider).valueOrNull ?? const <Row_>[];
    final payments = ref.watch(myPaymentsProvider).valueOrNull ?? const <Row_>[];
    final title = Theme.of(context).textTheme.titleMedium;

    Future<void> pay(Row_? campaign) async {
      await Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => PayScreen(campaign)));
      refreshMoney(ref);
    }

    return Scaffold(
      appBar: AppBar(title: Text(t.money)),
      body: Loaded<Row_>(
        ref.watch(moneySettingsProvider),
        onRetry: () => ref.invalidate(moneySettingsProvider),
        (settings) => RefreshIndicator(
          onRefresh: () async {
            refreshMoney(ref);
            ref.invalidate(moneySettingsProvider);
          },
          child: ListView(padding: const EdgeInsets.all(16), children: [
            if (handlesMoney(me))
              FilledButton.tonalIcon(
                icon: const Icon(Icons.account_balance_wallet),
                label: Text(t.cashDesk),
                onPressed: () async {
                  await Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => const Locked(CollectionScreen())));
                  refreshMoney(ref);
                  ref.invalidate(moneySettingsProvider);
                },
              ),
            const MySassButton(),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text('${t.weeklyFee} · ${francs(settings['weekly_amount'])}', style: title),
                  Text(weeklyStatus(context, weekly)),
                  if (weekly?['pay_today'] == true)
                    FilledButton.icon(
                        icon: const Icon(Icons.send),
                        label: Text(t.pay),
                        onPressed: () => pay(null)),
                ]),
              ),
            ),
            const SizedBox(height: 16),
            Text(t.campaigns, style: title),
            if (campaigns.isEmpty) ListTile(title: Text(t.none)),
            for (final c in campaigns)
              Builder(builder: (_) {
                final paid = (c['my_paid'] as num).toInt();
                final amount = c['amount'] as int?;
                final closed = c['closed'] == true;
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Text(c['title'] as String, style: title),
                      VoiceButtons('campaign:${c['id']}',
                          text: '${c['title']}. ${c['details']}',
                          canRecord: me != null && (me.has('treasurer') || isAdmin(me))),
                      if ((c['details'] as String).isNotEmpty) Text(c['details'] as String),
                      if (c['due'] != null)
                        Text(formatDay(DateTime.parse(c['due'] as String), lang)),
                      if ((c['beneficiary'] as String).isNotEmpty)
                        Text(c['beneficiary'] as String),
                      ...progress(context, c),
                      Text('${t.collected} : ${francs(c['collected'])}'
                          '${c['goal'] == null ? '' : ' / ${francs(c['goal'])}'}'),
                      Text('${t.spent} : ${francs(c['spent'])}'),
                      Text('${t.myPaid} : ${francs(paid)}'),
                      if ((c['my_pending'] as num) > 0)
                        Text('${t.toCheck} : ${francs(c['my_pending'])}'),
                      if (amount != null && paid < amount)
                        Text('${t.remaining} : ${francs(amount - paid)}'),
                      if (closed)
                        Text(t.closedCampaign)
                      else
                        FilledButton.icon(
                            icon: const Icon(Icons.send),
                            label: Text(t.pay),
                            onPressed: () => pay(c)),
                    ]),
                  ),
                );
              }),
            const SizedBox(height: 16),
            Text(t.myPayments, style: title),
            if (payments.isEmpty) ListTile(title: Text(t.none)),
            for (final p in payments)
              Builder(builder: (_) {
                final label = (p['campaigns'] as Map?)?['title'] as String? ?? t.weeklyFee;
                final text = '${francs(p['amount'])} · $label · '
                    '${formatDay(DateTime.parse(p['paid_on'] as String), lang)}';
                return ListTile(
                  leading: MethodIcon(p['method'] as String),
                  title: Text(text),
                  subtitle: Text([
                    paymentStatus(context, p['status'] as String),
                    if ((p['note'] as String).isNotEmpty) p['note'] as String,
                  ].join(' · ')),
                  // Le partage du paiement confirmé sert de reçu.
                  trailing: p['status'] == 'confirmed'
                      ? IconButton(
                          tooltip: t.sharePayment,
                          icon: const Icon(Icons.share),
                          onPressed: () => launchUrl(
                              Uri.https('wa.me', '/', {
                                'text':
                                    'Fathoul Wahab\n${me?.fullName}\n$text\n${paymentStatus(context, 'confirmed')}'
                              }),
                              mode: LaunchMode.externalApplication),
                        )
                      : p['status'] == 'pending'
                          ? IconButton(
                              tooltip: t.cancelPayment,
                              icon: const Icon(Icons.close),
                              onPressed: () async {
                                await guard(
                                    context,
                                    () => db.rpc('cancel_payment',
                                        params: {'p_payment': p['id'], 'p_note': ''}));
                                refreshMoney(ref);
                              },
                            )
                          : null,
                );
              }),
          ]),
        ),
      ),
    );
  }
}

/// Envoyer par Wave (ou Orange Money), puis le signaler pour vérification.
class PayScreen extends ConsumerStatefulWidget {
  const PayScreen(this.campaign, {super.key});

  /// Vide : les 100 francs du jeudi, envoyés au collecteur.
  final Row_? campaign;

  @override
  ConsumerState<PayScreen> createState() => _PayScreenState();
}

class _PayScreenState extends ConsumerState<PayScreen> {
  final amount = TextEditingController();
  final reference = TextEditingController();
  final requestId = newRequestId();
  String method = 'wave';
  String? collector;
  bool prefilled = false, busy = false;

  @override
  void dispose() {
    amount.dispose();
    reference.dispose();
    super.dispose();
  }

  void say(String message) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));

  Future<void> open(String number) async {
    await Clipboard.setData(ClipboardData(text: number));
    if (!mounted) return;
    say(context.t.numberCopied);
    if (method == 'om') {
      await launchUrl(Uri(scheme: 'tel', path: '#144#'));
    } else {
      await openWave();
    }
  }

  Future<void> declare() async {
    final value = int.tryParse(amount.text.trim()) ?? 0;
    if (value < 1) {
      say(context.t.required);
      return;
    }
    setState(() => busy = true);
    final done = context.t.declared;
    final messenger = ScaffoldMessenger.of(context);
    final ok = await guard(
        context,
        () => db.rpc('declare_payment', params: {
              'p_request': requestId,
              'p_campaign': widget.campaign?['id'],
              'p_amount': value,
              'p_method': method,
              'p_reference': reference.text.trim(),
              'p_collector': collector,
            }));
    if (!mounted) return;
    setState(() => busy = false);
    if (!ok) return;
    messenger.showSnackBar(SnackBar(content: Text(done)));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final campaign = widget.campaign;
    return Scaffold(
      appBar: AppBar(
          title: Text(campaign == null ? t.weeklyFee : campaign['title'] as String)),
      body: Loaded<Row_>(
        ref.watch(moneySettingsProvider),
        onRetry: () => ref.invalidate(moneySettingsProvider),
        (settings) {
          final unit = settings['weekly_amount'] as int;
          final collectors = campaign == null
              ? ref.watch(collectorsProvider).valueOrNull ?? const <Row_>[]
              : ref.watch(mySassCollectorsProvider(campaign['id'] as String)).valueOrNull ??
                  const <Row_>[];
          // Un sass avec collecteur de catégorie s'envoie à lui, sinon au trésorier.
          final viaCollector = campaign == null || collectors.isNotEmpty;
          final chosen = collectors.where((c) => c['member_id'] == collector).firstOrNull ??
              // Sinon, le collecteur du même sexe que le membre.
              collectors
                  .where((c) => c['gender'] == ref.watch(profileProvider).valueOrNull?.gender)
                  .firstOrNull ??
              collectors.firstOrNull;
          collector = chosen?['member_id'] as String?;
          final om = viaCollector ? '' : settings['treasurer_om'] as String;
          final name = (viaCollector
                  ? (chosen?['full_name'] as String?)
                  : (settings['treasurer_name'] as String?)) ??
              '';
          final collectorNumber =
              chosen == null ? null : chosen['phone'] as String?;
          final number = method == 'om'
              ? om
              : (viaCollector
                      ? collectorNumber
                      : settings['treasurer_wave'] as String?) ??
                  '';
          if (!prefilled) {
            prefilled = true;
            if (campaign == null) {
              amount.text = '$unit';
            } else if (campaign['amount'] != null) {
              final rest =
                  (campaign['amount'] as int) - (campaign['my_paid'] as num).toInt();
              if (rest > 0) amount.text = '$rest';
            }
          }
          final value = int.tryParse(amount.text) ?? 0;
          return ListView(padding: const EdgeInsets.all(16), children: [
            if (om.isNotEmpty)
              SegmentedButton<String>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: 'wave', label: MethodIcon('wave')),
                  ButtonSegment(value: 'om', label: Text('Orange Money')),
                ],
                selected: {method},
                onSelectionChanged: (s) => setState(() => method = s.first),
              ),
            const SizedBox(height: 12),
            if (campaign == null)
              Wrap(spacing: 8, children: [
                for (final n in const [1, 5, 10])
                  ChoiceChip(
                    label: Text(francs(unit * n)),
                    selected: value == unit * n,
                    onSelected: (_) => setState(() => amount.text = '${unit * n}'),
                  ),
              ]),
            TextField(
              controller: amount,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(labelText: t.amount),
              onChanged: (_) => setState(() {}),
            ),
            if (campaign == null && value >= unit) Text(t.coversWeeks('${value ~/ unit}')),
            const SizedBox(height: 16),
            if (collectors.length > 1)
              DropdownButtonFormField<String>(
                initialValue: collector,
                isExpanded: true,
                decoration: InputDecoration(labelText: t.recipient),
                items: [
                  for (final c in collectors)
                    DropdownMenuItem(
                        value: c['member_id'] as String, child: Text(c['full_name'] as String)),
                ],
                onChanged: (v) => setState(() => collector = v),
              ),
            if (number.isEmpty)
              Text(t.noNumber)
            else ...[
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('${t.recipient} : $name'),
                subtitle: SelectableText(number, textDirection: TextDirection.ltr),
              ),
              FilledButton.icon(
                icon: MethodIcon(method),
                label: Text(method == 'om' ? t.openOrange : t.openWave),
                onPressed: () => open(number),
              ),
              const SizedBox(height: 24),
              TextField(
                  controller: reference,
                  decoration: InputDecoration(labelText: t.reference)),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                icon: const Icon(Icons.check),
                label: Text(t.iSent),
                onPressed: busy ? null : declare,
              ),
            ],
          ]);
        },
      ),
    );
  }
}

/// Avancement par rapport à l'objectif, ou à ce qu'on attend des personnes concernées (sass).
List<Widget> progress(BuildContext context, Row_ c) {
  final target = (c['goal'] as num?) ??
      (c['amount'] == null ? null : (c['amount'] as num) * (c['expected'] as num));
  if (target == null || target <= 0) return const [];
  final ratio = (c['collected'] as num) / target;
  return [
    LinearProgressIndicator(value: ratio.clamp(0, 1).toDouble()),
    Text(context.t.percentReached('${(ratio * 100).floor()}')),
  ];
}

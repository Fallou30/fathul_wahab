import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data.dart';
import '../dates.dart';
import 'commissions_screen.dart';
import 'common.dart';
import 'planning_pdf.dart';
import 'profile.dart';

typedef Rows = List<Map<String, dynamic>>;

/// Retire du stockage les fichiers des contenus effacés. La liste est vide pour les non-admins.
Future<void> _emptyTrash() async {
  final rows = await db.from('file_trash').select().limit(100);
  for (final row in rows) {
    final bucket = row['bucket'] as String, path = row['path'] as String;
    final removed = await db.storage.from(bucket).remove([path]);
    // Gardé dans la liste si le stockage n'a rien effacé : on réessaiera.
    if (removed.isNotEmpty) {
      await db.from('file_trash').delete().eq('bucket', bucket).eq('path', path);
    }
  }
}

final planningProvider = FutureProvider.autoDispose.family<Rows, int>((ref, year) async {
  // Complète les prochaines semaines ; un échec n'empêche pas d'afficher le planning.
  try {
    await db.rpc('ensure_planning');
    await db.rpc('tidy');
    await _emptyTrash();
  } catch (e) {
    debugPrint('$e');
  }
  final rows = await db.rpc('planning', params: {'y': year}) as List;
  return rows.map((r) => Map<String, dynamic>.from(r as Map)).toList();
});

/// Mon prochain tour, affiché sur l'accueil et en tête du planning.
class NextHostingCard extends ConsumerWidget {
  const NextHostingCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final lang = Localizations.localeOf(context).languageCode;
    final me = ref.watch(profileProvider).valueOrNull;
    final today = isoDay(DateTime.now());
    final year = DateTime.now().year;
    final rows = [
      ...?ref.watch(planningProvider(year)).valueOrNull,
      ...?ref.watch(planningProvider(year + 1)).valueOrNull,
    ];
    final next = rows
        .where((r) =>
            r['host_id'] == me?.id &&
            r['published'] == true &&
            (r['day'] as String).compareTo(today) >= 0)
        .firstOrNull;
    if (next == null) return const SizedBox.shrink();
    final day = next['day'] as String;

    Future<void> answer(bool swap) async {
      await guard(context, () => db.rpc('respond_hosting', params: {'d': day, 'swap': swap}));
      ref.invalidate(planningProvider);
    }

    Future<void> cancelSwap() async {
      await guard(context, () => db.rpc('cancel_swap', params: {'d': day}));
      ref.invalidate(planningProvider);
    }

    return Card(
      color: Theme.of(context).colorScheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t.myTurn),
          Text('${formatDay(DateTime.parse(day), lang)} · ${t.atYourHome}',
              style: Theme.of(context).textTheme.titleMedium),
          if (next['swap_requested'] == true) Text(t.swapAsked),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            FilledButton(
              onPressed: next['confirmed'] == true ? null : () => answer(false),
              child: Text(next['confirmed'] == true ? t.confirmed : t.iConfirm),
            ),
            OutlinedButton(
              onPressed: next['swap_requested'] == true ? cancelSwap : () => answer(true),
              child: Text(next['swap_requested'] == true ? t.cancelSwap : t.askSwap),
            ),
          ]),
        ]),
      ),
    );
  }
}

class PlanningTab extends ConsumerStatefulWidget {
  const PlanningTab({super.key});

  @override
  ConsumerState<PlanningTab> createState() => _PlanningTabState();
}

class _PlanningTabState extends ConsumerState<PlanningTab> {
  /// Année et numéro de la proposition affichée.
  (int, int)? proposal;
  // Fin décembre, on ouvre directement l'année suivante.
  int year = DateTime.now().add(const Duration(days: 7)).year;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final lang = Localizations.localeOf(context).languageCode;
    final me = ref.watch(profileProvider).valueOrNull;
    final organiser = (me?.can('manage_planning') ?? false) ||
        (ref.watch(commissionsProvider).valueOrNull ?? const <Commission>[]).any(
            (c) => c.key == 'organisation' && const ['head', 'deputy'].contains(c.roles[me?.id]));
    final people = ref.watch(directoryProvider).valueOrNull ?? const <Profile>[];

    Future<void> run(String function, Map<String, dynamic> params) async {
      await guard(context, () => db.rpc(function, params: params));
      ref.invalidate(planningProvider);
    }

    void say(String text) =>
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

    Future<void> generate(int wanted) async {
      var added = 0;
      final ok = await guard(context, () async {
        added = await db.rpc('generate_planning', params: {'y': year, 'variant': wanted}) as int;
      });
      ref.invalidate(planningProvider);
      if (!ok || !context.mounted) return;
      setState(() => proposal = (year, wanted));
      say(added == 0 ? t.noHostAvailable : t.planningProposed);
    }

    Future<void> publish() async {
      var empty = false;
      final ok = await guard(context, () async {
        empty = (await ref.read(planningProvider(year).future)).isEmpty;
        if (!empty) await db.rpc('publish_planning', params: {'y': year});
      });
      ref.invalidate(planningProvider);
      if (ok && context.mounted) say(empty ? t.nothingToPublish : t.planningPublished);
    }

    Future<void> manage(Map<String, dynamic> row, String action) async {
      if (action == 'skip') {
        if (!await confirmAction(context, t.cancelDahira) || !context.mounted) return;
        return run('cancel_dahira', {'d': row['day']});
      }
      if (action == 'postpone') {
        final now = DateTime.now();
        final day = DateTime.parse(row['day'] as String);
        final chosen = await showDatePicker(
            context: context,
            initialDate: day.isAfter(now) ? day.add(const Duration(days: 1)) : now,
            firstDate: now,
            lastDate: now.add(const Duration(days: 365)));
        if (chosen == null) return;
        return run('postpone_dahira', {'d': row['day'], 'new_day': isoDay(chosen)});
      }
      if (action == 'next') return run('swap_with_next', {'d': row['day']});
      if (action == 'refuse') return run('cancel_swap', {'d': row['day']});
      final choice = await showDialog<(String, String)>(
        context: context,
        builder: (_) => PickMember(people, canChooseRole: false),
      );
      if (choice != null) await run('set_host', {'d': row['day'], 'member': choice.$1});
    }

    return Column(children: [
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        IconButton(icon: const Icon(Icons.chevron_left), onPressed: () => setState(() => year--)),
        Text('$year', style: Theme.of(context).textTheme.titleLarge),
        IconButton(icon: const Icon(Icons.chevron_right), onPressed: () => setState(() => year++)),
      ]),
      if (organiser)
        Wrap(spacing: 8, children: [
          OutlinedButton(onPressed: () => generate(0), child: Text(t.generate)),
          FilledButton(onPressed: publish, child: Text(t.publishPlanning)),
        ]),
      // Feuilleter les propositions ; « Publier » publie celle qui est affichée.
      if (organiser && proposal?.$1 == year)
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          TextButton(
              onPressed: proposal!.$2 > 0 ? () => generate(proposal!.$2 - 1) : null,
              child: Text(t.previous)),
          Text('${t.proposal} ${proposal!.$2 + 1}'),
          TextButton(
              onPressed: () => generate(proposal!.$2 + 1), child: Text(t.nextProposal)),
        ]),
      Wrap(spacing: 8, children: [
        TextButton.icon(
          icon: const Icon(Icons.picture_as_pdf),
          label: Text(t.exportPdf),
          onPressed: () => guard(context, () async {
            final rows = await ref.read(planningProvider(year).future);
            await exportPlanning('$year', [
              for (final r in rows)
                [
                  formatDay(DateTime.parse(r['day'] as String), 'fr'),
                  r['skipped'] == true ? 'Annulé' : '${r['host_name'] ?? ''}',
                  '${r['address'] ?? ''}',
                ]
            ]);
          }),
        ),
        // Une année terminée peut être effacée, une fois exportée.
        if (organiser && year < DateTime.now().year)
          TextButton.icon(
            icon: const Icon(Icons.delete_outline),
            label: Text(t.delete),
            onPressed: () async {
              if (!await confirmAction(context, '${t.delete} $year') || !context.mounted) return;
              await run('delete_planning', {'y': year});
            },
          ),
      ]),
      Expanded(
        child: Loaded<Rows>(
          ref.watch(planningProvider(year)),
          onRetry: () => ref.invalidate(planningProvider),
          (rows) {
            if (rows.isEmpty) return Center(child: Text(t.noPlanning));
            return ListView(padding: const EdgeInsets.all(16), children: [
              const NextHostingCard(),
              if (rows.any((r) => r['published'] != true)) Text(t.draft),
              for (final r in rows)
                ListTile(
                  selected: r['host_id'] != null && r['host_id'] == me?.id,
                  title: Text(formatDay(DateTime.parse(r['day'] as String), lang)),
                  subtitle: Text(r['skipped'] == true
                      ? t.skipped
                      : [
                          r['host_name'] ?? '…',
                          r['address'] ?? '',
                          if (r['swap_requested'] == true) t.swapAsked,
                          if (r['confirmed'] == true) t.confirmed,
                        ].where((s) => s != '').join(' · ')),
                  trailing: !organiser || r['skipped'] == true
                      ? null
                      : PopupMenuButton<String>(
                          onSelected: (a) => manage(r, a),
                          itemBuilder: (_) => [
                            PopupMenuItem(value: 'host', child: Text(t.changeHost)),
                            PopupMenuItem(value: 'postpone', child: Text(t.postpone)),
                            PopupMenuItem(value: 'skip', child: Text(t.cancelDahira)),
                            PopupMenuItem(value: 'next', child: Text(t.swapNext)),
                            if (r['swap_requested'] == true)
                              PopupMenuItem(value: 'refuse', child: Text(t.refuseSwap)),
                          ],
                        ),
                ),
            ]);
          },
        ),
      ),
    ]);
  }
}

/// Dans les réglages : dire si l'on peut accueillir, et à quelle adresse.
class HostPreferenceCard extends StatefulWidget {
  const HostPreferenceCard({super.key});

  @override
  State<HostPreferenceCard> createState() => _HostPreferenceCardState();
}

class _HostPreferenceCardState extends State<HostPreferenceCard> {
  final address = TextEditingController();
  bool available = false, ready = false, locked = false;
  final blocked = <int>{};

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final row = await db
          .from('host_preferences')
          .select()
          .eq('member_id', db.auth.currentUser!.id)
          .maybeSingle();
      // Sans adresse saisie, on propose le quartier du profil.
      var fallback = '';
      if (((row?['address'] ?? '') as String).isEmpty) {
        final profile = await db
            .from('profiles')
            .select('neighbourhood')
            .eq('id', db.auth.currentUser!.id)
            .single();
        fallback = (profile['neighbourhood'] ?? '') as String;
      }
      if (!mounted) return;
      setState(() {
        available = (row?['available'] ?? true) as bool;
        locked = (row?['locked'] ?? false) as bool;
        address.text = (row?['address'] ?? '') as String;
        if (address.text.isEmpty) address.text = fallback;
        blocked.addAll(List<int>.from((row?['blocked_months'] ?? const []) as List));
        ready = true;
      });
    } catch (e) {
      debugPrint('$e');
    }
  }

  @override
  void dispose() {
    address.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    if (!ready) return const SizedBox.shrink();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SwitchListTile(
            value: available,
            title: Text(t.canHost),
            contentPadding: EdgeInsets.zero,
            onChanged: locked ? null : (v) => setState(() => available = v),
          ),
          if (locked) Text(t.lockedInfo),
          if (available) ...[
            TextField(controller: address, decoration: InputDecoration(labelText: t.address)),
            const SizedBox(height: 12),
            Text(t.blockedMonths),
            Wrap(spacing: 8, children: [
              for (var m = 1; m <= 12; m++)
                FilterChip(
                  label: Text(monthName(m, Localizations.localeOf(context).languageCode)),
                  selected: blocked.contains(m),
                  onSelected: locked
                      ? null
                      : (v) => setState(() => v ? blocked.add(m) : blocked.remove(m)),
                ),
            ]),
          ],
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              final saved = t.saved;
              final ok = await guard(
                  context,
                  () => db.from('host_preferences').upsert({
                        'member_id': db.auth.currentUser!.id,
                        'available': available,
                        'address': address.text.trim(),
                        'blocked_months': blocked.toList()..sort(),
                      }));
              if (ok) messenger.showSnackBar(SnackBar(content: Text(saved)));
            },
            child: Text(t.save),
          ),
        ]),
      ),
    );
  }
}

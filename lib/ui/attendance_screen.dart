import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data.dart';
import '../dates.dart';
import 'categories.dart';
import 'common.dart';
import 'money_screen.dart';

typedef Mark = Map<String, dynamic>;

final attendanceMembersProvider = FutureProvider.autoDispose<List<Mark>>((ref) async {
  final rows = await db.rpc('attendance_members') as List;
  return rows.map((r) => Map<String, dynamic>.from(r as Map)).toList();
});

/// Les présences du jour, mises à jour en direct : on voit ce que les autres notent.
final dayMarksProvider = StreamProvider.autoDispose.family<List<Mark>, String>((ref, day) {
  return db.from('attendance').stream(primaryKey: ['day', 'member_id']).eq('day', day);
});

/// Les semaines précédentes, pour repérer les absences répétées.
final pastMarksProvider =
    FutureProvider.autoDispose.family<List<Mark>, DateTime>((ref, day) async {
  return db
      .from('attendance')
      .select()
      .gte('day', isoDay(DateTime(day.year, day.month, day.day - 21)))
      .lt('day', isoDay(day))
      .order('day', ascending: false);
});

final takersProvider = FutureProvider.autoDispose<Set<String>>((ref) async {
  final rows = await db.from('attendance_takers').select();
  return {for (final r in rows) r['member_id'] as String};
});

bool managesAttendance(Profile? me) =>
    (me?.can('manage_members') ?? false) || (me?.has('dieuwrigne') ?? false);

/// Présences du dahira : responsables de cellule, dieuwrigne, et personnes désignées.
class AttendanceScreen extends ConsumerStatefulWidget {
  const AttendanceScreen({super.key});

  @override
  ConsumerState<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends ConsumerState<AttendanceScreen> {
  int weeksBack = 0;

  /// Mes derniers gestes, affichés sans attendre le serveur (et hors connexion).
  final mine = <String, String>{};

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final lang = Localizations.localeOf(context).languageCode;
    final me = ref.watch(profileProvider).valueOrNull;
    final manager = managesAttendance(me);
    if (manager) ref.watch(takersProvider); // Prêt avant d'ouvrir la liste.
    final now = DateTime.now();
    final since = ref.watch(dahiraTodayProvider).valueOrNull == true
        ? 0
        : ((now.weekday - ref.watch(dahiraDayProvider) + 7) % 7).toInt();
    // Le dernier jour de dahira, aujourd'hui compris.
    final day = DateTime(now.year, now.month, now.day - since - 7 * weeksBack);
    final current = isoDay(day);
    final marks = ref.watch(dayMarksProvider(current)).valueOrNull ?? const <Mark>[];
    final past = ref.watch(pastMarksProvider(day)).valueOrNull ?? const <Mark>[];
    final names = {
      for (final p in ref.watch(directoryProvider).valueOrNull ?? const <Profile>[])
        p.id: p.fullName,
    };

    // Dès qu'une valeur arrive du serveur, elle remplace mon geste (la sienne ou celle d'un autre).
    ref.listen(dayMarksProvider(current), (before, after) {
      for (final row in after.valueOrNull ?? const <Mark>[]) {
        final old = before?.valueOrNull
            ?.where((m) => m['member_id'] == row['member_id'])
            .firstOrNull;
        if (old == null ||
            old['present'] != row['present'] ||
            old['excused'] != row['excused']) {
          mine.remove('$current/${row['member_id']}');
        }
      }
    });

    String? stateOf(String member) {
      final local = mine['$current/$member'];
      if (local != null) return local;
      final row = marks.where((m) => m['member_id'] == member).firstOrNull;
      if (row == null) return null;
      return row['present'] == true
          ? 'present'
          : row['excused'] == true
              ? 'excused'
              : 'absent';
    }

    Future<void> mark(String member, String state) async {
      setState(() => mine['$current/$member'] = state);
      final ok = await guard(
          context,
          () => db.from('attendance').upsert({
                'day': current,
                'member_id': member,
                'present': state == 'present',
                'excused': state == 'excused',
              }));
      // En cas de refus, on revient à la valeur partagée.
      if (!ok && mounted) setState(() => mine.remove('$current/$member'));
    }

    Future<void> chooseTakers() async {
      final people = ref.read(directoryProvider).valueOrNull ?? const <Profile>[];
      final before = await ref.read(takersProvider.future);
      if (!context.mounted) return;
      final chosen = await showDialog<Set<String>>(
          context: context, builder: (_) => PickMembers(people, before));
      if (chosen == null || !context.mounted) return;
      await guard(context, () async {
        final added = chosen.difference(before);
        if (added.isNotEmpty) {
          await db
              .from('attendance_takers')
              .insert([for (final id in added) {'member_id': id}]);
        }
        for (final id in before.difference(chosen)) {
          await db.from('attendance_takers').delete().eq('member_id', id);
        }
      });
      ref.invalidate(takersProvider);
    }

    final labels = {'present': t.present, 'absent': t.absent, 'excused': t.excused};
    return Column(children: [
      if (manager)
        TextButton.icon(
            icon: const Icon(Icons.group_add), label: Text(t.takers), onPressed: chooseTakers),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        // Revenir en arrière sert aux corrections des responsables.
        if (manager)
          IconButton(
              icon: const Icon(Icons.chevron_left),
              onPressed: () => setState(() => weeksBack++)),
        Text('${weekdayName(day.weekday, lang)} ${formatDay(day, lang)}',
            style: Theme.of(context).textTheme.titleMedium),
        if (manager)
          IconButton(
              icon: const Icon(Icons.chevron_right),
              onPressed: weeksBack == 0 ? null : () => setState(() => weeksBack--)),
      ]),
      Text('${t.present} : ${marks.where((m) => m['present'] == true).length} · '
          '${t.excused} : ${marks.where((m) => m['excused'] == true).length}'),
      Expanded(
        child: Loaded<List<Mark>>(
          ref.watch(attendanceMembersProvider),
          onRetry: () => ref.invalidate(attendanceMembersProvider),
          (members) => ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: members.length,
            itemBuilder: (_, i) {
              final m = members[i];
              final id = m['id'] as String;
              final value = stateOf(id);
              final by = marks
                  .where((a) => a['member_id'] == id)
                  .map((a) => a['marked_by'] as String?)
                  .firstOrNull;
              // Absences non justifiées sur les trois fois précédentes et celle-ci.
              final absences = past
                      .where((a) =>
                          a['member_id'] == id &&
                          a['present'] == false &&
                          a['excused'] != true)
                      .length +
                  (value == 'absent' ? 1 : 0);
              final phone = (m['phone'] as String).replaceAll('+', '');
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(m['full_name'] as String,
                        style: Theme.of(context).textTheme.titleMedium),
                    if ((m['cell_name'] as String).isNotEmpty) Text(m['cell_name'] as String),
                    if (absences > 0) Text('${t.recentAbsences} : $absences'),
                    if (by != null && by != me?.id) Text(t.markedBy(names[by] ?? '…')),
                    Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
                      for (final state in labels.entries)
                        ChoiceChip(
                            label: Text(state.value),
                            selected: value == state.key,
                            onSelected: (_) => mark(id, state.key)),
                      // Prendre des nouvelles après plusieurs absences.
                      if (absences >= 2 && phone.isNotEmpty)
                        IconButton(
                          tooltip: 'WhatsApp',
                          icon: const Icon(Icons.chat),
                          onPressed: () => launchUrl(Uri.https('wa.me', '/$phone'),
                              mode: LaunchMode.externalApplication),
                        ),
                    ]),
                  ]),
                ),
              );
            },
          ),
        ),
      ),
    ]);
  }
}

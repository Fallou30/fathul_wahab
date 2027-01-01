import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data.dart';
import '../dates.dart';
import 'common.dart';

final attendanceMembersProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final rows = await db.rpc('attendance_members') as List;
  return rows.map((r) => Map<String, dynamic>.from(r as Map)).toList();
});

/// Le jeudi affiché et les trois précédents, les plus récents d'abord.
final attendanceProvider =
    FutureProvider.autoDispose.family<List<Map<String, dynamic>>, DateTime>((ref, day) async {
  return db
      .from('attendance')
      .select()
      .gte('day', isoDay(DateTime(day.year, day.month, day.day - 21)))
      .lte('day', isoDay(day))
      .order('day', ascending: false);
});

/// Présences du jeudi, par le responsable de cellule ou le dieuwrigne.
class AttendanceScreen extends ConsumerStatefulWidget {
  const AttendanceScreen({super.key});

  @override
  ConsumerState<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends ConsumerState<AttendanceScreen> {
  // Le dernier jeudi, aujourd'hui compris.
  DateTime day = () {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day - (now.weekday - DateTime.thursday + 7) % 7);
  }();

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final lang = Localizations.localeOf(context).languageCode;
    final marks = ref.watch(attendanceProvider(day)).valueOrNull ?? const [];
    final current = isoDay(day);
    final next = DateTime(day.year, day.month, day.day + 7);

    Future<void> mark(String member, bool present) async {
      await guard(
          context,
          () => db
              .from('attendance')
              .upsert({'day': current, 'member_id': member, 'present': present}));
      ref.invalidate(attendanceProvider);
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
            onPressed: next.isAfter(DateTime.now()) ? null : () => setState(() => day = next)),
      ]),
      Text(
          '${t.present} : ${marks.where((m) => m['day'] == current && m['present'] == true).length}'),
      Expanded(
        child: Loaded<List<Map<String, dynamic>>>(
          ref.watch(attendanceMembersProvider),
          onRetry: () => ref.invalidate(attendanceMembersProvider),
          (members) => ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: members.length,
            itemBuilder: (_, i) {
              final m = members[i];
              final own = marks.where((a) => a['member_id'] == m['id']).toList();
              final value = own
                  .where((a) => a['day'] == current)
                  .map((a) => a['present'] as bool)
                  .firstOrNull;
              // Absences sur les quatre derniers jeudis pointés.
              final absences = own.take(4).where((a) => a['present'] == false).length;
              final phone = (m['phone'] as String).replaceAll('+', '');
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(m['full_name'] as String,
                        style: Theme.of(context).textTheme.titleMedium),
                    if ((m['cell_name'] as String).isNotEmpty) Text(m['cell_name'] as String),
                    if (absences > 0) Text('${t.recentAbsences} : $absences'),
                    Row(children: [
                      ChoiceChip(
                          label: Text(t.present),
                          selected: value == true,
                          onSelected: (_) => mark(m['id'] as String, true)),
                      const SizedBox(width: 8),
                      ChoiceChip(
                          label: Text(t.absent),
                          selected: value == false,
                          onSelected: (_) => mark(m['id'] as String, false)),
                      const Spacer(),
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

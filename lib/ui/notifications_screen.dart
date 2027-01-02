import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data.dart';
import '../dates.dart';
import 'common.dart';
import 'my_dates.dart';
import 'voice.dart';

/// Mises à jour en direct.
final notificationsProvider = StreamProvider<List<Map<String, dynamic>>>((ref) {
  final id = ref.watch(userIdProvider).valueOrNull ?? db.auth.currentUser?.id;
  if (id == null) return Stream.value(const []);
  return db
      .from('notifications')
      .stream(primaryKey: ['id'])
      .eq('member_id', id)
      .order('created_at', ascending: false)
      .limit(50);
});

/// Le texte dans la langue choisie, ou en français s'il n'est pas traduit.
String localized(Map<String, dynamic> m, String field, String lang) {
  final value = (m['${field}_$lang'] ?? '') as String;
  return value.isNotEmpty ? value : (m['${field}_fr'] ?? '') as String;
}

String notificationText(BuildContext context, Map<String, dynamic> n) {
  final t = context.t;
  final lang = Localizations.localeOf(context).languageCode;
  final data = Map<String, dynamic>.from((n['data'] ?? const {}) as Map);
  final date = data['date'] == null
      ? ''
      : formatDay(DateTime.parse(data['date'] as String), lang);
  return switch (n['kind']) {
    'host_assigned' => t.nHostAssigned(date),
    'host_reminder' => t.nHostReminder(date),
    'thursday' => t.nThursday,
    'new_post' => '${t.nNewPost} : ${data['title_fr'] ?? ''}',
    'swap_request' => t.nSwapRequest((data['name'] ?? '') as String, date),
    'swap_refused' => t.nSwapRefused(date),
    'swap_done' => t.nSwapDone(date),
    'event_reminder' => t.nEventReminder(localized(data, 'title', lang)),
    'task' => '${t.nTask} : ${localized(data, 'title', lang)}',
    'task_due' => '${t.nTaskDue} : ${localized(data, 'title', lang)}',
    'task_done' => '${t.nTaskDone} : ${localized(data, 'title', lang)}',
    'task_validated' => '${t.nTaskValidated} : ${localized(data, 'title', lang)}',
    'payment_declared' => '${t.nPaymentDeclared} : ${localized(data, 'title', lang)}',
    'payment_confirmed' => '${t.nPaymentConfirmed} : ${localized(data, 'title', lang)}',
    'payment_rejected' => '${t.nPaymentRejected} : ${localized(data, 'title', lang)}',
    'sass_message' || 'dahira_change' => localized(data, 'title', lang),
    'campaign' => '${t.nCampaign} : ${localized(data, 'title', lang)}',
    'approval' => '${t.annToApprove} : ${localized(data, 'title', lang)}',
    'rejected' => '${t.annRejected} : ${localized(data, 'title', lang)}',
    _ => localized(data, 'title', lang),
  };
}

class NotificationsList extends ConsumerWidget {
  const NotificationsList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = Localizations.localeOf(context).languageCode;
    return Loaded<List<Map<String, dynamic>>>(
      ref.watch(notificationsProvider),
      onRetry: () => ref.invalidate(notificationsProvider),
      (list) => ListView(children: [
              OverflowBar(alignment: MainAxisAlignment.end, children: [
                TextButton.icon(
                  icon: const Icon(Icons.event),
                  label: Text(context.t.myDates),
                  onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => const MyDatesScreen())),
                ),
                if (list.isNotEmpty)
                  TextButton.icon(
                    icon: const Icon(Icons.delete_sweep),
                    label: Text(context.t.clearAll),
                    onPressed: () async {
                      final yes = await confirm(context, context.t.clearAll);
                      if (!yes || !context.mounted) return;
                      await guard(
                          context,
                          () => db
                              .from('notifications')
                              .delete()
                              .eq('member_id', db.auth.currentUser!.id));
                      ref.invalidate(notificationsProvider);
                    },
                  ),
              ]),
              if (list.isEmpty) Center(child: Text(context.t.noNotifications)),
              for (final n in list)
                ListTile(
                  leading: Icon(n['read_at'] == null ? Icons.circle : Icons.check, size: 14),
                  title: Text(notificationText(context, n)),
                  subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(formatMoment(
                        DateTime.parse(n['created_at'] as String).toLocal(), lang)),
                    VoiceButtons(((n['data'] as Map?)?['clip'] ?? n['kind']) as String,
                        text: (n['data'] as Map?)?['title_fr'] as String?),
                  ]),
                  onTap: () => guard(
                      context,
                      () => db.from('notifications').update(
                          {'read_at': DateTime.now().toIso8601String()}).eq('id', n['id'] as int)),
                ),
            ]),
    );
  }
}

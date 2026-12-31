import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data.dart';
import '../dates.dart';
import 'attachment.dart';
import 'cells.dart';
import 'common.dart';
import 'voice.dart';
import 'notifications_screen.dart';

final announcementsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  return db
      .from('announcements')
      .select('*, event_responses(member_id, coming)')
      .order('created_at', ascending: false)
      .limit(50);
});

class AnnouncementsTab extends ConsumerWidget {
  const AnnouncementsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final lang = Localizations.localeOf(context).languageCode;
    final me = ref.watch(profileProvider).valueOrNull;
    final commissions = ref.watch(commissionsProvider).valueOrNull ?? const <Commission>[];
    final everywhere =
        (me?.can('manage_announcements') ?? false) || (me?.has('dieuwrigne') ?? false);
    final led = commissions
        .where((c) => const ['head', 'deputy'].contains(c.roles[me?.id]))
        .toList();
    final cells = ref.watch(cellsProvider).valueOrNull ?? const <Cell>[];
    final ledCells = cells.where((c) => c.leaderId == me?.id).toList();
    final duties = dutyLabels(context);
    // Destinataires possibles : « colonne:valeur », vide pour tout le dahira.
    final targets = <(String, String)>[
      if (everywhere) ('', t.everyone),
      for (final c in everywhere ? commissions : led) ('commission_id:${c.id}', c.label(lang)),
      for (final c in everywhere ? cells : ledCells) ('cell_id:${c.id}', '${t.cell} : ${c.name}'),
      if (everywhere)
        for (final e in duties.entries) ('duty:${e.key}', e.value),
    ];
    String? audienceOf(Map<String, dynamic> a) {
      if (a['duty'] != null) return duties[a['duty']];
      for (final c in cells) {
        if (c.id == a['cell_id']) return '${t.cell} : ${c.name}';
      }
      for (final c in commissions) {
        if (c.id == a['commission_id']) return c.label(lang);
      }
      return null;
    }

    Future<void> run(Future<void> Function() action) async {
      await guard(context, action);
      ref.invalidate(announcementsProvider);
    }

    return Scaffold(
      floatingActionButton: targets.isEmpty
          ? null
          : FloatingActionButton.extended(
              icon: const Icon(Icons.add),
              label: Text(t.newAnnouncement),
              onPressed: () async {
                await Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => AnnouncementForm(targets)));
                ref.invalidate(announcementsProvider);
              },
            ),
      body: Loaded<List<Map<String, dynamic>>>(
        ref.watch(announcementsProvider),
        onRetry: () => ref.invalidate(announcementsProvider),
        (list) => RefreshIndicator(
          onRefresh: () async => ref.refresh(announcementsProvider.future),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
            children: [
              if (list.isEmpty) Text(t.noAnnouncements),
              for (final a in list)
                Builder(builder: (_) {
                  final responses = (a['event_responses'] ?? const []) as List;
                  final mine = responses
                      .where((r) => r['member_id'] == me?.id)
                      .map((r) => r['coming'] as bool)
                      .firstOrNull;
                  final when = a['event_at'] == null
                      ? null
                      : DateTime.parse(a['event_at'] as String).toLocal();
                  final canDelete = everywhere ||
                      led.any((c) => c.id == a['commission_id']) ||
                      ledCells.any((c) => c.id == a['cell_id']);
                  final audience = audienceOf(a);
                  Future<void> answer(bool coming) => run(() => db
                      .from('event_responses')
                      .upsert({'announcement_id': a['id'], 'member_id': me!.id, 'coming': coming}));
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Expanded(
                              child: Text(localized(a, 'title', lang),
                                  style: Theme.of(context).textTheme.titleMedium)),
                          IconButton(
                            tooltip: t.shareWhatsApp,
                            icon: const Icon(Icons.share),
                            onPressed: () => launchUrl(
                              Uri.https('wa.me', '/', {
                                'text': [
                                  '*${localized(a, 'title', lang)}*',
                                  localized(a, 'body', lang),
                                  if (when != null) '${formatMoment(when, lang)} · ${a['place']}',
                                ].where((s) => s.isNotEmpty).join('\n'),
                              }),
                              mode: LaunchMode.externalApplication,
                            ),
                          ),
                          if (canDelete)
                            IconButton(
                              tooltip: t.delete,
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => run(() => db
                                  .from('announcements')
                                  .delete()
                                  .eq('id', a['id'] as String)),
                            ),
                        ]),
                        if (audience != null)
                          Text(audience, style: Theme.of(context).textTheme.labelMedium),
                        Text(localized(a, 'body', lang)),
                        if (a['attachment_path'] != null)
                          Attachment(a['attachment_path'] as String, a['attachment_name'] as String),
                        VoiceButtons('ann:${a['id']}', canRecord: a['author_id'] == me?.id),
                        if (when != null) ...[
                          const SizedBox(height: 8),
                          Text('${formatMoment(when, lang)} · ${a['place']}'),
                          Text(t.comingCount(
                              '${responses.where((r) => r['coming'] == true).length}')),
                          Wrap(spacing: 8, children: [
                            ChoiceChip(
                                label: Text(t.coming),
                                selected: mine == true,
                                onSelected: (_) => answer(true)),
                            ChoiceChip(
                                label: Text(t.notComing),
                                selected: mine == false,
                                onSelected: (_) => answer(false)),
                          ]),
                        ],
                      ]),
                    ),
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }
}

class AnnouncementForm extends StatefulWidget {
  const AnnouncementForm(this.targets, {super.key});
  final List<(String, String)> targets;

  @override
  State<AnnouncementForm> createState() => _AnnouncementFormState();
}

class _AnnouncementFormState extends State<AnnouncementForm> {
  final fields = {
    for (final k in ['title_fr', 'body_fr', 'title_ar', 'body_ar', 'title_wo', 'body_wo', 'place'])
      k: TextEditingController(),
  };
  late String target = widget.targets.first.$1;
  DateTime? when;
  XFile? file;
  bool busy = false;

  @override
  void dispose() {
    for (final c in fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  Widget input(String key, String label, {int lines = 1, bool rtl = false}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
          controller: fields[key],
          minLines: lines,
          maxLines: lines == 1 ? 1 : 8,
          textDirection: rtl ? TextDirection.rtl : null,
          decoration: InputDecoration(labelText: label),
        ),
      );

  Future<void> pickDate() async {
    final now = DateTime.now();
    final day = await showDatePicker(
        context: context,
        initialDate: now,
        firstDate: now,
        lastDate: now.add(const Duration(days: 730)));
    if (day == null || !mounted) return;
    final time = await showTimePicker(
        context: context, initialTime: const TimeOfDay(hour: 17, minute: 0));
    if (time == null || !mounted) return;
    setState(() => when = DateTime(day.year, day.month, day.day, time.hour, time.minute));
  }

  Future<void> pickFile() async {
    final picked = await openFile(acceptedTypeGroups: const [
      XTypeGroup(
        label: 'Image / PDF',
        extensions: ['jpg', 'jpeg', 'png', 'webp', 'pdf'],
        mimeTypes: ['image/jpeg', 'image/png', 'image/webp', 'application/pdf'],
      ),
    ]);
    if (picked == null) return;
    final size = await picked.length();
    if (!mounted) return;
    if (size > 5 * 1024 * 1024 || mimeOf(picked.name) == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.t.badFile)));
      return;
    }
    setState(() => file = picked);
  }

  Future<void> publish() async {
    if (fields['title_fr']!.text.trim().length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.t.required)));
      return;
    }
    setState(() => busy = true);
    final ok = await guard(context, () async {
      String? path;
      if (file != null) {
        final extension = file!.name.split('.').last.toLowerCase();
        path = '${db.auth.currentUser!.id}/${DateTime.now().millisecondsSinceEpoch}.$extension';
        await db.storage.from('attachments').uploadBinary(path, await file!.readAsBytes(),
            fileOptions: FileOptions(contentType: mimeOf(file!.name)));
      }
      await db.from('announcements').insert({
        for (final e in fields.entries) e.key: e.value.text.trim(),
        if (target.isNotEmpty) target.split(':').first: target.split(':').last,
        'event_at': when?.toUtc().toIso8601String(),
        if (path != null) ...{'attachment_path': path, 'attachment_name': file!.name},
      });
    });
    if (!mounted) return;
    setState(() => busy = false);
    if (ok) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final lang = Localizations.localeOf(context).languageCode;
    return Scaffold(
      appBar: AppBar(title: Text(t.newAnnouncement)),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        DropdownButtonFormField<String>(
          initialValue: target,
          decoration: InputDecoration(labelText: t.audience),
          isExpanded: true,
          items: [
            for (final (value, label) in widget.targets)
              DropdownMenuItem(value: value, child: Text(label)),
          ],
          onChanged: (v) => setState(() => target = v!),
        ),
        const SizedBox(height: 12),
        input('title_fr', '${t.title} (Français)'),
        input('body_fr', '${t.message} (Français)', lines: 3),
        ExpansionTile(
          title: Text('${t.optionalIn} : العربية · Wolof'),
          maintainState: true,
          childrenPadding: const EdgeInsets.only(top: 8),
          children: [
            input('title_ar', '${t.title} (العربية)', rtl: true),
            input('body_ar', '${t.message} (العربية)', lines: 3, rtl: true),
            input('title_wo', '${t.title} (Wolof)'),
            input('body_wo', '${t.message} (Wolof)', lines: 3),
          ],
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: pickDate,
          icon: const Icon(Icons.event),
          label: Text(when == null ? t.eventDate : formatMoment(when!, lang)),
        ),
        const SizedBox(height: 12),
        input('place', t.place),
        OutlinedButton.icon(
          onPressed: busy ? null : pickFile,
          icon: const Icon(Icons.attach_file),
          label: Text(file?.name ?? t.attach),
        ),
        const SizedBox(height: 12),
        FilledButton(onPressed: busy ? null : publish, child: Text(t.publish)),
      ]),
    );
  }
}

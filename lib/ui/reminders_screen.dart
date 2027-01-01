import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data.dart';
import '../dates.dart';
import 'announcements_screen.dart';
import 'common.dart';
import 'notifications_screen.dart';
import 'voice.dart';

final reminderRulesProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  return db.from('reminder_rules').select().order('weekday', ascending: true).order('hour', ascending: true);
});

/// Rappels réguliers (dieuwrigne et administrateurs des annonces).
class ReminderRules extends ConsumerWidget {
  const ReminderRules({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final lang = Localizations.localeOf(context).languageCode;

    Future<void> run(Future<void> Function() action) async {
      await guard(context, action);
      ref.invalidate(reminderRulesProvider);
    }

    Future<void> edit([Map<String, dynamic>? rule]) async {
      await Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => ReminderForm(rule)));
      ref.invalidate(reminderRulesProvider);
    }

    Future<void> pause(String id) async {
      final now = DateTime.now();
      final day = await showDatePicker(
          context: context,
          initialDate: now,
          firstDate: now,
          lastDate: now.add(const Duration(days: 365)));
      if (day == null) return;
      await run(() =>
          db.from('reminder_rules').update({'paused_until': isoDay(day)}).eq('id', id));
    }

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: Text(t.newReminder),
        onPressed: edit,
      ),
      body: Loaded<List<Map<String, dynamic>>>(
        ref.watch(reminderRulesProvider),
        onRetry: () => ref.invalidate(reminderRulesProvider),
        (rules) => ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 88), children: [
          for (final r in rules)
            Card(
              child: Column(children: [
                SwitchListTile(
                  title: Text(localized(r, 'title', lang)),
                  subtitle: Text([
                    '${weekdayName(r['weekday'] as int, lang)} ${r['hour']}:00',
                    if (r['paused_until'] != null &&
                        (r['paused_until'] as String).compareTo(isoDay(DateTime.now())) >= 0)
                      '${t.pausedUntil} ${formatDay(DateTime.parse(r['paused_until'] as String), lang)}',
                  ].join(' · ')),
                  value: r['enabled'] as bool,
                  onChanged: (v) => run(() => db
                      .from('reminder_rules')
                      .update({'enabled': v, 'paused_until': null}).eq('id', r['id'] as String)),
                ),
                Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                  VoiceButtons((r['clip'] ?? 'rule:${r['id']}') as String, canRecord: true),
                  IconButton(
                      tooltip: t.pause,
                      icon: const Icon(Icons.pause_circle_outline),
                      onPressed: () => pause(r['id'] as String)),
                  IconButton(
                      tooltip: t.edit,
                      icon: const Icon(Icons.edit),
                      onPressed: () => edit(r)),
                  IconButton(
                      tooltip: t.delete,
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => run(() =>
                          db.from('reminder_rules').delete().eq('id', r['id'] as String))),
                ]),
              ]),
            ),
        ]),
      ),
    );
  }
}

class ReminderForm extends ConsumerStatefulWidget {
  const ReminderForm(this.rule, {super.key});
  final Map<String, dynamic>? rule;

  @override
  ConsumerState<ReminderForm> createState() => _ReminderFormState();
}

class _ReminderFormState extends ConsumerState<ReminderForm> {
  late final titles = {
    for (final k in ['title_fr', 'title_ar', 'title_wo'])
      k: TextEditingController(text: (widget.rule?[k] ?? '') as String),
  };
  late int weekday = (widget.rule?['weekday'] ?? 3) as int;
  late int hour = (widget.rule?['hour'] ?? 18) as int;
  late bool skip = (widget.rule?['skip_without_dahira'] ?? false) as bool;
  late String target = () {
    for (final column in ['commission_id', 'cell_id', 'duty']) {
      if (widget.rule?[column] != null) return '$column:${widget.rule![column]}';
    }
    return '';
  }();

  @override
  void dispose() {
    for (final c in titles.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> save() async {
    if (titles['title_fr']!.text.trim().length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.t.required)));
      return;
    }
    final parts = target.split(':');
    final row = <String, dynamic>{
      for (final e in titles.entries) e.key: e.value.text.trim(),
      'weekday': weekday,
      'hour': hour,
      'skip_without_dahira': skip,
      'commission_id': null,
      'cell_id': null,
      'duty': null,
      if (target.isNotEmpty) parts.first: parts.last,
    };
    final ok = await guard(
        context,
        () => widget.rule == null
            ? db.from('reminder_rules').insert(row)
            : db.from('reminder_rules').update(row).eq('id', widget.rule!['id'] as String));
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final lang = Localizations.localeOf(context).languageCode;
    final targets = audienceOptions(
      context,
      everyone: true,
      commissions: ref.watch(commissionsProvider).valueOrNull ?? const [],
      cells: ref.watch(cellsProvider).valueOrNull ?? const [],
    );
    final names = {'title_fr': 'Français', 'title_ar': 'العربية', 'title_wo': 'Wolof'};
    return Scaffold(
      appBar: AppBar(title: Text(t.newReminder)),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        for (final e in titles.entries) ...[
          TextField(
            controller: e.value,
            textDirection: e.key == 'title_ar' ? TextDirection.rtl : null,
            decoration: InputDecoration(labelText: '${t.message} (${names[e.key]})'),
          ),
          const SizedBox(height: 12),
        ],
        DropdownButtonFormField<int>(
          initialValue: weekday,
          decoration: InputDecoration(labelText: t.weekday),
          items: [
            for (var d = 1; d <= 7; d++)
              DropdownMenuItem(value: d, child: Text(weekdayName(d, lang))),
          ],
          onChanged: (v) => setState(() => weekday = v!),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<int>(
          initialValue: hour,
          decoration: InputDecoration(labelText: t.hourLabel),
          items: [
            for (var h = 0; h < 24; h++) DropdownMenuItem(value: h, child: Text('$h:00')),
          ],
          onChanged: (v) => setState(() => hour = v!),
        ),
        const SizedBox(height: 12),
        // La liste se remplit après le chargement des commissions et des cellules.
        if (targets.any((o) => o.$1 == target))
          DropdownButtonFormField<String>(
            initialValue: target,
            isExpanded: true,
            decoration: InputDecoration(labelText: t.audience),
            items: [
              for (final (value, label) in targets)
                DropdownMenuItem(value: value, child: Text(label)),
            ],
            onChanged: (v) => setState(() => target = v!),
          ),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(t.skipNoDahira),
          value: skip,
          onChanged: (v) => setState(() => skip = v ?? false),
        ),
        FilledButton(onPressed: save, child: Text(t.save)),
      ]),
    );
  }
}

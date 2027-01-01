import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data.dart';
import '../dates.dart';
import '../file_provider.dart';
import '../files.dart';
import '../offline.dart';
import 'common.dart';
import 'notifications_screen.dart' show localized;
import 'publications.dart' show canPublish;

typedef _Row = Map<String, dynamic>;

final programsProvider = FutureProvider<List<_Row>>((ref) async {
  ref.watch(accountProvider);
  final list = await db.from('programs').select().order('rank', ascending: true);
  prefetch('programs', list.map((p) => p['image_path'] as String?), fileBytes);
  return list;
});

/// La date du programme, si elle est connue et pas encore passée.
DateTime? upcomingDay(_Row program) {
  final day = DateTime.tryParse(program['day'] as String? ?? '');
  final now = DateTime.now();
  return day == null || day.isBefore(DateTime(now.year, now.month, now.day)) ? null : day;
}

/// [upcoming] : les programmes datés, en haut de l'accueil ; sinon les autres, en bas.
class Programs extends ConsumerWidget {
  const Programs({super.key, required this.upcoming});
  final bool upcoming;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final manages = canPublish(ref, ref.watch(profileProvider).valueOrNull);
    final list = (ref.watch(programsProvider).valueOrNull ?? const <_Row>[])
        .where((p) => (upcomingDay(p) != null) == upcoming)
        .toList();
    if (upcoming) list.sort((a, b) => upcomingDay(a)!.compareTo(upcomingDay(b)!));

    Future<void> edit([_Row? program]) async {
      await Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => ProgramForm(program)));
      ref.invalidate(programsProvider);
    }

    Future<void> remove(_Row program) async {
      if (!await confirm(context, t.delete) || !context.mounted) return;
      await guard(context, () async {
        final image = program['image_path'] as String?;
        if (image != null) await db.storage.from('programs').remove([image]);
        await db.from('programs').delete().eq('id', program['id'] as Object);
      });
      ref.invalidate(programsProvider);
    }

    if (list.isEmpty && (upcoming || !manages)) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SizedBox(height: 16),
      Text(upcoming ? t.upcomingPrograms : t.annualPrograms,
          style: Theme.of(context).textTheme.titleMedium),
      for (final p in list)
        _ProgramCard(p,
            onEdit: manages ? () => edit(p) : null,
            onDelete: manages ? () => remove(p) : null),
      if (!upcoming && manages)
        TextButton.icon(
            onPressed: () => edit(), icon: const Icon(Icons.add), label: Text(t.addProgram)),
    ]);
  }
}

/// L'image du programme, ou le logo du dahira.
class _Picture extends ConsumerWidget {
  const _Picture(this.path);
  final String? path;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bytes =
        path == null ? null : ref.watch(fileProvider(('programs', path!))).valueOrNull;
    return bytes == null
        ? Image.asset('assets/logo.png', fit: BoxFit.contain)
        : Image.memory(bytes, fit: BoxFit.cover);
  }
}

class _ProgramCard extends StatelessWidget {
  const _ProgramCard(this.program, {this.onEdit, this.onDelete});
  final _Row program;
  final VoidCallback? onEdit, onDelete;

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    final day = upcomingDay(program);
    final period = localized(program, 'period', lang);
    final details = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(localized(program, 'name', lang), style: theme.textTheme.titleMedium),
      if (period.isNotEmpty) Text(period),
      Text(day == null ? context.t.dateUnknown : formatDay(day, lang),
          style: day == null
              ? theme.textTheme.bodySmall
              : theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.primary)),
    ]);
    final actions = onEdit == null
        ? null
        : Row(mainAxisSize: MainAxisSize.min, children: [
            IconButton(
                tooltip: context.t.edit,
                icon: const Icon(Icons.edit_calendar),
                onPressed: onEdit),
            IconButton(
                tooltip: context.t.delete,
                icon: const Icon(Icons.delete_outline),
                onPressed: onDelete),
          ]);
    // Daté : grande image en tête. Sinon : ligne compacte.
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (day != null) SizedBox(height: 180, child: _Picture(program['image_path'] as String?)),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (day == null) ...[
              SizedBox.square(dimension: 56, child: _Picture(program['image_path'] as String?)),
              const SizedBox(width: 12),
            ],
            Expanded(child: details),
          ]),
        ),
        if (actions != null) Align(alignment: AlignmentDirectional.centerEnd, child: actions),
      ]),
    );
  }
}

class ProgramForm extends StatefulWidget {
  const ProgramForm(this.program, {super.key});
  final _Row? program;

  @override
  State<ProgramForm> createState() => _ProgramFormState();
}

class _ProgramFormState extends State<ProgramForm> {
  late final fields = {
    for (final k in ['name_fr', 'name_ar', 'name_wo', 'period_fr', 'period_ar', 'period_wo'])
      k: TextEditingController(text: (widget.program?[k] ?? '') as String),
  };
  late DateTime? day = DateTime.tryParse(widget.program?['day'] as String? ?? '');
  XFile? photo;
  Uint8List? bytes;
  bool busy = false;

  @override
  void dispose() {
    for (final c in fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  Widget input(String key, String label) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
          controller: fields[key],
          textDirection: key.endsWith('_ar') ? TextDirection.rtl : null,
          decoration: InputDecoration(labelText: label),
        ),
      );

  Future<void> pickDay() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final chosen = await showDatePicker(
        context: context,
        initialDate: day != null && !day!.isBefore(today) ? day! : today,
        firstDate: today,
        lastDate: today.add(const Duration(days: 730)));
    if (chosen != null && mounted) setState(() => day = chosen);
  }

  Future<void> pickImage() async {
    final picked = await ImagePicker()
        .pickImage(source: ImageSource.gallery, maxWidth: 1280, imageQuality: 80);
    if (picked == null) return;
    final read = await picked.readAsBytes();
    if (mounted) {
      setState(() {
        photo = picked;
        bytes = read;
      });
    }
  }

  Future<void> save() async {
    if (fields['name_fr']!.text.trim().length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.t.required)));
      return;
    }
    setState(() => busy = true);
    final ok = await guard(context, () async {
      final old = widget.program?['image_path'] as String?;
      var path = old;
      if (photo != null) {
        final png = photo!.name.toLowerCase().endsWith('.png');
        path = '${db.auth.currentUser!.id}/${DateTime.now().microsecondsSinceEpoch}.'
            '${png ? 'png' : 'jpg'}';
        await keepFile('programs', path, bytes!);
        await db.storage.from('programs').uploadBinary(path, bytes!,
            fileOptions: FileOptions(contentType: png ? 'image/png' : 'image/jpeg'));
      }
      final values = {
        for (final e in fields.entries) e.key: e.value.text.trim(),
        'day': day == null ? null : isoDay(day!),
        'image_path': path,
      };
      final id = widget.program?['id'] as Object?;
      if (id == null) {
        await db.from('programs').insert({'id': uuid(), ...values});
      } else {
        await db.from('programs').update(values).eq('id', id);
      }
      if (old != null && old != path) {
        try {
          await db.storage.from('programs').remove([old]);
        } catch (e) {
          debugPrint('$e');
        }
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
    return Scaffold(
      appBar: AppBar(title: Text(widget.program == null ? t.addProgram : t.edit)),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        SizedBox(
          height: 180,
          child: bytes != null
              ? Image.memory(bytes!, fit: BoxFit.contain)
              : _Picture(widget.program?['image_path'] as String?),
        ),
        TextButton.icon(
            onPressed: busy ? null : pickImage,
            icon: const Icon(Icons.photo_camera),
            label: Text(t.photo)),
        input('name_fr', '${t.title} (Français)'),
        input('period_fr', '${t.programPeriod} (Français)'),
        ExpansionTile(
          title: Text('${t.optionalIn} : العربية · Wolof'),
          maintainState: true,
          childrenPadding: const EdgeInsets.only(top: 8),
          children: [
            input('name_ar', '${t.title} (العربية)'),
            input('period_ar', '${t.programPeriod} (العربية)'),
            input('name_wo', '${t.title} (Wolof)'),
            input('period_wo', '${t.programPeriod} (Wolof)'),
          ],
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: pickDay,
          icon: const Icon(Icons.event),
          label: Text(day == null ? t.programDate : formatDay(day!, lang)),
        ),
        if (day != null)
          TextButton(onPressed: () => setState(() => day = null), child: Text(t.removeDate)),
        const SizedBox(height: 12),
        FilledButton(onPressed: busy ? null : save, child: Text(t.save)),
      ]),
    );
  }
}

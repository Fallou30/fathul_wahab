import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data.dart';
import '../dates.dart';
import 'common.dart';
import 'planning_screen.dart';

/// Toutes mes dates d'accueil publiées, sans notification ni audio.
class MyDatesScreen extends ConsumerWidget {
  const MyDatesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = Localizations.localeOf(context).languageCode;
    final me = ref.watch(profileProvider).valueOrNull;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final days = [
      for (final year in [now.year, now.year + 1])
        for (final r in ref.watch(planningProvider(year)).valueOrNull ?? const [])
          if (r['host_id'] == me?.id && r['published'] == true && r['skipped'] != true)
            DateTime.parse(r['day'] as String),
    ].where((d) => !d.isBefore(today)).toList();
    return Scaffold(
      appBar: AppBar(title: Text(context.t.myDates)),
      body: days.isEmpty
          ? Center(child: Text(context.t.noPlanning))
          : ListView(children: [
              for (final d in days)
                ListTile(leading: const Icon(Icons.event), title: Text(formatDay(d, lang))),
            ]),
    );
  }
}

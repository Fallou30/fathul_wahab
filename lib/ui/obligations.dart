import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data.dart';
import 'common.dart';
import 'lock.dart';
import 'money_screen.dart';
import 'voice.dart';

final obligationsProvider = FutureProvider.autoDispose<List<Row_>>((ref) async {
  ref.watch(accountProvider);
  final rows = await db.rpc('my_obligations') as List;
  return [for (final r in rows) Map<String, dynamic>.from(r as Map)];
});

/// En haut de l'accueil : ce que le membre doit pour chaque collecte ouverte.
class MyObligations extends ConsumerWidget {
  const MyObligations({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final rows = ref.watch(obligationsProvider).valueOrNull ?? const <Row_>[];
    if (rows.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(t.myObligations, style: Theme.of(context).textTheme.titleMedium),
      for (final r in rows)
        Card(
          child: InkWell(
            onTap: () async {
              await Navigator.of(context)
                  .push(MaterialPageRoute<void>(builder: (_) => const Locked(MoneyScreen())));
              ref.invalidate(obligationsProvider);
            },
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(r['title'] as String, style: Theme.of(context).textTheme.titleSmall),
                Text([
                  if (r['due'] != null) '${t.myShare} : ${francs(r['due'])}',
                  '✓ ${francs(r['paid'])}',
                  if ((r['pending'] as num) > 0) '${t.toCheck} ${francs(r['pending'])}',
                ].join(' · ')),
                if (r['groups'] != null) Text(r['groups'] as String),
                if (r['goal'] != null && (r['goal'] as num) > 0) ...[
                  const SizedBox(height: 6),
                  LinearProgressIndicator(
                      value: ((r['collected'] as num) / (r['goal'] as num)).clamp(0, 1).toDouble()),
                  Text('${t.totalGoal} : ${francs(r['collected'])} / ${francs(r['goal'])}'),
                ],
                VoiceButtons('campaign:${r['id']}',
                    text: '${r['title']}. '
                        '${r['due'] != null ? '${t.myShare} : ${francs(r['due'])}' : ''}'),
              ]),
            ),
          ),
        ),
    ]);
  }
}

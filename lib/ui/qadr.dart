import 'package:flutter/material.dart';

import '../dates.dart';
import 'common.dart';

/// Tableau de Cheikh Ahmadou Bamba : jour du 1er Ramadan (lundi = 1) → numéro de la nuit.
const qadrNights = {7: 27, 1: 19, 2: 25, 3: 17, 4: 23, 5: 29, 6: 21};

/// Soir (un jeudi) où commence la nuit, d'après le 1er jour du Ramadan.
DateTime qadrEvening(DateTime first) =>
    DateTime(first.year, first.month, first.day + qadrNights[first.weekday]! - 2);

class QadrCard extends StatefulWidget {
  const QadrCard({super.key});

  @override
  State<QadrCard> createState() => _QadrCardState();
}

class _QadrCardState extends State<QadrCard> {
  DateTime? first;

  Future<void> pick() async {
    final day = await showDatePicker(
        context: context,
        initialDate: first ?? DateTime.now(),
        firstDate: DateTime(2026),
        lastDate: DateTime(2045));
    if (day != null && mounted) setState(() => first = day);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final lang = Localizations.localeOf(context).languageCode;
    final names = MaterialLocalizations.of(context);
    final start = first;
    final evening = start == null ? null : qadrEvening(start);
    return Card(
      child: ExpansionTile(
        title: const Text('Laylatoul Qadr · ليلة القدر'),
        childrenPadding: const EdgeInsets.all(16),
        children: [
          // 7 janvier 2024 était un dimanche.
          for (var i = 0; i < 7; i++)
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text(names.formatFullDate(DateTime(2024, 1, 7 + i)).split(RegExp('[ ,،]')).first),
              Text('${qadrNights[i == 0 ? 7 : i]}'),
            ]),
          const SizedBox(height: 12),
          OutlinedButton.icon(
              onPressed: pick, icon: const Icon(Icons.event), label: Text(t.qadrChoose)),
          if (evening != null)
            Text(
              t.qadrNight(
                  formatDay(evening, lang),
                  formatDay(DateTime(evening.year, evening.month, evening.day + 1), lang),
                  '${qadrNights[start!.weekday]}'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
        ],
      ),
    );
  }
}

import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../data.dart';

/// Caisse en PDF : paiements confirmés et dépenses. Marche aussi avec les données gardées.
Future<void> exportCash() async {
  final payments =
      await db.from('payments').select().eq('status', 'confirmed').order('created_at');
  final expenses = await db.from('expenses').select().eq('cancelled', false).order('spent_on');
  final members = await db.from('profiles').select('id, full_name');
  final names = {for (final m in members) m['id']: '${m['full_name']}'};
  String day(Object? d) => '${d ?? ''}'.split('T').first;
  int sum(List<Map<String, dynamic>> rows) =>
      rows.fold(0, (total, r) => total + (r['amount'] as int));

  final doc = pw.Document()
    ..addPage(pw.MultiPage(
        maxPages: 200,
        build: (_) => [
              pw.Header(text: 'Fathoul Wahab - Caisse'),
              pw.Text('Encaissé : ${sum(payments)} F   Dépensé : ${sum(expenses)} F   '
                  'Solde : ${sum(payments) - sum(expenses)} F'),
              pw.SizedBox(height: 12),
              pw.TableHelper.fromTextArray(headers: ['Date', 'Membre', 'Moyen', 'F'], data: [
                for (final p in payments)
                  [day(p['created_at']), names[p['member_id']] ?? '-', p['method'], p['amount']],
              ]),
              pw.SizedBox(height: 12),
              pw.TableHelper.fromTextArray(headers: ['Date', 'Dépense', 'F'], data: [
                for (final e in expenses) [day(e['spent_on']), e['label'], e['amount']],
              ]),
            ]));
  await Printing.sharePdf(bytes: await doc.save(), filename: 'caisse.pdf');
}

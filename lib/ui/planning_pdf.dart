import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

/// Planning d'une année en PDF : téléchargé sur le web, partagé sur le téléphone.
Future<void> exportPlanning(String year, List<List<String>> rows) async {
  final document = pw.Document(
      theme: pw.ThemeData.withFont(
          base: await PdfGoogleFonts.notoSansRegular(),
          bold: await PdfGoogleFonts.notoSansBold(),
          fontFallback: [await PdfGoogleFonts.notoSansArabicRegular()]));
  document.addPage(pw.MultiPage(
      build: (_) => [
            pw.Header(text: 'Fathoul Wahab : planning $year'),
            pw.TableHelper.fromTextArray(headers: ['Date', 'Hôte', 'Adresse'], data: rows),
          ]));
  await Printing.sharePdf(bytes: await document.save(), filename: 'planning_$year.pdf');
}

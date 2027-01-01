import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

// Une page déjà dessinée n'est pas redessinée au retour sur l'écran.
final _pages = Expando<Future<Uint8List>>();

/// La première page d'un PDF, en image.
class PdfThumb extends StatefulWidget {
  const PdfThumb(this.bytes, {super.key});
  final Uint8List bytes;

  @override
  State<PdfThumb> createState() => _PdfThumbState();
}

class _PdfThumbState extends State<PdfThumb> {
  late Future<Uint8List> page = render();

  Future<Uint8List> render() {
    final bytes = widget.bytes;
    return _pages[bytes] ??=
        Printing.raster(bytes, pages: [0], dpi: 110).first.then((p) => p.toPng());
  }

  @override
  void didUpdateWidget(PdfThumb old) {
    super.didUpdateWidget(old);
    if (old.bytes != widget.bytes) page = render();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List>(
      future: page,
      builder: (_, snapshot) {
        if (snapshot.hasData) {
          // Le haut de la page (le titre) reste visible.
          return Image.memory(snapshot.data!,
              fit: BoxFit.cover, alignment: Alignment.topCenter, width: double.infinity);
        }
        return Center(
            child: snapshot.hasError
                ? const Icon(Icons.picture_as_pdf, size: 64)
                : const CircularProgressIndicator());
      });
}

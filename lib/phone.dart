/// Numéros au format international (+221771234567).
class Country {
  const Country(this.code, this.fr, this.ar, this.wo, {this.dropZero = false});
  final String code, fr, ar, wo;

  /// Le 0 initial se supprime après l'indicatif (France, Maroc…).
  final bool dropZero;

  String name(String lang) => lang == 'ar' ? ar : lang == 'wo' ? wo : fr;
}

const countries = [
  Country('+221', 'Sénégal', 'السنغال', 'Senegaal'),
  Country('+33', 'France', 'فرنسا', 'Faraas', dropZero: true),
  Country('+39', 'Italie', 'إيطاليا', 'Itali'),
  Country('+34', 'Espagne', 'إسبانيا', 'Españ'),
  Country('+1', 'États-Unis / Canada', 'أمريكا / كندا', 'Amerig / Kanadaa'),
  Country('+212', 'Maroc', 'المغرب', 'Marog', dropZero: true),
  Country('+222', 'Mauritanie', 'موريتانيا', 'Gànnaar'),
  Country('+220', 'Gambie', 'غامبيا', 'Gàmbi'),
  Country('+223', 'Mali', 'مالي', 'Mali'),
  Country('+225', "Côte d'Ivoire", 'ساحل العاج', 'Kodiwaar'),
  Country('+241', 'Gabon', 'الغابون', 'Gaboŋ'),
  Country('+49', 'Allemagne', 'ألمانيا', 'Almaañ', dropZero: true),
  Country('+32', 'Belgique', 'بلجيكا', 'Belsig', dropZero: true),
  Country('+41', 'Suisse', 'سويسرا', 'Suis', dropZero: true),
  Country('+44', 'Royaume-Uni', 'بريطانيا', 'Angalteer', dropZero: true),
  Country('+966', 'Arabie saoudite', 'السعودية', 'Arabi Sawdit', dropZero: true),
  Country('+971', 'Émirats arabes unis', 'الإمارات', 'Emiraa', dropZero: true),
];

/// [code] vide = « autre pays » : le numéro doit commencer par + ou 00.
/// Renvoie null si le numéro n'est pas valable.
String? internationalNumber(String code, String typed) {
  var n = typed.replaceAll(RegExp(r'[\s\-().]'), '');
  if (n.startsWith('00')) n = '+${n.substring(2)}';
  if (!n.startsWith('+')) {
    if (code.isEmpty) return null;
    if (n.startsWith('0') && countries.any((c) => c.code == code && c.dropZero)) {
      n = n.substring(1);
    }
    n = '$code$n';
  }
  if (!RegExp(r'^\+[1-9]\d{7,14}$').hasMatch(n)) return null;
  if (n.startsWith('+221') && n.length != 13) return null;
  return n;
}

/// Sépare un numéro enregistré en (indicatif, reste) pour le réafficher.
(String, String) splitNumber(String stored) {
  for (final c in countries) {
    if (stored.startsWith(c.code)) return (c.code, stored.substring(c.code.length));
  }
  return (stored.startsWith('+') ? '' : '+221', stored);
}

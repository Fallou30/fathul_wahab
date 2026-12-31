/// Dates écrites en français, arabe et wolof (le paquet intl n'a pas le wolof).
const _months = {
  'fr': ['janvier', 'février', 'mars', 'avril', 'mai', 'juin', 'juillet', 'août',
    'septembre', 'octobre', 'novembre', 'décembre'],
  'ar': ['يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', 'يوليو', 'أغسطس',
    'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'],
  'wo': ['Samwiye', 'Fewriye', 'Mars', 'Awril', 'Me', 'Suwe', 'Sulet', 'Ut',
    'Sàttumbar', 'Oktoobar', 'Nowàmbar', 'Desàmbar'],
};

String monthName(int month, String lang) => (_months[lang] ?? _months['fr']!)[month - 1];

String formatDay(DateTime d, String lang) => '${d.day} ${monthName(d.month, lang)} ${d.year}';

String formatMoment(DateTime d, String lang) =>
    '${formatDay(d, lang)} · ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

/// Date au format attendu par la base : 2027-01-07.
String isoDay(DateTime d) => d.toIso8601String().substring(0, 10);

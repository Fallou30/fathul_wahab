import json, collections
textes = {
  'fr': ('Hors connexion : dernières données affichées.', 'En attente de connexion : {n} action(s).', '{n} action(s) envoyée(s).', '{n} action(s) refusée(s) par le serveur.'),
  'ar': ('لا يوجد اتصال: تُعرض آخر البيانات.', 'في انتظار الاتصال: {n}', 'تم الإرسال: {n}', 'رُفضت: {n}'),
  'wo': ('Amul connexion.', 'Xaar connexion : {n}', 'Yónnee nañu {n}', 'Nanguwuñu {n}'),
}
for lang, (off, wait, done, refused) in textes.items():
    path = f'lib/l10n/app_{lang}.arb'
    d = json.load(open(path, encoding='utf-8'), object_pairs_hook=collections.OrderedDict)
    d['offlineMode'] = off
    for key, value in (('waiting', wait), ('syncDone', done), ('syncRefused', refused)):
        d[key] = value
        d['@' + key] = {'placeholders': {'n': {'type': 'String'}}}
    json.dump(d, open(path, 'w', encoding='utf-8'), ensure_ascii=False, indent=2)

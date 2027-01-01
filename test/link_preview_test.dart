import 'package:fathoul_wahab/link_preview.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('balises de partage d’une page', () {
    final info = parsePage(
        '<title>Autre</title>'
        '<meta property="og:title" content="Rencontre &amp; dahira">'
        "<meta content='Abonnez-vous' name='description'>"
        '<meta property="og:image" content="/vignette.jpg">',
        Uri.parse('https://exemple.sn/page'));
    expect(info.title, 'Rencontre & dahira');
    expect(info.text, 'Abonnez-vous');
    expect(info.image, 'https://exemple.sn/vignette.jpg');
  });

  test('logo du réseau', () {
    expect(siteLogo('https://t.me/canal'), endsWith('domain=telegram.org'));
    expect(siteLogo('https://www.tiktok.com/@x'), endsWith('domain=tiktok.com'));
  });

  test('vignette YouTube', () {
    const image = 'https://i.ytimg.com/vi/abcdefghijk/hqdefault.jpg';
    expect(youtubeImage(Uri.parse('https://youtu.be/abcdefghijk')), image);
    expect(youtubeImage(Uri.parse('https://www.youtube.com/live/abcdefghijk')), image);
    expect(youtubeImage(Uri.parse('https://t.me/canal')), '');
  });
}

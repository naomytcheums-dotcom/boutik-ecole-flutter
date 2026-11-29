import 'package:boutik_ecole/figma/live/backend.dart';
import 'package:boutik_ecole/figma/live/date_pick.dart';
import 'package:boutik_ecole/figma/live/lists.dart';
import 'package:boutik_ecole/figma/live/seller_new_product.dart';
import 'package:boutik_ecole/figma/live/share.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('photos d’annonce : le chemin du stockage se retrouve depuis son adresse publique', () {
    const url = 'https://abc.supabase.co/storage/v1/object/public/listing-images/u1/a1/1-photo.png';
    expect(Backend.storagePathOf('listing-images', url), 'u1/a1/1-photo.png');
    expect(Backend.storagePathOf('listing-images', 'u1/a1/1-photo.png'), 'u1/a1/1-photo.png');
    expect(Backend.listingImageUrl(url), url);
  });

  test('vidéo : format, poids et durée de 3 minutes au maximum', () {
    expect(videoRefusal(name: 'a.mp4', bytes: 1000, duration: const Duration(minutes: 3)), isNull);
    expect(videoRefusal(name: 'a.mp4', bytes: 1000, duration: const Duration(minutes: 3, seconds: 1)), contains('trop longue'));
    expect(videoRefusal(name: 'a.mp4', bytes: maxVideoBytes + 1), contains('30 Mo'));
    expect(videoRefusal(name: 'a.mov', bytes: 1000), contains('MP4'));
    expect(videoRefusal(name: 'a.mov', bytes: 1000, allowMov: true), isNull);
  });

  test('partage : WhatsApp, SMS, e-mail, Telegram et Facebook portent le lien', () {
    final t = shareTargets('Mon profil : https://boutik-ecole.vercel.app/#/p/1', 'Profil');
    expect(t.keys, ['whatsapp', 'sms', 'email', 'telegram', 'facebook']);
    for (final u in t.values) {
      expect(Uri.decodeFull(u), contains('boutik-ecole.vercel.app'));
    }
  });

  test('calendrier : les deux formats de date sont relus', () {
    expect(parseDateText('07/03/2002'), DateTime(2002, 3, 7));
    expect(parseDateText('2027-01-15'), DateTime(2027, 1, 15));
    expect(dateText(DateTime(2027, 1, 5), slash: true), '05/01/2027');
    expect(parseDateText('bientôt'), isNull);
  });

  test('au moins 10 catégories par filière, et des langues avec drapeau', () {
    expect(portfolioCategoriesByField.keys, iutFilieres);
    for (final e in portfolioCategoriesByField.entries) {
      expect(e.value.length, greaterThanOrEqualTo(10), reason: e.key);
    }
    expect(languagesWithFlags['Français'], '🇫🇷');
    expect(languagesWithFlags.length, greaterThanOrEqualTo(30));
  });
}

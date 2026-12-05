import 'package:boutik_ecole/figma/live/profile_links.dart';
import 'package:boutik_ecole/figma/live/profile_networks.dart';
import 'package:boutik_ecole/figma/live/qr.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('un lien est rattaché à son réseau et « Site web » reste à part', () {
    expect(networkForUrl('https://www.instagram.com/moi')?.id, 'instagram');
    expect(networkForUrl('https://fb.me/moi')?.id, 'facebook');
    expect(networkForUrl('https://mon-portfolio.com'), isNull);
    expect(isWebsiteLink(ProfileLink('Site web', 'https://mon-portfolio.com')), isTrue);
    expect(isWebsiteLink(ProfileLink('Instagram', 'https://instagram.com/moi')), isFalse);
  });

  test('saisie du lien : domaine du réseau contrôlé, https ajouté', () {
    final insta = kProfileNetworks.firstWhere((n) => n.id == 'instagram');
    expect(normalizeLinkInput('mon-portfolio.com/x'), 'https://mon-portfolio.com/x');
    expect(networkLinkError(insta, 'https://www.instagram.com/moi'), isNull);
    expect(networkLinkError(insta, 'https://tiktok.com/@moi'), isNotNull);
    expect(networkLinkError(null, 'http://pas-https.com'), isNotNull);
  });

  test('le QR personnel encode le lien public du profil et le scan le relit', () {
    const id = '0f8fad5b-d9cb-469f-a165-70867728950e';
    expect(qrProfileIdOf('https://boutik-ecole.vercel.app/#/etudiant/$id'), id);
    expect(qrProfileIdOf('https://boutik-ecole.vercel.app/#/etudiant/pas-un-id'), isNull);
    expect(qrProfileIdOf('https://boutik-ecole.vercel.app/?qr=abc'), isNull);
  });

  test('un lien public de profil s’ouvre directement (pas d’écran de démarrage)', () {
    const id = '0f8fad5b-d9cb-469f-a165-70867728950e';
    expect(profileDeepLinkOf('/etudiant/$id'), '/etudiant/$id');
    expect(profileDeepLinkOf('/s/01'), isNull);
    expect(profileDeepLinkOf('/etudiant/'), isNull);
    expect(profileDeepLinkOf(''), isNull);
  });

  testWidgets('le QR affiche le logo de l’application au centre', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: Center(child: QrView(data: 'https://boutik-ecole.vercel.app/#/etudiant/x')))));
    final logo = tester.widget<Image>(find.byType(Image));
    expect((logo.image as AssetImage).assetName, 'assets/images/ref_logo_be.png');
  });
}

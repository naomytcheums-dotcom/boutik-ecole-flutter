// GÉNÉRÉ par tool/figma_export/convert.py — écran 14 (nœud Figma 20:173). Ne pas éditer à la main.
// ignore_for_file: camel_case_types, prefer_is_empty, prefer_interpolation_to_compose_strings, unnecessary_string_interpolations, unused_import, prefer_const_constructors, prefer_const_literals_to_create_immutables
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../gen.dart';
import '../nav.dart';
import '../live/store.dart';
import '../live/l06.dart';
import '../live/l09.dart';
import '../live/lfav.dart';
import '../live/auth.dart';
import '../live/seller.dart';
import '../live/review.dart';
import '../live/audit.dart';
import '../live/admin.dart';
import '../live/talents.dart';
import '../live/hackathons.dart';
import '../live/ops.dart';
import '../live/missions.dart';
import '../live/docs.dart';
import '../live/kela.dart';
import '../live/chat.dart';
import '../live/share.dart';
import '../live/pay.dart';
import '../../data/repositories/repositories.dart' show cartProvider;

class G_14 extends ConsumerWidget {
  const G_14({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GScreen(w: 390, h: 900, radius: 34, bg: LinearGradient(begin: Alignment(0, -1), end: Alignment(0, 1), colors: [Color(0xFFF7F5FB), Color(0xFFEEE8F3), Color(0xFFF7E6D6)], stops: [0, 0.5, 1]), children: [
      gP(200, 147, 300, 300, gBox(color: Color(0x8CCDB2F2), layerBlur: 120, oval: true), fx: 'halo'),
      gP(-110, 624, 300, 300, gBox(color: Color(0x80FFC38A), layerBlur: 120, oval: true), fx: 'halo'),
      gP(30, 19, 30, 18, gText('9:41', 14.5, Color(0xFF111015), weight: 700)),
      gP(281, 27, 9, 11, gImg('assets/figma/v/b121442ee3614d.svg')),
      gP(286, 24, 9, 14, gImg('assets/figma/v/c57de3594f8754.svg')),
      gP(291, 21, 9, 17, gImg('assets/figma/v/a1b9d0cbd609c8.svg')),
      gP(296, 18, 9, 20, gImg('assets/figma/v/5b8887c3459f31.svg')),
      gP(307, 19.941, 20, 12.259, gImg('assets/figma/v/560b90a7edf47b.svg')),
      gP(312.4, 27.8, 9.2, 9.2, gImg('assets/figma/v/415c542d2adf04.svg')),
      gP(331.5, 19.5, 28, 17, gImg('assets/figma/v/6a818f3296df50.svg')),
      gP(333.5, 21.5, 22, 13, gImg('assets/figma/v/270d9e714b8cbf.svg')),
      gP(355, 23, 8, 10, gImg('assets/figma/v/6ed615efa73f1c.svg')),
      gP(31, 73, 22, 22, const SizedBox.expand(), tap: gEcranLarge(context) ? null : () => gBack(context)),
      gP(21.98, 63.98, 40, 40, gSurPetit(const GGlassCircle())),
      gP(32.583, 74.583, 12.417, 18.833, gSurPetit(gImg('assets/figma/v/65dc27d13237d5.svg'))),
      gP(32.583, 81, 18.833, 6, gSurPetit(gImg('assets/figma/v/cfefc4b0da4201.svg'))),
      gP(76, 71, 118, 26, gText('Vérification', 21, Color(0xFF111015), weight: 700)),
      gP(66, 281.5, 258, 29, gText('Vérification du compte', 23, Color(0xFF111015), weight: 800, align: TextAlign.center)),
      gP(76, 329, 238, 42, gText('Entrez le code à 6 chiffres envoyé au\n+237 6•• •• •• 42', 14, Color(0xFF57545F), lh: 21, align: TextAlign.center), show: demoContent),
      // Avec le serveur, la vérification passe par un lien envoyé par e-mail : aucun code à saisir, aucun compte à rebours.
      gP(50, 329, 290, 63, gText('Un lien de confirmation a été envoyé à votre adresse e-mail. Ouvrez-le puis connectez-vous.', 14, Color(0xFF57545F), lh: 21, align: TextAlign.center, wrap: true), show: !demoContent),
      gP(24, 410, 50, 64, gBox(color: Color(0xFFFFFFFF), border: Color(0xFFECE8F2), bw: 1.5, radii: [16, 16, 16, 16]), show: demoContent),
      gP(41, 427, 16, 30, gText(gm('4', ''), 24, Color(0xFF111015), weight: 700, align: TextAlign.center), show: (false)),
      gP(82, 410, 50, 64, gBox(color: Color(0xFFFFFFFF), border: Color(0xFFECE8F2), bw: 1.5, radii: [16, 16, 16, 16]), show: demoContent),
      gP(99, 427, 16, 30, gText(gm('8', ''), 24, Color(0xFF111015), weight: 700, align: TextAlign.center), show: (false)),
      gP(140, 410, 50, 64, gBox(color: Color(0xFFFFFFFF), border: Color(0xFFECE8F2), bw: 1.5, radii: [16, 16, 16, 16]), show: demoContent),
      gP(157.5, 427, 15, 30, gText(gm('2', ''), 24, Color(0xFF111015), weight: 700, align: TextAlign.center), show: (false)),
      gP(198, 410, 50, 64, gBox(color: Color(0xFFFFFDF7), border: Color(0xFFF5B730), bw: 2.5, radii: [16, 16, 16, 16]), show: demoContent),
      gP(256, 410, 50, 64, gBox(color: Color(0xFFF4F1F8), border: Color(0xFFECE8F2), bw: 1.5, radii: [16, 16, 16, 16]), show: demoContent),
      gP(314, 410, 50, 64, gBox(color: Color(0xFFF4F1F8), border: Color(0xFFECE8F2), bw: 1.5, radii: [16, 16, 16, 16]), show: demoContent),
      gP(103, 512, 184, 16, gText(demoContent ? 'Vous n’avez pas reçu le code ?' : 'Vous n’avez pas reçu l’e-mail ?', 13, Color(0xFF57545F), align: TextAlign.center)),
      gP(125.5, 537.5, 139, 17, gText(demoContent ? 'Renvoyer dans 00:45' : 'Renvoyer le lien', 13.5, Color(0xFF6D4AFF), weight: 600, align: TextAlign.center)),
      gP(24, 598, 342, 54, gBox(color: Color(0xFF111015), shadows: [BoxShadow(color: Color(0x29122640), offset: Offset(0, 5), blurRadius: 12, spreadRadius: 0)], radii: [27, 27, 27, 27])),
      gP(153, 615, 56, 20, gText('Vérifier', 16, Color(0xFFFFFFFF), weight: 600, align: TextAlign.center), show: demoContent),
      gP(24, 615, 342, 20, gText('Se connecter', 16, Color(0xFFFFFFFF), weight: 600, align: TextAlign.center), show: !demoContent),
      if (demoContent) ...List.generate(6, (i) => gP(37.0 + 58.5 * i, 427, 24, 30, Consumer(builder: (c, ref, _) { final o = ref.watch(formProvider)['otp'] ?? ''; return gText(o.length > i ? o[i] : '', 24, Color(0xFF111015), weight: 700, align: TextAlign.center, wrap: true); }))),
      gP(24, 415, 342, 54, GField(hint: '', size: 20, hintColor: Color(0x00000000), textColor: Color(0x00000000), padL: 0, numeric: true, maxLength: 6, onChanged: (v) { ref.read(formProvider.notifier).put('otp', v); }), show: demoContent),
      gP(219.75, 622, 16.5, 6, gImg('assets/figma/v/2d30ecf6147fbb.svg'), show: demoContent),
      gP(225, 616.75, 11.25, 16.5, gImg('assets/figma/v/996965d4e56708.svg'), show: demoContent),
      gP(132, 679, 126, 18, gText(demoContent ? 'Modifier le numéro' : 'Modifier mes informations', 14, Color(0xFF111015), weight: 600, align: TextAlign.center)),
      gP(41.667, 763.833, 20.667, 24.336, gImg('assets/figma/v/4a97fa67bf8752.svg')),
      gP(46.25, 771.167, 11.5, 9.667, gImg('assets/figma/v/e6203e14164ad6.svg')),
      gP(76, 758, 194, 36, gText(demoContent ? 'Ne partagez jamais ce code.\nIl est valable pendant 10 minutes.' : 'Ne partagez jamais ce lien\nde confirmation.', 12.5, Color(0xFF57545F), lh: 18)),
      gP(125, 884, 140, 5, gBox(color: Color(0xFF111015), radii: [3, 3, 3, 3])),
      gP(152.666, 207.833, 71.667, 38.334, gImg('assets/figma/r/178_21.png')),
      gP(165.166, 157.833, 46.667, 46.667, gImg('assets/figma/r/178_22.png')),
      gP(211, 182.834, 38.333, 30, gImg('assets/figma/r/178_23.png')),
      gTap(24, 598, 342, 54, () { if (demoContent) { submitOtp(ref, context); } else { gOpen(context, '11'); } }),
      gTap(103, 530, 184, 30, () { resendSignupCode(ref, context); }),
      gTap(132, 679, 126, 18, () { gOpen(context, '12'); }),
    ]);
  }
}

// GÉNÉRÉ par tool/figma_export/convert.py — écran 11 (nœud Figma 20:2). Ne pas éditer à la main.
// ignore_for_file: camel_case_types, prefer_is_empty, prefer_interpolation_to_compose_strings, unnecessary_string_interpolations, unused_import, prefer_const_constructors, prefer_const_literals_to_create_immutables
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../gen.dart';
import '../nav.dart';
import '../live/tp_ui.dart' show GlassBack;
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

class G_11 extends ConsumerWidget {
  const G_11({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final modeMail = ref.watch(loginModeProvider) == 1; // onglet « E-mail » : champ d'adresse, sans préfixe +237
    return GScreen(w: 390, h: 900, radius: 34, bg: LinearGradient(begin: Alignment(0, -1), end: Alignment(0, 1), colors: [Color(0xFFF7F5FB), Color(0xFFEEE8F3), Color(0xFFF7E6D6)], stops: [0, 0.5, 1]), children: [
      gP(16, 52, 44, 44, Builder(builder: (context) {
        // sur ordinateur, la page est déjà au premier niveau : pas de flèche de retour
        final v = View.of(context);
        return v.physicalSize.width / v.devicePixelRatio >= 900 ? const SizedBox.shrink() : GlassBack(onTap: () => gBack(context));
      })),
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
      gP(153, 84, 84, 72, gBox(image: 'assets/figma/img/2e8548b8fa2eb7935169a49b6595e1aa760c7c62.png', fit: BoxFit.contain)),
      gP(117, 183, 156, 34, gText('Bon retour !', 27, Color(0xFF111015), weight: 800, align: TextAlign.center)),
      gP(43, 223, 304, 18, gText('Connectez-vous pour accéder à votre espace', 14, Color(0xFF57545F), align: TextAlign.center)),
      gP(24, 262, 342, 50, gBox(color: Color(0xFFEFF1F4), radii: [25, 25, 25, 25])),
      Positioned.fill(child: GChoiceGroup(key: ValueKey('li_tab$modeMail'), chips: [GChip(28, 266, 168, 42, 'Téléphone', 14.5, 600), GChip(197, 266, 168, 42, 'E-mail', 14.5, 500)], selected: modeMail ? 1 : 0, selFill: Color(0xFF111015), unselFill: Color(0x00FFFFFF), selText: Color(0xFFFFFFFF), unselText: Color(0xFF57545F), radius: 21, onChanged: (i) { ref.read(loginModeProvider.notifier).set(i); ref.read(formProvider.notifier).clear(const ['li_id']); ref.read(errorsProvider.notifier).clear(); })),
      gP(24, 338, 160, 16, gText(modeMail ? 'Adresse e-mail' : 'Numéro de téléphone', 13, Color(0xFF111015), weight: 600)),
      gP(24, 362, 342, 52, GField(key: ValueKey('li_id$modeMail'), hint: modeMail ? 'exemple@mail.com' : '6 XX XX XX XX', size: 14.5, hintColor: Color(0xFF57545F), weight: 500, padL: modeMail ? 52 : 100, onChanged: (v) { ref.read(formProvider.notifier).put('li_id', v); })),
      errorText('li_id', 28, 416),
      gP(41.458, 377.083, 17.083, 21.833, gImg('assets/figma/v/2660f7e30da185.svg')),
      gP(47, 389.75, 6.008, 6, gImg('assets/figma/v/964b38e3841185.svg')),
      gP(74, 379, 35, 18, gText('+237', 14.5, Color(0xFF111015), weight: 600), show: !modeMail),
      gP(116, 376, 1.5, 24, gBox(color: Color(0xFFECE8F2)), show: !modeMail),
      gP(24, 428, 84, 16, gText('Mot de passe', 13, Color(0xFF111015), weight: 600)),
      gP(24, 452, 342, 52, GField(hint: 'Mot de passe', size: 14.5, hintColor: Color(0xFF57545F), weight: 500, padL: 52, obscure: true, onChanged: (v) { ref.read(formProvider.notifier).put('li_pw', v); }, onSubmitted: (v) { submitLogin(ref, context); })),
      errorText('li_pw', 28, 506),
      rememberBox(24, 519),
      gP(39.875, 474.208, 20.25, 14.708, gImg('assets/figma/v/32a45c6e5f0fcb.svg')),
      gP(43.042, 467.083, 13.917, 13.125, gImg('assets/figma/v/1fb86fed903268.svg')),
      gP(327.083, 469.458, 21.833, 17.083, gImg('assets/figma/v/abcfc4162eb13b.svg')),
      gP(332.625, 472.625, 10.75, 10.75, gImg('assets/figma/v/e4edba8fd4f28c.svg')),
      gP(231, 520, 135, 16, gText('Mot de passe oublié ?', 13, Color(0xFF6D4AFF), weight: 600, align: TextAlign.right)),
      gP(24, 556, 342, 54, gBox(color: Color(0xFF111015), shadows: [BoxShadow(color: Color(0x29122640), offset: Offset(0, 5), blurRadius: 12, spreadRadius: 0)], radii: [27, 27, 27, 27])),
      gP(129, 573, 104, 20, gText('Se connecter', 16, Color(0xFFFFFFFF), weight: 600, align: TextAlign.center)),
      gP(243.75, 580, 16.5, 6, gImg('assets/figma/v/2d30ecf6147fbb.svg')),
      gP(249, 574.75, 11.25, 16.5, gImg('assets/figma/v/996965d4e56708.svg')),
      gP(24, 650, 142, 1, gBox(color: Color(0xFFECE8F2))),
      gP(186.5, 642, 17, 16, gText('ou', 13, Color(0xFF57545F), weight: 500, align: TextAlign.center)),
      gP(224, 650, 142, 1, gBox(color: Color(0xFFECE8F2))),
      gP(24, 678, 342, 54, gBox(color: Color(0x00FFFFFF), border: Color(0xFFD9D3E6), bw: 1.5, radii: [27, 27, 27, 27])),
      gP(134, 695.5, 122, 19, gText('Créer un compte', 15, Color(0xFF111015), weight: 600, align: TextAlign.center)),
      gP(40.5, 773, 309, 34, gText('En continuant, vous acceptez nos Conditions d’utilisation\net notre Politique de confidentialité.', 11.5, Color(0xFF57545F), lh: 17, align: TextAlign.center)),
      gP(125, 884, 140, 5, gBox(color: Color(0xFF111015), radii: [3, 3, 3, 3])),
      gTap(24, 556, 342, 54, () { submitLogin(ref, context); }),
      gTap(24, 678, 342, 54, () { gOpen(context, '12'); }),
      gTap(231, 520, 135, 16, () { gOpen(context, '15'); }),
      gTap(40.5, 773, 309, 34, () { gOpen(context, '17'); }),
    ]);
  }
}

// GÉNÉRÉ par tool/figma_export/convert.py — écran 18b (nœud Figma 22:123). Ne pas éditer à la main.
// ignore_for_file: camel_case_types, prefer_is_empty, prefer_interpolation_to_compose_strings, unnecessary_string_interpolations, unused_import, prefer_const_constructors, prefer_const_literals_to_create_immutables
import '../gdata.dart' show gNetImage;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../gen.dart';
import '../nav.dart';
import '../live/store.dart';
import '../live/profile_data.dart';
import '../live/verification.dart';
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
import '../live/inert_actions.dart';
import '../live/pay.dart';
import '../../data/repositories/repositories.dart' show cartProvider;

class G_18b extends ConsumerWidget {
  const G_18b({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Une organisation n'a ni établissement, ni département, ni date de naissance à indiquer : son nom, son type et ses pièces vont dans la fiche d'organisation.
    final acc = ref.watch(profileAccountProvider);
    final co = !demoContent && acc.staff.isEmpty && acc.role == 2;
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
      gP(76, 71, 218, 26, gText('Compléter mon profil', 21, Color(0xFF111015), weight: 700)),
      gP(24, 130, 120, 16, gText(demoContent || ref.watch(profileAccountProvider).role == 1 ? 'Étape 1 sur 2' : 'Dernière étape', 12.5, Color(0xFF57545F), weight: 600)),
      gP(334, 130, 32, 16, gText(demoContent ? '50 %' : '', 12.5, Color(0xFF6D4AFF), weight: 700, align: TextAlign.right)),
      gP(24, 152, 342, 6, gBox(color: Color(0xFFE4E8EE), radii: [3, 3, 3, 3])),
      gP(24, 152, 171, 6, gBox(color: Color(0xFF6A4DFF), radii: [3, 3, 3, 3])),
      gP(181.175, 196.075, 40.25, 40.25, gImg('assets/figma/r/173_49.png')),
      gP(169.1, 236.325, 64.4, 32.2, gImg('assets/figma/r/173_50.png')),
      gP(168, 194, 68, 76, Consumer(builder: (context, ref, _) { final u = ref.watch(profileAccountProvider).avatarUrl; return u.isEmpty ? const SizedBox.shrink() : ClipOval(child: gNetImage(u, fit: BoxFit.cover, width: 68, height: 68, errorBuilder: (_, e, st) => const SizedBox.shrink())); })),
      gP(217, 247, 30, 30, gBox(color: Color(0xFF111015), border: Color(0xFFFCFCFD), bw: 3, oval: true)),
      gP(222.333, 253.667, 19.333, 16.667, gImg('assets/figma/v/137457bf84ef00.svg')),
      gP(227, 257.667, 10, 10, gImg('assets/figma/v/d54cbc802ab6f7.svg')),
      gP(141.5, 288, 107, 16, gText('Ajouter une photo', 12.5, Color(0xFF57545F), weight: 500, align: TextAlign.center)),
      gP(24, 318, 130, 16, gText(co ? 'Prénom du contact' : 'Prénom', 13, Color(0xFF111015), weight: 600)),
      gP(24, 342, 165, 52, GField(hint: 'Votre prénom', initial: ref.read(profileAccountProvider).firstName, size: 14.5, hintColor: Color(0xFF57545F), weight: 500, padL: 52, onChanged: (v) { ref.read(formProvider.notifier).put('pf_first', v); })),
      errorText('pf_first', 28, 396),
      gP(43.042, 357.875, 13.917, 13.917, gImg('assets/figma/v/15e6e73e8eaf8c.svg')),
      gP(40.667, 365.792, 18.667, 12.333, gImg('assets/figma/v/179cc05e604d6c.svg')),
      gP(201, 318, 130, 16, gText(co ? 'Nom du contact' : 'Nom', 13, Color(0xFF111015), weight: 600)),
      gP(201, 342, 165, 52, GField(hint: 'Votre nom', initial: ref.read(profileAccountProvider).lastName, size: 14.5, hintColor: Color(0xFF57545F), weight: 500, padL: 52, onChanged: (v) { ref.read(formProvider.notifier).put('pf_last', v); })),
      errorText('pf_last', 205, 396),
      gP(220.042, 357.875, 13.917, 13.917, gImg('assets/figma/v/15e6e73e8eaf8c.svg')),
      gP(217.667, 365.792, 18.667, 12.333, gImg('assets/figma/v/179cc05e604d6c.svg')),
      gP(24, 402, 27, 16, gText('Ville', 13, Color(0xFF111015), weight: 600)),
      gP(226, 399, 140, 22, gText('Détecter ma ville', 12.5, Color(0xFF6D4AFF), weight: 600, align: TextAlign.right), tap: () => detectMyCity(context, ref), show: !demoContent),
      gP(24, 426, 342, 52, GField(key: ValueKey('pf_city${ref.watch(cityDetectProvider)}'), hint: 'Votre ville', initial: ref.read(formProvider)['pf_city'] ?? ref.read(profileAccountProvider).city, size: 14.5, hintColor: Color(0xFF111015), weight: 500, padL: 52, onChanged: (v) { ref.read(formProvider.notifier).put('pf_city', v); })),
      gP(40.667, 441.083, 18.667, 21.833, gImg('assets/figma/v/ca6f47051d57ee.svg')),
      gP(44.625, 445.042, 10.75, 10.75, gImg('assets/figma/v/e4edba8fd4f28c.svg')),
      gP(24, 486, 342, 90, gText('Le nom de votre organisation, son type, ses coordonnées et vos pièces justificatives se renseignent dans la fiche d’organisation (menu du compte), que l’administrateur vérifie avant que vous puissiez publier. Aucune carte d’étudiant n’est demandée.', 13, Color(0xFF57545F), lh: 19, wrap: true), show: co),
      gP(24, 486, 90, 16, gText('Établissement', 13, Color(0xFF111015), weight: 600), show: !co),
      gP(24, 510, 342, 52, demoContent ? GField(hint: '', initial: ref.read(profileAccountProvider).institution, size: 14.5, hintColor: Color(0xFF111015), weight: 500, padL: 52) : PickerField(nameKey: 'pf_inst_name', fallback: ref.read(profileAccountProvider).institution, placeholder: 'Sélectionnez votre établissement', onTap: () => chooseInstitution(context, ref)), show: !co),
      gP(39.875, 540.125, 20.25, 6, gImg('assets/figma/v/9fb7039520b7d8.svg'), show: !co),
      gP(41.458, 525.875, 17.083, 20.25, gImg('assets/figma/v/1bbed30d4cf1bb.svg'), show: !co),
      gP(44.625, 535.375, 10.75, 10.75, gImg('assets/figma/v/b613473d8b1e6c.svg'), show: !co),
      gP(44.625, 531.417, 6.008, 6, gImg('assets/figma/v/964b38e3841185.svg'), show: !co),
      gP(49.375, 531.417, 6.008, 6, gImg('assets/figma/v/964b38e3841185.svg'), show: !co),
      gP(330.25, 530.625, 15.5, 10.75, gImg('assets/figma/v/8b32726bc37872.svg'), show: !co),
      gP(24, 570, 85, 16, gText('Département', 13, Color(0xFF111015), weight: 600), show: !co),
      gP(24, 594, 342, 52, demoContent ? GField(hint: 'Sélectionnez votre département', size: 14.5, hintColor: Color(0xFF57545F), weight: 500, padL: 52) : PickerField(nameKey: 'pf_dept_name', fallback: ref.read(profileAccountProvider).department, placeholder: 'Sélectionnez votre département', onTap: () => chooseDepartment(context, ref)), show: !co),
      gP(39.083, 611.458, 21.833, 13.917, gImg('assets/figma/v/f8f1468656c247.svg'), show: !co),
      gP(42.25, 617, 15.5, 11.74, gImg('assets/figma/v/1428c626f14b2f.svg'), show: !co),
      gP(330.25, 614.625, 15.5, 10.75, gImg('assets/figma/v/8b32726bc37872.svg'), show: !co),
      gP(24, 654, 114, 16, gText('Date de naissance', 13, Color(0xFF111015), weight: 600), show: !co),
      gP(24, 678, 342, 52, GField(hint: 'JJ/MM/AAAA', dateMask: true, size: 14.5, hintColor: Color(0xFF57545F), weight: 500, padL: 52, onChanged: (v) { ref.read(formProvider.notifier).put('pf_birth', v); }), show: !co),
      gP(43.042, 693.875, 13.917, 13.917, gImg('assets/figma/v/15e6e73e8eaf8c.svg'), show: !co),
      gP(40.667, 701.792, 18.667, 12.333, gImg('assets/figma/v/179cc05e604d6c.svg'), show: !co),
      gP(24, 764, 342, 54, gBox(color: Color(0xFF111015), shadows: [BoxShadow(color: Color(0x29122640), offset: Offset(0, 5), blurRadius: 12, spreadRadius: 0)], radii: [27, 27, 27, 27])),
      gP(142.5, 781, 77, 20, gText('Continuer', 16, Color(0xFFFFFFFF), weight: 600, align: TextAlign.center)),
      gP(230.25, 788, 16.5, 6, gImg('assets/figma/v/2d30ecf6147fbb.svg')),
      gP(235.5, 782.75, 11.25, 16.5, gImg('assets/figma/v/996965d4e56708.svg')),
      gP(125, 884, 140, 5, gBox(color: Color(0xFF111015), radii: [3, 3, 3, 3])),
      gTap(24, 764, 342, 54, () { submitProfile(ref, context); }),
      gTap(135.5, 280, 119, 32, () { changeProfilePhoto(context, ref); }),
      gTap(166, 194, 82, 80, () { changeProfilePhoto(context, ref); }), // audit 01/11 : « Ajouter une photo » n'avait aucun effet
    ]);
  }
}

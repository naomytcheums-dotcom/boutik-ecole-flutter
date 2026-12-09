// GÉNÉRÉ par tool/figma_export/convert.py — écran 188 (nœud Figma 61:1366). Ne pas éditer à la main.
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
import '../live/inert_actions.dart';
import '../live/pay.dart';
import '../live/b2b_screens.dart';
import '../live/org_shell.dart' show OrgPage;
import '../live/responsive.dart' show OrgShellScope;
import '../../data/repositories/repositories.dart' show cartProvider;

class G_188 extends ConsumerWidget {
  const G_188({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!demoContent && OrgShellScope.of(context)) return const OrgPage(title: 'Recherche de talents', subtitle: 'Étudiants et équipes de l’IUT, par compétence ou filière.', child: B2bTalentsContent());
    if (b2bIsPhone(context)) {
      return B2bPhoneShell(current: '188', title: 'Recherche de talents', subtitle: b2bCompanyName(ref), child: const B2bTalentsContent());
    }
    final canvas = <Widget>[
      gP(268, 134, 727.5, 48, GField(hint: 'Compétence, filière, nom…', size: 13.5, hintColor: Color(0xFF57545F), weight: 400, padL: 46, inter: true, onSubmitted: (v) { ref.read(talentQueryProvider.notifier).set(v); gOpen(context, '70'); })),
      gP(284.5, 148.5, 19, 19, const SizedBox.expand(), tap: () => gTab(context, '19')),
      gP(283.875, 147.875, 18.667, 18.667, gImg('assets/figma/v/50f467eb8a9b46.svg')),
      gP(294.721, 158.721, 9.404, 9.404, gImg('assets/figma/v/18d279137d73d9.svg')),
      gP(968.083, 148.667, 11.542, 6, gImg('assets/figma/v/e35f2f0eee5049.svg')),
      gP(959.375, 148.667, 11.542, 6, gImg('assets/figma/v/e35f2f0eee5049.svg')),
      gP(966.5, 155, 13.125, 6, gImg('assets/figma/v/3fa48fd4ed8834.svg')),
      gP(959.375, 155, 9.958, 6, gImg('assets/figma/v/22731c39f43211.svg')),
      gP(969.667, 161.333, 9.958, 6, gImg('assets/figma/v/22731c39f43211.svg')),
      gP(959.375, 161.333, 13.125, 6, gImg('assets/figma/v/3fa48fd4ed8834.svg')),
      gP(968.083, 147.083, 6, 9.167, gImg('assets/figma/v/3221f2f163c9f7.svg')),
      gP(963.333, 153.417, 6, 9.167, gImg('assets/figma/v/3221f2f163c9f7.svg')),
      gP(969.667, 159.75, 6, 9.167, gImg('assets/figma/v/3221f2f163c9f7.svg')),
      gP(1009.5, 134, 242.5, 50, GField(hint: '', initial: 'Enregistrer la recherche', size: 14.5, hintColor: Color(0xFF111015), weight: 600, padL: 49.75, inter: true)),
      gP(1033.667, 148.917, 20.167, 20.167, gImg('assets/figma/v/48fd286aff90cc.svg')),
      gP(1040.75, 156, 6, 8.833, gImg('assets/figma/v/9fc27387b9ffa1.svg')),
      gP(1040.75, 153.167, 6.007, 6, gImg('assets/figma/v/c499ab72bb5251.svg')),
      Positioned.fill(child: GChoiceGroup(chips: [GChip(268, 198, 55.6, 34, 'Tous', 12.5, 600), GChip(331.6, 198, 122.2, 34, 'Développement', 12.5, 500), GChip(461.8, 198, 70.4, 34, 'Design', 12.5, 500), GChip(540.2, 198, 107.4, 34, 'Audiovisuel', 12.5, 500), GChip(655.6, 198, 77.8, 34, 'Équipes', 12.5, 500), GChip(741.4, 198, 107.4, 34, 'Disponibles', 12.5, 500)], selected: 0, selFill: Color(0xFF111015), unselFill: Color(0xFFF2EFF6), selText: Color(0xFFFFFFFF), unselText: Color(0xFF57545F), radius: 17, inter: true)),
      gP(272, 250, 229, 165.9, gBox(image: 'assets/figma/img/182e32fd66d212ef3f18ac6a5a7fb09c404b45a7.png', fit: BoxFit.cover, radii: [24, 24, 24, 24])),
      gP(468, 257, 26, 26, gBox(color: Color(0xFFFFFFFF), oval: true)),
      gP(472.167, 261.75, 17.667, 16.5, gImg('assets/figma/v/3a9ae4331031d0.svg')),
      gP(466, 255, 30, 30, GHeart()),
      gP(280, 423.9, 94, 15, gText(gSelf(ref, 'Mariam Essono'), 12.5, Color(0xFF111015), weight: 700, inter: true)),
      gP(280, 441.9, 111, 15, gText('Génie informatique', 12, Color(0xFF111015), weight: 600, inter: true)),
      gP(280, 458.9, 70, 13, gText('React, Python', 10.5, Color(0xFF6D4AFF), inter: true)),
      gP(521, 250, 229, 165.9, gBox(image: 'assets/figma/img/ebf23a969ca7b1083d1dcab994c4899c0b4db38b.png', fit: BoxFit.cover, radii: [24, 24, 24, 24])),
      gP(717, 257, 26, 26, gBox(color: Color(0xFFFFFFFF), oval: true)),
      gP(721.167, 261.75, 17.667, 16.5, gImg('assets/figma/v/3a9ae4331031d0.svg')),
      gP(715, 255, 30, 30, GHeart()),
      gP(529, 423.9, 85, 15, gText(gm('Aminata Bello', ''), 12.5, Color(0xFF111015), weight: 700, inter: true), show: demoContent),
      gP(529, 441.9, 26, 15, gText('MMI', 12, Color(0xFF111015), weight: 600, inter: true)),
      gP(529, 458.9, 80, 13, gText('UI/UX, Branding', 10.5, Color(0xFF6D4AFF), inter: true)),
      gP(770, 250, 229, 165.9, gBox(image: 'assets/figma/img/c15478a4e0a5cc1be462d8179ed1a24390853242.png', fit: BoxFit.cover, radii: [24, 24, 24, 24])),
      gP(966, 257, 26, 26, gBox(color: Color(0xFFFFFFFF), oval: true)),
      gP(970.167, 261.75, 17.667, 16.5, gImg('assets/figma/v/3a9ae4331031d0.svg')),
      gP(964, 255, 30, 30, GHeart()),
      gP(778, 423.9, 94, 15, gText(gm('Brice Ndoumbe', ''), 12.5, Color(0xFF111015), weight: 700, inter: true), show: demoContent),
      gP(778, 441.9, 74, 15, gText('Électronique', 12, Color(0xFF111015), weight: 600, inter: true)),
      gP(778, 458.9, 57, 13, gText('IoT, Drones', 10.5, Color(0xFF6D4AFF), inter: true)),
      gP(1019, 250, 229, 165.9, gBox(image: 'assets/figma/img/8d2db59994dcfe0c5b9851845e0b9f6aec49d36d.png', fit: BoxFit.cover, radii: [24, 24, 24, 24])),
      gP(1215, 257, 26, 26, gBox(color: Color(0xFFFFFFFF), oval: true)),
      gP(1219.167, 261.75, 17.667, 16.5, gImg('assets/figma/v/3a9ae4331031d0.svg')),
      gP(1213, 255, 30, 30, GHeart()),
      gP(1027, 423.9, 89, 15, gText(gm('Kouassi Tagne', ''), 12.5, Color(0xFF111015), weight: 700, inter: true), show: demoContent),
      gP(1027, 441.9, 68, 15, gText('Audiovisuel', 12, Color(0xFF111015), weight: 600, inter: true)),
      gP(1027, 458.9, 78, 13, gText('Montage, vidéo', 10.5, Color(0xFF6D4AFF), inter: true)),
      gP(0, 0, 1280, 56, gBox(color: Color(0xFFFFFFFF))),
      gP(20, 10, 36, 34, gBox(image: 'assets/figma/img/2e8548b8fa2eb7935169a49b6595e1aa760c7c62.png', fit: BoxFit.contain)),
      gP(62, 17, 107, 21, gText('Boutik-École', 17, Color(0xFF18181B), weight: 700, inter: true)),
      gP(240, 12, 330, 34, GField(hint: 'Rechercher données, rapports, produits…', size: 11.5, hintColor: Color(0xFF57545F), weight: 400, padL: 36, inter: true, onSubmitted: (v) { backofficeSearch(context, ref, v); })),
      gP(252.5, 21.5, 15, 15, const SizedBox.expand(), tap: () => gTab(context, '19')),
      gP(251.375, 20.375, 16, 16, gImg('assets/figma/v/3a82c8c513bd84.svg')),
      gP(259.938, 28.938, 8.687, 8.687, gImg('assets/figma/v/ee5ed5a7003f46.svg')),
      gP(940, 15, 28, 28, gBox(image: 'assets/figma/img/182e32fd66d212ef3f18ac6a5a7fb09c404b45a7.png', fit: BoxFit.cover, border: Color(0xFFFFFFFF), bw: 2, oval: true), show: demoContent),
      gP(960, 15, 28, 28, gBox(image: 'assets/figma/img/ebf23a969ca7b1083d1dcab994c4899c0b4db38b.png', fit: BoxFit.cover, border: Color(0xFFFFFFFF), bw: 2, oval: true), show: demoContent),
      gP(980, 15, 28, 28, gBox(image: 'assets/figma/img/c15478a4e0a5cc1be462d8179ed1a24390853242.png', fit: BoxFit.cover, border: Color(0xFFFFFFFF), bw: 2, oval: true), show: demoContent),
      gP(1026, 17, 24, 24, gBox(color: Color(0xFF111015), oval: true), show: demoContent),
      if (demoContent) Positioned.fill(child: GChoiceGroup(chips: [GChip(926.5, 10, 170, 36, '+3', 11, 500), GChip(1082, 10, 170, 36, 'Exporter', 12, 600)], selected: 1, selFill: Color(0xFF0B0B0D), unselFill: Color(0x00FFFFFF), selText: Color(0xFFFFFFFF), unselText: Color(0xFF57545F), radius: 18, inter: true)),
      gP(1214.125, 20.125, 15.75, 15.75, gImg('assets/figma/v/c7f198a8ce01e5.svg'), show: demoContent),
      gP(0, 56, 240, 834, gBox(color: Color(0xFFF1EFEC))),
      gP(20, 84, 42, 12, gText('Principal', 10, Color(0xFF716D65), weight: 500, inter: true)),
      gP(23.375, 106.375, 10.375, 10.375, gImg('assets/figma/v/46f5855326ca3f.svg')),
      gP(30.25, 106.375, 10.375, 10.375, gImg('assets/figma/v/46f5855326ca3f.svg')),
      gP(30.25, 113.25, 10.375, 10.375, gImg('assets/figma/v/46f5855326ca3f.svg')),
      gP(23.375, 113.25, 10.375, 10.375, gImg('assets/figma/v/46f5855326ca3f.svg')),
      gP(52, 107, 93, 15, gText('Tableau de bord', 12, Color(0xFF55524C), inter: true)),
      gP(24, 145.75, 16, 18.5, gImg('assets/figma/v/ff64e2b6a5eb10.svg')),
      gP(30.25, 145.75, 9.75, 9.75, gImg('assets/figma/v/3b2d5604a267d0.svg')),
      gP(52, 147, 89, 15, gText('Besoins publiés', 12, Color(0xFF55524C), inter: true)),
      gP(12, 178, 216, 34, gBox(color: Color(0xFFFFFFFF), shadows: [BoxShadow(color: Color(0x144D401A), offset: Offset(0, 2), blurRadius: 8, spreadRadius: 0)], radii: [10, 10, 10, 10])),
      gP(24.5, 187.5, 15, 15, const SizedBox.expand(), tap: () => gTab(context, '19')),
      gP(23.375, 186.375, 16, 16, gImg('assets/figma/v/3a82c8c513bd84.svg')),
      gP(31.938, 194.938, 8.687, 8.687, gImg('assets/figma/v/ee5ed5a7003f46.svg')),
      gP(52, 187, 123, 15, gText('Recherche de talents', 12, Color(0xFF111015), weight: 600, inter: true)),
      gP(22.75, 232, 18.5, 7.875, gImg('assets/figma/v/7200c2482969af.svg')),
      gP(22.75, 227, 18.5, 16, gImg('assets/figma/v/137742ca7afd1b.svg')),
      gP(52, 227, 71, 15, gText('Propositions', 12, Color(0xFF55524C), inter: true)),
      gP(20, 276, 37, 12, gText('Gestion', 10, Color(0xFF716D65), weight: 500, inter: true)),
      gP(24, 297.75, 16, 18.5, gImg('assets/figma/v/b8b641560aad30.svg')),
      gP(26.5, 301.5, 11, 11, gImg('assets/figma/v/f82584207e62a2.svg')),
      gP(29, 300.562, 6, 12.875, gImg('assets/figma/v/084a5a2da19358.svg')),
      gP(52, 299, 32, 15, gText('Devis', 12, Color(0xFF55524C), inter: true)),
      gP(22.75, 345.875, 14.75, 9.75, gImg('assets/figma/v/1782796e9e22c0.svg')),
      gP(24.625, 338.375, 11, 11, gImg('assets/figma/v/3bae74da037db6.svg')),
      gP(33.375, 345.956, 7.875, 9.669, gImg('assets/figma/v/7b2b9c968238b1.svg')),
      gP(31.5, 338.456, 7.88, 10.844, gImg('assets/figma/v/7d1afd23f298a1.svg')),
      gP(52, 339, 82, 15, gText('Collaborations', 12, Color(0xFF55524C), inter: true)),
      gP(22.75, 379, 8.5, 9.125, gImg('assets/figma/v/503a69516ca4d8.svg')),
      gP(32.75, 379, 8.5, 9.125, gImg('assets/figma/v/dc81bfdeec4c62.svg')),
      gP(24, 390.25, 16, 6, gImg('assets/figma/v/2993ac4df31426.svg')),
      gP(25.25, 377.75, 13.5, 14.125, gImg('assets/figma/v/3f9d72106d9de9.svg')),
      gP(52, 379, 114, 15, gText('Hackathons et défis', 12, Color(0xFF55524C), inter: true)),
      gP(22.75, 420.875, 18.5, 14.75, gImg('assets/figma/v/95b3663071ee25.svg')),
      gP(26.5, 418.375, 11, 17.25, gImg('assets/figma/v/4aa62e9dd5b95e.svg')),
      gP(52, 419, 73, 15, gText('Recrutement', 12, Color(0xFF55524C), inter: true)),
      gP(12, 814, 216, 56, gBox(color: Color(0xFFFFFFFF), radii: [14, 14, 14, 14])),
      gP(22, 824, 36, 36, gBox(image: 'assets/figma/img/d902a4aabb7fd7d1d301a3bebd0f8ff54ecefb47.png', fit: BoxFit.cover, oval: true)),
      gP(66, 827, 91, 14, Consumer(builder: (context, ref, _) { final a = ref.watch(profileAccountProvider); return gText(demoContent ? 'Mme Nguimfack' : a.name, 11.5, Color(0xFF111015), weight: 600, inter: true); })),
      gP(66, 844, 82, 11, Consumer(builder: (context, ref, _) { final a = ref.watch(profileAccountProvider); return gText(demoContent ? 'Orange Cameroun' : a.name, 9.5, Color(0xFF57545F), inter: true); })),
      gP(268, 76, 388, 29, gText('Recherche de talents et d’équipes', 24, Color(0xFF18181B), weight: 500, inter: true)),
      gP(268, 110, 226, 15, gText('Vue d’ensemble · mise à jour aujourd’hui', 12, Color(0xFF6D6A64), inter: true)),
      gP(954, 78, 110, 34, gBox(color: Color(0xFFFFFFFF), border: Color(0xFFE6E3DE), bw: 1, radii: [17, 17, 17, 17])),
      gP(967.125, 87.125, 15.75, 15.75, gImg('assets/figma/v/e1d0d9c2726ec6.svg')),
      gP(992, 87, 56, 14, gText('Actualiser', 11.5, Color(0xFF111015), weight: 500, inter: true)),
      gP(1080, 78, 160, 34, gBox(color: Color(0xFFFFFFFF), border: Color(0xFFE6E3DE), bw: 1, radii: [17, 17, 17, 17])),
      gP(1093.667, 88.75, 14.667, 12.5, gImg('assets/figma/v/54d63e10c1f201.svg')),
      gP(1099.083, 87.667, 8.167, 8.167, gImg('assets/figma/v/aa6a66611de441.svg')),
      gP(1095.833, 90.917, 8.167, 8.167, gImg('assets/figma/v/aa6a66611de441.svg')),
      gP(1100.167, 94.167, 8.167, 8.167, gImg('assets/figma/v/aa6a66611de441.svg')),
      gP(1118, 87, 111, 14, gText('Personnaliser la vue', 11.5, Color(0xFF111015), weight: 500, inter: true)),
      gTap(954, 78, 110, 34, () { b2bRefresh(context, ref); }), // « Actualiser » relit réellement besoins, propositions et devis
      gTap(1080, 78, 160, 34, () { uiCustomizeView(context); }), // audit 01/11 : « Personnaliser la vue » n'avait aucun effet
    ];
    // Production : plus de talents inventés, de cœurs locaux ni de filtres sans effet : champ de recherche actif et recherche réelle.
    return GScreen(w: 1280, h: 890, radius: 16, color: Color(0xFFF7F5FB), children: demoContent ? canvas : [
      ...b2bProdCanvas(canvas, content: Rect.fromLTWH(250, 126, 1030, 764), sideWidth: 240, drop: [Rect.fromLTWH(930, 0, 140, 56), Rect.fromLTWH(1075, 70, 205, 50), Rect.fromLTWH(260, 106, 420, 24), Rect.fromLTWH(60, 820, 170, 40)]),
      gP(268, 110, 500, 15, gText('Recherchez des profils étudiants par compétence ou filière.', 12, Color(0xFF6D6A64), inter: true)),
      ...b2bSideTaps(context, 240, [(107, '187'), (147, '99'), (187, '188'), (227, '189'), (299, '190'), (339, '98'), (379, '96'), (419, '97')]),
      b2bSideUser(66, 827),
      b2bWide(268, 134, 984, 740, const B2bTalentsContent()),
    ]);
  }
}

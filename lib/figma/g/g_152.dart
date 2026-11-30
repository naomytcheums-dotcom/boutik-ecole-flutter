// GÉNÉRÉ par tool/figma_export/convert.py — écran 152 (nœud Figma 60:117). Ne pas éditer à la main.
// ignore_for_file: camel_case_types, prefer_is_empty, prefer_interpolation_to_compose_strings, unnecessary_string_interpolations, unused_import, prefer_const_constructors, prefer_const_literals_to_create_immutables
import '../live/desktop_pages.dart' show wideLayout;
import '../live/desktop_rest.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../gen.dart';
import '../nav.dart';
import '../live/store.dart';
import '../live/opportunites.dart';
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
import '../live/l8_opportunites.dart';
import '../../data/repositories/repositories.dart' show cartProvider;

class G_152 extends ConsumerWidget {
  const G_152({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (wideLayout(context)) return const WideRecommended();
    return GScreen(w: 390, h: 844, radius: 34, bg: LinearGradient(begin: Alignment(0, -1), end: Alignment(0, 1), colors: [Color(0xFFF4EFE6), Color(0xFFEEE8F3), Color(0xFFF7E6D6)], stops: [0, 0.5, 1]), children: [
      gP(200, 128.52, 300, 300, gBox(color: Color(0x8CCDB2F2), layerBlur: 120, oval: true), fx: 'halo'),
      gP(-110, 575.84, 300, 300, gBox(color: Color(0x80FFC38A), layerBlur: 120, oval: true), fx: 'halo'),
      gP(30, 14, 30, 18, gText('9:41', 14.5, Color(0xFF111015), weight: 700)),
      gP(281, 27, 9, 11, gImg('assets/figma/v/b121442ee3614d.svg')),
      gP(286, 24, 9, 14, gImg('assets/figma/v/c57de3594f8754.svg')),
      gP(291, 21, 9, 17, gImg('assets/figma/v/a1b9d0cbd609c8.svg')),
      gP(296, 18, 9, 20, gImg('assets/figma/v/5b8887c3459f31.svg')),
      gP(307, 19.941, 20, 12.259, gImg('assets/figma/v/560b90a7edf47b.svg')),
      gP(312.4, 27.8, 9.2, 9.2, gImg('assets/figma/v/415c542d2adf04.svg')),
      gP(331.5, 19.5, 28, 17, gImg('assets/figma/v/6a818f3296df50.svg')),
      gP(333.5, 21.5, 22, 13, gImg('assets/figma/v/270d9e714b8cbf.svg')),
      gP(355, 23, 8, 10, gImg('assets/figma/v/6ed615efa73f1c.svg')),
      gP(31, 71, 22, 22, const SizedBox.expand(), tap: () => gBack(context)),
      gP(21.98, 61.98, 40, 40, const GGlassCircle()),
      gP(32.583, 72.583, 12.417, 18.833, gImg('assets/figma/v/65dc27d13237d5.svg')),
      gP(32.583, 79, 18.833, 6, gImg('assets/figma/v/cfefc4b0da4201.svg')),
      gP(76, 70, 201, 25, gText(demoContent ? 'Kéla te recommande' : 'Offres pour vous', 20, Color(0xFF111015), weight: 700)),
      gP(350.833, 71.667, 12.417, 6, gImg('assets/figma/v/03a765f5fab6c0.svg'), show: demoContent),
      gP(340.75, 71.667, 12.417, 6, gImg('assets/figma/v/03a765f5fab6c0.svg'), show: demoContent),
      gP(349, 79, 14.25, 6, gImg('assets/figma/v/658b7de571167d.svg'), show: demoContent),
      gP(340.75, 79, 10.583, 6, gImg('assets/figma/v/fc9bd872b877c1.svg'), show: demoContent),
      gP(352.667, 86.333, 10.583, 6, gImg('assets/figma/v/fc9bd872b877c1.svg'), show: demoContent),
      gP(340.75, 86.333, 14.25, 6, gImg('assets/figma/v/658b7de571167d.svg'), show: demoContent),
      gP(350.833, 69.833, 6, 9.667, gImg('assets/figma/v/c267f7a32a398f.svg'), show: demoContent),
      gP(345.333, 77.167, 6, 9.667, gImg('assets/figma/v/c267f7a32a398f.svg'), show: demoContent),
      gP(352.667, 84.5, 6, 9.667, gImg('assets/figma/v/c267f7a32a398f.svg'), show: demoContent),
      gP(24, 120, 342, 92, gBox(gradient: LinearGradient(begin: Alignment(-1.24, -0.68), end: Alignment(0.36, 0.52), colors: [Color(0xFFE3EEFC), Color(0xFFEDE6FB)], stops: [0, 1]), border: Color(0xFFFFFFFF), bw: 1.5, shadows: [BoxShadow(color: Color(0x14403366), offset: Offset(0, 6), blurRadius: 18, spreadRadius: 0)], radii: [28, 28, 28, 28]), show: demoContent),
      gP(102, 160, 249, 51, gText('Kéla a choisi ces offres selon vos compétences, votre filière et votre activité. Vous gardez la main.', 11, Color(0xFF4A4854), lh: 17, wrap: true), show: demoContent),
      if (demoContent) Positioned.fill(child: GChoiceGroup(chips: [GChip(24, 226, 55.6, 34, 'Tout', 12.5, 600), GChip(87.6, 226, 70.4, 34, 'Stages', 12.5, 500), GChip(166, 226, 77.8, 34, 'Projets', 12.5, 500), GChip(251.8, 226, 63, 34, 'Défis', 12.5, 500)], selected: 0, selFill: Color(0xFF111015), unselFill: Color(0xFFF2EFF6), selText: Color(0xFFFFFFFF), unselText: Color(0xFF57545F), radius: 17)),
      gP(36, 287, 40, 40, gBox(color: Color(0xFFF1EEFB), radii: [13, 13, 13, 13]), show: demoContent),
      gP(44.667, 299.833, 22.667, 17.667, gImg('assets/figma/v/0b1915710c6b88.svg'), show: demoContent),
      gP(49.667, 296.5, 12.667, 21, gImg('assets/figma/v/baf18a4f525e16.svg'), show: demoContent),
      gP(88, 286, 157, 17, gText(gm('Stage développeur web', ''), 13.5, Color(0xFF111015), weight: 600), show: demoContent),
      gP(88, 308, 185, 14, gText(gm('Orange Cameroun · React, Python', ''), 11.5, Color(0xFF57545F)), show: demoContent),
      gP(306.4, 296, 45.6, 22, gBox(color: Color(0xFFDDF5EC), radii: [11, 11, 11, 11]), show: demoContent),
      gP(315.7, 300, 27, 14, gText(demoContent ? '92 %' : '', 11, Color(0xFF0F7A52), weight: 600, align: TextAlign.center), show: demoContent),
      gP(88, 340, 266, 1, gBox(color: Color(0xFFF2EFF6)), show: demoContent),
      gP(36, 353, 40, 40, gBox(color: Color(0xFFF1EEFB), radii: [13, 13, 13, 13]), show: demoContent),
      gP(44.667, 361.667, 22.667, 14.333, gImg('assets/figma/v/8c9c6b229b6232.svg'), show: demoContent),
      gP(44.667, 374.167, 22.667, 10.167, gImg('assets/figma/v/9870aa4d1427a0.svg'), show: demoContent),
      gP(44.667, 370, 22.667, 10.167, gImg('assets/figma/v/9870aa4d1427a0.svg'), show: demoContent),
      gP(88, 352, 197, 17, gText(gm('Projet : application de covoit…', ''), 13.5, Color(0xFF111015), weight: 600), show: demoContent),
      gP(88, 374, 204, 14, gText(gm('Équipe de 5 · Recherche développeur', ''), 11.5, Color(0xFF57545F)), show: demoContent),
      gP(306.4, 362, 45.6, 22, gBox(color: Color(0xFFDDF5EC), radii: [11, 11, 11, 11]), show: demoContent),
      gP(315.2, 366, 28, 14, gText(demoContent ? '88 %' : '', 11, Color(0xFF0F7A52), weight: 600, align: TextAlign.center), show: demoContent),
      gP(88, 406, 266, 1, gBox(color: Color(0xFFF2EFF6)), show: demoContent),
      gP(36, 419, 40, 40, gBox(color: Color(0xFFF1EEFB), radii: [13, 13, 13, 13]), show: demoContent),
      gP(48, 427.667, 16, 16, gImg('assets/figma/v/f44e883cdba29a.svg'), show: demoContent),
      gP(50.5, 441, 11, 6, gImg('assets/figma/v/c4124addb3c439.svg'), show: demoContent),
      gP(51.333, 444.333, 9.333, 6, gImg('assets/figma/v/df31b3079c9886.svg'), show: demoContent),
      gP(88, 418, 195, 17, gText(gm('Défi : application de paiement', ''), 13.5, Color(0xFF111015), weight: 600), show: demoContent),
      gP(88, 440, 106, 14, gText(demoContent ? '12 équipes inscrites' : '', 11.5, Color(0xFF57545F)), show: demoContent),
      gP(306.4, 428, 45.6, 22, gBox(color: Color(0xFFDDF5EC), radii: [11, 11, 11, 11]), show: demoContent),
      gP(316.7, 432, 25, 14, gText(demoContent ? '81 %' : '', 11, Color(0xFF0F7A52), weight: 600, align: TextAlign.center), show: demoContent),
      gP(88, 472, 266, 1, gBox(color: Color(0xFFF2EFF6)), show: demoContent),
      gP(36, 485, 40, 40, gBox(color: Color(0xFFF1EEFB), radii: [13, 13, 13, 13]), show: demoContent),
      gP(44.667, 497.833, 22.667, 17.667, gImg('assets/figma/v/0b1915710c6b88.svg'), show: demoContent),
      gP(49.667, 494.5, 12.667, 21, gImg('assets/figma/v/baf18a4f525e16.svg'), show: demoContent),
      gP(88, 484, 125, 17, gText('Assistant graphiste', 13.5, Color(0xFF111015), weight: 600), show: demoContent),
      gP(88, 506, 121, 14, gText(gm('Studio Kreatif · Douala', ''), 11.5, Color(0xFF57545F)), show: demoContent),
      gP(306.4, 494, 45.6, 22, gBox(color: Color(0xFFEEE9FF), radii: [11, 11, 11, 11]), show: demoContent),
      gP(315.7, 498, 27, 14, gText(demoContent ? '64 %' : '', 11, Color(0xFF8F5400), weight: 600, align: TextAlign.center), show: demoContent),
      gP(88, 538, 266, 1, gBox(color: Color(0xFFF2EFF6)), show: demoContent),
      gP(36, 551, 40, 40, gBox(color: Color(0xFFF1EEFB), radii: [13, 13, 13, 13]), show: demoContent),
      gP(44.667, 561.333, 9.333, 10.167, gImg('assets/figma/v/ff038cff524fea.svg'), show: demoContent),
      gP(58, 561.333, 9.333, 10.167, gImg('assets/figma/v/6d7d6e6c277316.svg'), show: demoContent),
      gP(46.333, 576.333, 19.333, 6, gImg('assets/figma/v/3035c903f4ca6a.svg'), show: demoContent),
      gP(48, 559.667, 16, 16.833, gImg('assets/figma/v/ddb12173c17b9f.svg'), show: demoContent),
      gP(88, 550, 162, 17, gText(gm('Hackathon IoT et énergie', ''), 13.5, Color(0xFF111015), weight: 600), show: demoContent),
      gP(88, 572, 79, 14, gText(gm('Yaoundé · 48 h', ''), 11.5, Color(0xFF57545F)), show: demoContent),
      gP(306.4, 560, 45.6, 22, gBox(color: Color(0xFFEEE9FF), radii: [11, 11, 11, 11]), show: demoContent),
      gP(315.7, 564, 27, 14, gText(demoContent ? '58 %' : '', 11, Color(0xFF8F5400), weight: 600, align: TextAlign.center), show: demoContent),
      gP(125, 845, 140, 5, gBox(color: Color(0xFF111015), radii: [3, 3, 3, 3])),
      gP(22, 769, 346, 64, gBox(color: Color(0x6BFFFFFF), border: Color(0xFFFFFFFF), bw: 1.5, shadows: [BoxShadow(color: Color(0x29403366), offset: Offset(0, 10), blurRadius: 24, spreadRadius: 0)], backBlur: 26, radii: [32, 32, 32, 32])),
      gP(47.5, 790.5, 21, 21, const SizedBox.expand(), tap: () => gTab(context, '19')),
      gP(47.125, 790.125, 20, 20, gImg('assets/figma/v/96285515fb0e14.svg')),
      gP(59.113, 802.113, 9.762, 9.762, gImg('assets/figma/v/524f40fa464a05.svg')),
      gP(113.5, 790.5, 21, 21, const SizedBox.expand(), tap: () => gTab(context, '52')),
      gP(112.25, 790.118, 22.632, 22.632, gImg('assets/figma/v/5610544a74c77c.svg')),
      gP(255.5, 790.5, 21, 21, const SizedBox.expand(), tap: () => gTab(context, '230')),
      gP(260.375, 789.25, 11.25, 16.5, gImg('assets/figma/v/3adad339ddf7e4.svg')),
      gP(256.875, 796.25, 18.25, 13, gImg('assets/figma/v/9c6e9349b8c3b4.svg')),
      gP(263, 803.25, 6, 9.5, gImg('assets/figma/v/c403dd00a5d407.svg')),
      gP(321.5, 790.5, 21, 21, const SizedBox.expand(), tap: () => gTab(context, '10')),
      gP(324.625, 790.125, 14.75, 14.75, gImg('assets/figma/v/c6a28fb600186c.svg')),
      gP(322, 798.875, 20, 13, gImg('assets/figma/v/de7faa24b27dad.svg')),
      gP(169, 775, 52, 52, gBox(gradient: RadialGradient(center: Alignment(0, 0), radius: 0.5, colors: [Color(0xFF2A2D36), Color(0xFF0E0F14)], stops: [0, 1]), border: Color(0xFFFF8A3D), bw: 2.5, shadows: [BoxShadow(color: Color(0x59FF8A3D), offset: Offset(-2, 2), blurRadius: 10, spreadRadius: 0), BoxShadow(color: Color(0x594F8CFF), offset: Offset(2, -1), blurRadius: 10, spreadRadius: 0)], oval: true), tap: () => gTab(context, '03')),
      gP(184, 790, 22, 22, const SizedBox.expand(), tap: () => gTab(context, '03')),
      gP(183.75, 788.852, 22.5, 23.398, gImg('assets/figma/v/af3cc156833fdf.svg')),
      gP(38, 140, 52, 52, gBox(image: 'assets/figma/img/182e32fd66d212ef3f18ac6a5a7fb09c404b45a7.png', fit: BoxFit.cover, border: Color(0xFFFFFFFF), bw: 2, oval: true), show: demoContent),
      gP(102, 138, 139, 16, gText('Kéla · ton assistante IA', 13, Color(0xFF111015), weight: 600), show: demoContent),
      gP(82, 182, 9, 9, gBox(color: Color(0xFF3DDC84), border: Color(0xFFFFFFFF), bw: 2, oval: true), show: demoContent),
      if (!demoContent) gP(24, 112, 342, 640, const RecommendedOpportunities(width: 342, height: 640)),
    ]);
  }
}

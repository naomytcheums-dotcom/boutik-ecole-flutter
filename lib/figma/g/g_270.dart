// GÉNÉRÉ par tool/figma_export/convert.py — écran 270 (nœud Figma 190:928). Ne pas éditer à la main.
// ignore_for_file: camel_case_types, prefer_is_empty, prefer_interpolation_to_compose_strings, unnecessary_string_interpolations, unused_import, prefer_const_constructors, prefer_const_literals_to_create_immutables
import '../live/desktop_pages.dart' show wideLayout;
import '../live/desktop_rest.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../gen.dart';
import '../nav.dart';
import '../live/store.dart';
import '../live/impact.dart';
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

class G_270 extends ConsumerWidget {
  const G_270({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (wideLayout(context)) return const WideShowroom();
    return GScreen(w: 390, h: 900, radius: 46, bg: LinearGradient(begin: Alignment(0, -1), end: Alignment(0, 1), colors: [Color(0xFFF7F5FB), Color(0xFFEEE8F3), Color(0xFFF7E6D6)], stops: [0, 0.5, 1]), children: [
      gP(30, 14, 28, 18, gText('9:41', 14, Color(0xFF111015), weight: 600)),
      gP(140, 10, 110, 30, gBox(color: Color(0xFF000000), radii: [15, 15, 15, 15])),
      gP(24, 70, 225, 30, gText('Showroom national', 24, Color(0xFF111015), weight: 600)),
      gP(24, 104, 300, 15, gText(demoContent ? 'Les projets des établissements du réseau' : 'Les créations des autres établissements du réseau', 12, Color(0xFF57545F))),
      Positioned.fill(child: GChoiceGroup(chips: [GChip(24, 136, 62, 34, 'Tous', 12, 500), GChip(94, 136, 78, 34, 'Douala', 12, 400), GChip(180, 136, 94, 34, 'Bandjoun', 12, 400), GChip(282, 136, 110, 34, 'Ngaoundéré', 12, 400)], selected: ref.read(showroomCityProvider), onChanged: (i) => ref.read(showroomCityProvider.notifier).set(i), selFill: Color(0xFF111015), unselFill: Color(0xFFFFFFFF), selText: Color(0xFFFFFFFF), unselText: Color(0xFF111015), radius: 17)),
      gP(24, 190, 166, 150, gBox(image: 'assets/figma/img/3772da6500f3556774cbcb6de8b57dfe17455f32.png', fit: BoxFit.cover, radii: [28, 28, 28, 28]), show: demoContent),
      gP(28, 348, 135, 16, gText(gm('Lampe en bois recyclé', ''), 12.5, Color(0xFF111015), weight: 600), show: demoContent),
      gP(28, 368, 91, 13, gText(gm('IUT de Douala · GC', ''), 10.5, Color(0xFF57545F)), show: demoContent),
      gP(200, 190, 166, 150, gBox(image: 'assets/figma/img/d5a96228e65dc2920e40cfac9b1205c2faee3caf.png', fit: BoxFit.cover, radii: [28, 28, 28, 28]), show: demoContent),
      gP(204, 348, 114, 16, gText(gm('Kit solaire portable', ''), 12.5, Color(0xFF111015), weight: 600), show: demoContent),
      gP(204, 368, 108, 13, gText(gm('IUT de Bandjoun · ENR', ''), 10.5, Color(0xFF57545F)), show: demoContent),
      gP(24, 414, 166, 150, gBox(image: 'assets/figma/img/768cf16e6d8103ad4296d6cc0fdf1af309f03817.png', fit: BoxFit.cover, radii: [28, 28, 28, 28]), show: demoContent),
      gP(28, 572, 71, 16, gText('Suivi clients', 12.5, Color(0xFF111015), weight: 600), show: demoContent),
      gP(28, 592, 86, 13, gText(gm('IUT de Douala · GI', ''), 10.5, Color(0xFF57545F)), show: demoContent),
      gP(200, 414, 166, 150, gBox(image: 'assets/figma/img/4ca68f79023605aecb4f83724629d508e921e885.png', fit: BoxFit.cover, radii: [28, 28, 28, 28]), show: demoContent),
      gP(204, 572, 79, 16, gText(gm('Jus de bissap', ''), 12.5, Color(0xFF111015), weight: 600), show: demoContent),
      gP(204, 592, 121, 13, gText(gm('IUT de Ngaoundéré · BTA', ''), 10.5, Color(0xFF57545F)), show: demoContent),
      gP(24, 638, 166, 150, gBox(image: 'assets/figma/img/1574e42a325d3a4ac509841e7a5eb5a285a3d991.png', fit: BoxFit.cover, radii: [28, 28, 28, 28]), show: demoContent),
      gP(28, 796, 91, 16, gText(gm('Identité Mbella', ''), 12.5, Color(0xFF111015), weight: 600), show: demoContent),
      gP(28, 816, 95, 13, gText(gm('IUT de Douala · MMI', ''), 10.5, Color(0xFF57545F)), show: demoContent),
      gP(200, 638, 166, 150, gBox(image: 'assets/figma/img/4b7b6cea2f4622846841cd8342842e81fa1ed891.png', fit: BoxFit.cover, radii: [28, 28, 28, 28]), show: demoContent),
      gP(204, 796, 88, 16, gText(gm('Pont miniature', ''), 12.5, Color(0xFF111015), weight: 600), show: demoContent),
      gP(204, 816, 104, 13, gText(gm('IUT de Bandjoun · GC', ''), 10.5, Color(0xFF57545F)), show: demoContent),
      if (!demoContent) gP(24, 150, 342, 640, const OtherInstitutionsGrid(width: 342, height: 640, showroom: true)),
    ]);
  }
}

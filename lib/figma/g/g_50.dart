// GÉNÉRÉ par tool/figma_export/convert.py — écran 50 (nœud Figma 36:464). Ne pas éditer à la main.
// ignore_for_file: camel_case_types, prefer_is_empty, prefer_interpolation_to_compose_strings, unnecessary_string_interpolations, unused_import, prefer_const_constructors, prefer_const_literals_to_create_immutables
import '../live/desktop_pages.dart' show wideLayout;
import '../live/desktop_more.dart';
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
import '../live/notifs.dart';
import '../../data/repositories/repositories.dart' show cartProvider;

class G_50 extends ConsumerWidget {
  const G_50({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (wideLayout(context)) return const WideNotifications();
    return GScreen(w: 390, h: 844, radius: 34, bg: LinearGradient(begin: Alignment(0, -1), end: Alignment(0, 1), colors: [Color(0xFFF7F5FB), Color(0xFFEEE8F3), Color(0xFFF7E6D6)], stops: [0, 0.5, 1]), children: [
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
      gP(76, 70, 132, 26, gText('Notifications', 21, Color(0xFF111015), weight: 700)),
      gP(346.25, 76.25, 11.5, 11.5, gImg('assets/figma/v/dd7f4ecaa9b199.svg')),
      gP(339.833, 69.833, 24.333, 24.333, gImg('assets/figma/v/e60784a24bd7e3.svg')),
      Positioned.fill(child: GChoiceGroup(onChanged: (i) => ref.read(notifFilterProvider.notifier).set(i), chips: [GChip(24, 120, 70.4, 34, 'Toutes', 12.5, 600), GChip(102.4, 120, 92.6, 34, 'Commandes', 12.5, 500), GChip(203, 120, 85.2, 34, 'Messages', 12.5, 500), GChip(296.2, 120, 70, 34, 'Autres', 12.5, 500)], selected: ref.watch(notifFilterProvider), selFill: Color(0xFF111015), unselFill: Color(0xFFF2EFF6), selText: Color(0xFFFFFFFF), unselText: Color(0xFF57545F), radius: 17)),
      notificationsPanel(),
      markAllReadLink(),
      gTap(332, 62, 36, 36, () => gOpen(context, '56')),
      gP(24, 168, 85, 19, gText('Aujourd’hui', 15, Color(0xFF111015), weight: 700), show: demoContent),
      gP(305, 170, 45, 15, gText('Tout lire', 12, Color(0xFF6D4AFF), weight: 500, align: TextAlign.right), show: demoContent),
      gP(352.5, 175, 13, 6, gImg('assets/figma/v/4159f10924eea0.svg'), show: demoContent),
      gP(356, 171.5, 9.5, 13, gImg('assets/figma/v/a365eb17b7a19f.svg'), show: demoContent),
      gP(36, 219, 40, 40, gBox(color: Color(0xFFF1EEFB), radii: [13, 13, 13, 13]), show: demoContent),
      gP(44.667, 229.333, 16, 17.667, gImg('assets/figma/v/4832049c28e839.svg'), show: demoContent),
      gP(50.5, 241, 11, 6, gImg('assets/figma/v/f40c5534a6fd70.svg'), show: demoContent),
      gP(54.667, 232.667, 12.667, 14.333, gImg('assets/figma/v/ffe0117573cb5a.svg'), show: demoContent),
      gP(55.5, 239.333, 9.333, 9.333, gImg('assets/figma/v/87052a066968e5.svg'), show: demoContent),
      gP(47.167, 239.333, 9.333, 9.333, gImg('assets/figma/v/87052a066968e5.svg'), show: demoContent),
      gP(88, 218, 141, 17, gText('Commande expédiée', 13.5, Color(0xFF111015), weight: 600), show: demoContent),
      gP(88, 240, 197, 14, gText(gm('#BE-2026-0142 est en route · 10:24', ''), 11.5, Color(0xFF57545F)), show: demoContent),
      gP(287.2, 228, 64.8, 22, gBox(color: Color(0xFFEFEBFA), radii: [11, 11, 11, 11]), show: demoContent),
      gP(295.6, 232, 48, 14, gText('Nouveau', 11, Color(0xFF6D4AFF), weight: 600, align: TextAlign.center), show: demoContent),
      gP(88, 272, 266, 1, gBox(color: Color(0xFFF2EFF6)), show: demoContent),
      gP(36, 285, 40, 40, gBox(color: Color(0xFFF1EEFB), radii: [13, 13, 13, 13]), show: demoContent),
      gP(46, 295, 20, 20, const SizedBox.expand(), tap: () => gTab(context, '53'), show: demoContent),
      gP(44.667, 294.493, 21.84, 21.84, gImg('assets/figma/v/c011934b9b1395.svg'), show: demoContent),
      gP(88, 284, 193, 17, gText(gm('Nouveau message de Yannick', ''), 13.5, Color(0xFF111015), weight: 600), show: demoContent),
      gP(88, 306, 178, 14, gText(gm('La lampe est prête pour le retrai…', ''), 11.5, Color(0xFF57545F)), show: demoContent),
      gP(287.2, 294, 64.8, 22, gBox(color: Color(0xFFEFEBFA), radii: [11, 11, 11, 11]), show: demoContent),
      gP(295.6, 298, 48, 14, gText('Nouveau', 11, Color(0xFF6D4AFF), weight: 600, align: TextAlign.center), show: demoContent),
      gP(88, 338, 266, 1, gBox(color: Color(0xFFF2EFF6)), show: demoContent),
      gP(36, 351, 40, 40, gBox(color: Color(0xFFF1EEFB), radii: [13, 13, 13, 13]), show: demoContent),
      gP(44.667, 359.667, 22.663, 22.663, gImg('assets/figma/v/813726b6d6804b.svg'), show: demoContent),
      gP(48.417, 363.417, 7.667, 7.667, gImg('assets/figma/v/2311d82165ae89.svg'), show: demoContent),
      gP(88, 350, 178, 17, gText('Nouveauté dans vos favoris', 13.5, Color(0xFF111015), weight: 600), show: demoContent),
      gP(88, 372, 187, 14, gText(gm('Support téléphone en bois · 08:40', ''), 11.5, Color(0xFF57545F)), show: demoContent),
      gP(336.75, 363.5, 10.5, 15, gImg('assets/figma/v/b8b27a74d41268.svg'), show: demoContent),
      gP(24, 418, 55, 19, gText('Plus tôt', 15, Color(0xFF111015), weight: 700), show: demoContent),
      gP(36, 469, 40, 40, gBox(color: Color(0xFFF1EEFB), radii: [13, 13, 13, 13]), show: demoContent),
      gP(44.667, 477.667, 22.667, 21.85, gImg('assets/figma/v/b091f911f7c021.svg'), show: demoContent),
      gP(88, 468, 93, 17, gText('Laissez un avis', 13.5, Color(0xFF111015), weight: 600), show: demoContent),
      gP(88, 490, 230, 14, gText('Comment s’est passée votre commande ?', 11.5, Color(0xFF57545F)), show: demoContent),
      gP(336.75, 481.5, 10.5, 15, gImg('assets/figma/v/b8b27a74d41268.svg'), show: demoContent),
      gP(88, 522, 266, 1, gBox(color: Color(0xFFF2EFF6)), show: demoContent),
      gP(36, 535, 40, 40, gBox(color: Color(0xFFF1EEFB), radii: [13, 13, 13, 13]), show: demoContent),
      gP(44.667, 543.667, 22.667, 22.667, gImg('assets/figma/v/fea5b000abca5c.svg'), show: demoContent),
      gP(53, 552, 6, 9.333, gImg('assets/figma/v/168c15d5e7cb66.svg'), show: demoContent),
      gP(53, 548.667, 6.008, 6, gImg('assets/figma/v/7a0aba9eeb97a7.svg'), show: demoContent),
      gP(88, 534, 153, 17, gText('Événement : exposition', 13.5, Color(0xFF111015), weight: 600), show: demoContent),
      gP(88, 556, 159, 14, gText(gm('Samedi 24 oct. · Hall principal', ''), 11.5, Color(0xFF57545F)), show: demoContent),
      gP(336.75, 547.5, 10.5, 15, gImg('assets/figma/v/b8b27a74d41268.svg'), show: demoContent),
      gP(88, 588, 266, 1, gBox(color: Color(0xFFF2EFF6)), show: demoContent),
      gP(36, 601, 40, 40, gBox(color: Color(0xFFF1EEFB), radii: [13, 13, 13, 13]), show: demoContent),
      gP(46.333, 609.666, 19.333, 22.669, gImg('assets/figma/v/863e78037260f9.svg'), show: demoContent),
      gP(50.5, 616.333, 11, 9.333, gImg('assets/figma/v/5fb65d78d14660.svg'), show: demoContent),
      gP(88, 600, 97, 17, gText('Compte vérifié', 13.5, Color(0xFF111015), weight: 600), show: demoContent),
      gP(88, 622, 182, 14, gText('Votre compte est désormais actif', 11.5, Color(0xFF57545F)), show: demoContent),
      gP(336.75, 613.5, 10.5, 15, gImg('assets/figma/v/b8b27a74d41268.svg'), show: demoContent),
      gP(125, 832, 140, 5, gBox(color: Color(0xFF111015), radii: [3, 3, 3, 3])),
      gP(22, 756, 346, 64, gBox(color: Color(0x6BFFFFFF), border: Color(0xFFFFFFFF), bw: 1.5, shadows: [BoxShadow(color: Color(0x29403366), offset: Offset(0, 10), blurRadius: 24, spreadRadius: 0)], backBlur: 26, radii: [32, 32, 32, 32])),
      gP(47.5, 777.5, 21, 21, const SizedBox.expand(), tap: () => gTab(context, '19')),
      gP(47.125, 777.125, 20, 20, gImg('assets/figma/v/96285515fb0e14.svg')),
      gP(59.113, 789.113, 9.762, 9.762, gImg('assets/figma/v/524f40fa464a05.svg')),
      gP(113.5, 777.5, 21, 21, const SizedBox.expand(), tap: () => gTab(context, '52')),
      gP(112.25, 777.118, 22.632, 22.632, gImg('assets/figma/v/5610544a74c77c.svg')),
      unreadBadge(125, 766, messages: true),
      gP(255.5, 777.5, 21, 21, const SizedBox.expand(), tap: () => gTab(context, '230')),
      gP(260.375, 776.25, 11.25, 16.5, gImg('assets/figma/v/3adad339ddf7e4.svg')),
      gP(256.875, 783.25, 18.25, 13, gImg('assets/figma/v/9c6e9349b8c3b4.svg')),
      gP(263, 790.25, 6, 9.5, gImg('assets/figma/v/c403dd00a5d407.svg')),
      gP(321.5, 777.5, 21, 21, const SizedBox.expand(), tap: () => gTab(context, '10')),
      gP(324.625, 777.125, 14.75, 14.75, gImg('assets/figma/v/c6a28fb600186c.svg')),
      gP(322, 785.875, 20, 13, gImg('assets/figma/v/de7faa24b27dad.svg')),
      gP(169, 762, 52, 52, gBox(gradient: RadialGradient(center: Alignment(0, 0), radius: 0.5, colors: [Color(0xFF2A2D36), Color(0xFF0E0F14)], stops: [0, 1]), border: Color(0xFFFF8A3D), bw: 2.5, shadows: [BoxShadow(color: Color(0x59FF8A3D), offset: Offset(-2, 2), blurRadius: 10, spreadRadius: 0), BoxShadow(color: Color(0x594F8CFF), offset: Offset(2, -1), blurRadius: 10, spreadRadius: 0)], oval: true), tap: () => gTab(context, '03')),
      gP(184, 777, 22, 22, const SizedBox.expand(), tap: () => gTab(context, '03')),
      gP(183.75, 775.852, 22.5, 23.398, gImg('assets/figma/v/af3cc156833fdf.svg')),
      if (demoContent) ...[
        gTap(80, 210, 157, 33, () { gOpen(context, '51'); }), // parcours 50 -> 51
        gTap(80, 276, 209, 33, () { gOpen(context, '54'); }), // parcours 50 -> 54
        gTap(80, 460, 109, 33, () { gOpen(context, '30'); }), // parcours 50 -> 30
        gTap(80, 342, 194, 33, () { gOpen(context, '25'); }), // parcours 50 -> 25
        gTap(80, 526, 169, 33, () { gOpen(context, '101'); }), // parcours 50 -> 101
        gTap(80, 592, 113, 33, () { gOpen(context, '18'); }), // parcours 50 -> 18
      ],
    ]);
  }
}

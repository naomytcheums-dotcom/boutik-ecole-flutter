// GÉNÉRÉ par tool/figma_export/convert.py — écran 52 (nœud Figma 36:635), puis raccordé à la main (gelé dans bindings.json).
// ignore_for_file: camel_case_types, prefer_is_empty, prefer_interpolation_to_compose_strings, unnecessary_string_interpolations, unused_import, prefer_const_constructors, prefer_const_literals_to_create_immutables
import '../live/desktop_pages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../gen.dart';
import '../live/searches.dart';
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
import '../live/messages.dart';
import '../live/notifs.dart' show messagesUnreadPill;
import '../../data/repositories/repositories.dart' show cartProvider;

class G_52 extends ConsumerWidget {
  const G_52({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (wideLayout(context)) return const WideMessages();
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
      gP(76, 70, 103, 26, gText('Messages', 21, Color(0xFF111015), weight: 700)),
      gP(188, 71, 100, 24, messagesUnreadPill(), show: !demoContent),
      gP(339.833, 69.825, 24.363, 24.342, gImg('assets/figma/v/4a22c7321afb4d.svg')),
      gP(24, 120, 342, 48, GField(hint: 'Rechercher une conversation', size: 13.5, hintColor: Color(0xFF57545F), weight: 400, padL: 46, onSubmitted: (v) { conversationSearch(context, v); })),
      conversationsPanel(),
      gP(39.875, 133.875, 18.667, 18.667, gImg('assets/figma/v/50f467eb8a9b46.svg')),
      gP(50.721, 144.721, 9.404, 9.404, gImg('assets/figma/v/18d279137d73d9.svg')),
      gP(36, 190, 50, 50, gBox(image: 'assets/figma/img/c15478a4e0a5cc1be462d8179ed1a24390853242.png', fit: BoxFit.cover, radii: [25, 25, 25, 25]), show: demoContent),
      gP(98, 194, 114, 17, gText(gm('Mouanga Yannick', ''), 13.5, Color(0xFF111015), weight: 600), show: demoContent),
      gP(98, 216, 175, 14, gText(gm('La lampe est prête pour le retrait', ''), 11.5, Color(0xFF57545F)), show: demoContent),
      gP(325.6, 204, 26.4, 22, gBox(color: Color(0xFFEFEBFA), radii: [11, 11, 11, 11]), show: demoContent),
      gP(335.3, 208, 7, 14, gText('2', 11, Color(0xFF6D4AFF), weight: 600, align: TextAlign.center), show: demoContent),
      gP(98, 248, 256, 1, gBox(color: Color(0xFFF2EFF6)), show: demoContent),
      gP(36, 256, 50, 50, gBox(image: 'assets/figma/img/8d2db59994dcfe0c5b9851845e0b9f6aec49d36d.png', fit: BoxFit.cover, radii: [25, 25, 25, 25]), show: demoContent),
      gP(98, 260, 98, 17, gText(gSelf(ref, 'Mariam Essono'), 13.5, Color(0xFF111015), weight: 600), show: demoContent),
      gP(98, 282, 183, 14, gText(gm('Je vous envoie la maquette ce soir', ''), 11.5, Color(0xFF57545F)), show: demoContent),
      gP(325.6, 270, 26.4, 22, gBox(color: Color(0xFFEFEBFA), radii: [11, 11, 11, 11]), show: demoContent),
      gP(336.3, 274, 5, 14, gText('1', 11, Color(0xFF6D4AFF), weight: 600, align: TextAlign.center), show: demoContent),
      gP(98, 314, 256, 1, gBox(color: Color(0xFFF2EFF6)), show: demoContent),
      gP(36, 322, 50, 50, gBox(image: 'assets/figma/img/2bbb6fbaae9e6d864765beabd4e677ca34d5a95e.png', fit: BoxFit.cover, radii: [25, 25, 25, 25]), show: demoContent),
      gP(98, 326, 144, 17, gText('Support Boutik-École', 13.5, Color(0xFF111015), weight: 600), show: demoContent),
      gP(98, 348, 174, 14, gText('Votre demande a bien été reçue', 11.5, Color(0xFF57545F)), show: demoContent),
      gP(336.75, 339.5, 10.5, 15, gImg('assets/figma/v/b8b27a74d41268.svg'), show: demoContent),
      gP(98, 380, 256, 1, gBox(color: Color(0xFFF2EFF6)), show: demoContent),
      gP(36, 388, 50, 50, gBox(image: 'assets/figma/img/d902a4aabb7fd7d1d301a3bebd0f8ff54ecefb47.png', fit: BoxFit.cover, radii: [25, 25, 25, 25]), show: demoContent),
      gP(98, 392, 90, 17, gText(gm('Aminata Bello', ''), 13.5, Color(0xFF111015), weight: 600), show: demoContent),
      gP(98, 414, 159, 14, gText('Merci pour votre commande !', 11.5, Color(0xFF57545F)), show: demoContent),
      gP(336.75, 405.5, 10.5, 15, gImg('assets/figma/v/b8b27a74d41268.svg'), show: demoContent),
      gP(98, 446, 256, 1, gBox(color: Color(0xFFF2EFF6)), show: demoContent),
      gP(36, 454, 50, 50, gBox(image: 'assets/figma/img/ebf23a969ca7b1083d1dcab994c4899c0b4db38b.png', fit: BoxFit.cover, radii: [25, 25, 25, 25]), show: demoContent),
      gP(98, 458, 102, 17, gText(gm('Brice Ndoumbe', ''), 13.5, Color(0xFF111015), weight: 600), show: demoContent),
      gP(98, 480, 181, 14, gText(gm('Le drone est disponible en 3 jours', ''), 11.5, Color(0xFF57545F)), show: demoContent),
      gP(336.75, 471.5, 10.5, 15, gImg('assets/figma/v/b8b27a74d41268.svg'), show: demoContent),
      gP(125, 832, 140, 5, gBox(color: Color(0xFF111015), radii: [3, 3, 3, 3])),
      gP(22, 756, 346, 64, gBox(color: Color(0x6BFFFFFF), border: Color(0xFFFFFFFF), bw: 1.5, shadows: [BoxShadow(color: Color(0x29403366), offset: Offset(0, 10), blurRadius: 24, spreadRadius: 0)], backBlur: 26, radii: [32, 32, 32, 32])),
      gP(47.5, 777.5, 21, 21, const SizedBox.expand(), tap: () => gTab(context, '19')),
      gP(47.125, 777.125, 20, 20, gImg('assets/figma/v/96285515fb0e14.svg')),
      gP(59.113, 789.113, 9.762, 9.762, gImg('assets/figma/v/524f40fa464a05.svg')),
      gP(113.5, 777.5, 21, 21, const SizedBox.expand(), tap: () => ref.read(conversationsProvider.notifier).refresh()),
      gP(112.25, 777.118, 22.632, 22.632, gImg('assets/figma/v/5610544a74c77c.svg')),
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
    ]);
  }
}

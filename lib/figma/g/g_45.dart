// GÉNÉRÉ par tool/figma_export/convert.py — écran 45 (nœud Figma 54:841). Ne pas éditer à la main.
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
import '../live/orders_list.dart';
import '../../data/repositories/repositories.dart' show cartProvider;

class G_45 extends ConsumerWidget {
  const G_45({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (wideLayout(context)) return const WideOrders();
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
      gP(76, 70, 174, 26, gText('Mes commandes', 21, Color(0xFF111015), weight: 700)),
      gP(24, 120, 342, 48, GField(hint: 'Rechercher une commande', size: 13.5, hintColor: Color(0xFF57545F), weight: 400, padL: 46, onChanged: (v) { ref.read(ordersQueryProvider.notifier).set(v); })),
      gP(40.5, 134.5, 19, 19, const SizedBox.expand(), tap: demoContent ? () => gTab(context, '19') : null),
      gP(39.875, 133.875, 18.667, 18.667, gImg('assets/figma/v/50f467eb8a9b46.svg')),
      gP(50.721, 144.721, 9.404, 9.404, gImg('assets/figma/v/18d279137d73d9.svg')),
      gP(338.583, 134.667, 11.542, 6, gImg('assets/figma/v/e35f2f0eee5049.svg')),
      gP(329.875, 134.667, 11.542, 6, gImg('assets/figma/v/e35f2f0eee5049.svg')),
      gP(337, 141, 13.125, 6, gImg('assets/figma/v/3fa48fd4ed8834.svg')),
      gP(329.875, 141, 9.958, 6, gImg('assets/figma/v/22731c39f43211.svg')),
      gP(340.167, 147.333, 9.958, 6, gImg('assets/figma/v/22731c39f43211.svg')),
      gP(329.875, 147.333, 13.125, 6, gImg('assets/figma/v/3fa48fd4ed8834.svg')),
      gP(338.583, 133.083, 6, 9.167, gImg('assets/figma/v/3221f2f163c9f7.svg')),
      gP(333.833, 139.417, 6, 9.167, gImg('assets/figma/v/3221f2f163c9f7.svg')),
      gP(340.167, 145.75, 6, 9.167, gImg('assets/figma/v/3221f2f163c9f7.svg')),
      Positioned.fill(child: GChoiceGroup(key: ValueKey('f45${ref.watch(ordersFilterProvider)}'), onChanged: (v) { ref.read(ordersFilterProvider.notifier).set(v); }, chips: [GChip(24, 182, 70.4, 34, 'Toutes', 12.5, 600), GChip(102.4, 182, 85.2, 34, 'En cours', 12.5, 500), GChip(195.6, 182, 77.8, 34, 'Livrées', 12.5, 500), GChip(281.4, 182, 85.2, 34, 'Annulées', 12.5, 500)], selected: ref.watch(ordersFilterProvider), selFill: Color(0xFF111015), unselFill: Color(0xFFF2EFF6), selText: Color(0xFFFFFFFF), unselText: Color(0xFF57545F), radius: 17)),
      gP(24, 230, 109, 19, Consumer(builder: (context, ref, _) => gText((!demoContent && !ref.watch(ordersLoadedProvider) && ref.watch(ordersAllProvider).isEmpty) ? '' : '${ref.watch(ordersAllProvider).length + (demoContent ? 8 : 0)} commande${(ref.watch(ordersAllProvider).length + (demoContent ? 8 : 0)) > 1 ? 's' : ''}', 15, Color(0xFF111015), weight: 700))),
      gP(260, 232, 90, 15, Consumer(builder: (context, ref, _) => gText(demoContent ? 'Trier' : 'Trier : ${ordersSortLabel(ref.watch(ordersSortProvider))}', 12, Color(0xFF6D4AFF), weight: 500, align: TextAlign.right, wrap: true))),
      gP(352.5, 237, 13, 6, gImg('assets/figma/v/4159f10924eea0.svg')),
      gP(356, 233.5, 9.5, 13, gImg('assets/figma/v/a365eb17b7a19f.svg')),
      if (demoContent) ...[
      gP(24, 276, 78, 78, gBox(image: (demoContent ? 'assets/figma/img/abbe1a61d7955c52cdd31224bc1569ab44582797.png' : (ref.watch(ordersAllProvider).length > 0 && ref.watch(ordersAllProvider)[0].lines.isNotEmpty ? ref.watch(ordersAllProvider)[0].lines.first.image : 'placeholder')), fit: BoxFit.cover, radii: [12, 12, 12, 12]), show: (demoContent || ref.watch(ordersAllProvider).length > 0)),
      gP(114, 281.818, 112, 17, Consumer(builder: (context, ref, _) => gText(ref.watch(ordersAllProvider).length > 0 ? ref.watch(ordersAllProvider)[0].id : '', 13.5, Color(0xFF111015), weight: 600))),
      gP(114, 313.818, 148, 14, Consumer(builder: (context, ref, _) => gText(ref.watch(ordersAllProvider).length > 0 ? '${ref.watch(ordersAllProvider)[0].date}  •  ${fcfa(ref.watch(ordersAllProvider)[0].total)}' : '', 11.5, Color(0xFF57545F)))),
      gP(293.6, 296.364, 58.4, 22, gBox(color: (badgeFill((ref.watch(ordersAllProvider).length > 0 ? ref.watch(ordersAllProvider)[0].badge : 'En cours'))), radii: [11, 11, 11, 11]), show: ref.watch(ordersAllProvider).length > 0),
      gP(306.3, 302.182, 33, 14, Consumer(builder: (context, ref, _) => gText(ref.watch(ordersAllProvider).length > 0 ? ref.watch(ordersAllProvider)[0].badge : '', 11, (badgeInk((ref.watch(ordersAllProvider).length > 0 ? ref.watch(ordersAllProvider)[0].badge : 'En cours'))), weight: 600, align: TextAlign.center))),
      gP(114, 360.364, 240, 1, gBox(color: Color(0xFFF2EFF6)), show: ref.watch(ordersAllProvider).length > 1),
      gP(24, 372, 78, 78, gBox(image: (demoContent ? 'assets/figma/img/34e8344812f71c763e7e4b52e1acffce9319e372.png' : (ref.watch(ordersAllProvider).length > 1 && ref.watch(ordersAllProvider)[1].lines.isNotEmpty ? ref.watch(ordersAllProvider)[1].lines.first.image : 'placeholder')), fit: BoxFit.cover, radii: [12, 12, 12, 12]), show: (demoContent || ref.watch(ordersAllProvider).length > 1)),
      gP(114, 377.818, 112, 17, Consumer(builder: (context, ref, _) => gText(ref.watch(ordersAllProvider).length > 1 ? ref.watch(ordersAllProvider)[1].id : '', 13.5, Color(0xFF111015), weight: 600))),
      gP(114, 409.818, 143, 14, Consumer(builder: (context, ref, _) => gText(ref.watch(ordersAllProvider).length > 1 ? '${ref.watch(ordersAllProvider)[1].date}  •  ${fcfa(ref.watch(ordersAllProvider)[1].total)}' : '', 11.5, Color(0xFF57545F)))),
      gP(280.8, 392.364, 71.2, 22, gBox(color: (badgeFill((ref.watch(ordersAllProvider).length > 1 ? ref.watch(ordersAllProvider)[1].badge : 'En cours'))), radii: [11, 11, 11, 11]), show: ref.watch(ordersAllProvider).length > 1),
      gP(293.9, 398.182, 45, 14, Consumer(builder: (context, ref, _) => gText(ref.watch(ordersAllProvider).length > 1 ? ref.watch(ordersAllProvider)[1].badge : '', 11, (badgeInk((ref.watch(ordersAllProvider).length > 1 ? ref.watch(ordersAllProvider)[1].badge : 'En cours'))), weight: 600, align: TextAlign.center))),
      gP(114, 456.364, 240, 1, gBox(color: Color(0xFFF2EFF6)), show: ref.watch(ordersAllProvider).length > 2),
      gP(24, 468, 78, 78, gBox(image: (demoContent ? 'assets/figma/img/9e2ce90f4496911ea5fab01d09cc48a0c7a22b47.png' : (ref.watch(ordersAllProvider).length > 2 && ref.watch(ordersAllProvider)[2].lines.isNotEmpty ? ref.watch(ordersAllProvider)[2].lines.first.image : 'placeholder')), fit: BoxFit.cover, radii: [12, 12, 12, 12]), show: (demoContent || ref.watch(ordersAllProvider).length > 2)),
      gP(114, 473.818, 110, 17, Consumer(builder: (context, ref, _) => gText(ref.watch(ordersAllProvider).length > 2 ? ref.watch(ordersAllProvider)[2].id : '', 13.5, Color(0xFF111015), weight: 600))),
      gP(114, 505.818, 147, 14, Consumer(builder: (context, ref, _) => gText(ref.watch(ordersAllProvider).length > 2 ? '${ref.watch(ordersAllProvider)[2].date}  •  ${fcfa(ref.watch(ordersAllProvider)[2].total)}' : '', 11.5, Color(0xFF57545F)))),
      gP(293.6, 488.364, 58.4, 22, gBox(color: (badgeFill((ref.watch(ordersAllProvider).length > 2 ? ref.watch(ordersAllProvider)[2].badge : 'En cours'))), radii: [11, 11, 11, 11]), show: ref.watch(ordersAllProvider).length > 2),
      gP(306.3, 494.182, 33, 14, Consumer(builder: (context, ref, _) => gText(ref.watch(ordersAllProvider).length > 2 ? ref.watch(ordersAllProvider)[2].badge : '', 11, (badgeInk((ref.watch(ordersAllProvider).length > 2 ? ref.watch(ordersAllProvider)[2].badge : 'En cours'))), weight: 600, align: TextAlign.center))),
      gP(114, 552.364, 240, 1, gBox(color: Color(0xFFF2EFF6)), show: ref.watch(ordersAllProvider).length > 3),
      gP(24, 564, 78, 78, gBox(image: (demoContent ? 'assets/figma/img/55fe764cd9b0e1fc03c630662e027fb0f9f7ade4.png' : (ref.watch(ordersAllProvider).length > 3 && ref.watch(ordersAllProvider)[3].lines.isNotEmpty ? ref.watch(ordersAllProvider)[3].lines.first.image : 'placeholder')), fit: BoxFit.cover, radii: [12, 12, 12, 12]), show: (demoContent || ref.watch(ordersAllProvider).length > 3)),
      gP(114, 569.818, 108, 17, Consumer(builder: (context, ref, _) => gText(ref.watch(ordersAllProvider).length > 3 ? ref.watch(ordersAllProvider)[3].id : '', 13.5, Color(0xFF111015), weight: 600))),
      gP(114, 601.818, 151, 14, Consumer(builder: (context, ref, _) => gText(ref.watch(ordersAllProvider).length > 3 ? '${ref.watch(ordersAllProvider)[3].date}  •  ${fcfa(ref.watch(ordersAllProvider)[3].total)}' : '', 11.5, Color(0xFF57545F)))),
      gP(287.2, 584.364, 64.8, 22, gBox(color: (badgeFill((ref.watch(ordersAllProvider).length > 3 ? ref.watch(ordersAllProvider)[3].badge : 'En cours'))), radii: [11, 11, 11, 11]), show: ref.watch(ordersAllProvider).length > 3),
      gP(297.6, 590.182, 44, 14, Consumer(builder: (context, ref, _) => gText(ref.watch(ordersAllProvider).length > 3 ? ref.watch(ordersAllProvider)[3].badge : '', 11, (badgeInk((ref.watch(ordersAllProvider).length > 3 ? ref.watch(ordersAllProvider)[3].badge : 'En cours'))), weight: 600, align: TextAlign.center))),
      ],
      if (!demoContent) gP(24, 272, 342, 470, const OrdersListView(width: 342, height: 470)),
      gP(125, 832, 140, 5, gBox(color: Color(0xFF111015), radii: [3, 3, 3, 3])),
      gP(22, 756, 346, 64, gBox(color: Color(0x6BFFFFFF), border: Color(0xFFFFFFFF), bw: 1.5, shadows: [BoxShadow(color: Color(0x29403366), offset: Offset(0, 10), blurRadius: 24, spreadRadius: 0)], backBlur: 26, radii: [32, 32, 32, 32])),
      gP(47.5, 777.5, 21, 21, const SizedBox.expand(), tap: () => gTab(context, '19')),
      gP(47.125, 777.125, 20, 20, gImg('assets/figma/v/96285515fb0e14.svg')),
      gP(59.113, 789.113, 9.762, 9.762, gImg('assets/figma/v/524f40fa464a05.svg')),
      gP(113.5, 777.5, 21, 21, const SizedBox.expand(), tap: () => gTab(context, '52')),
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
      if (demoContent) gTap(24, 272, 342, 60, () { final l = ref.read(ordersAllProvider); if (l.length > 0) { ref.read(selectedOrderIdProvider.notifier).set(l[0].id); gOpen(context, '09'); } }),
      if (demoContent) gTap(24, 338, 342, 60, () { final l = ref.read(ordersAllProvider); if (l.length > 1) { ref.read(selectedOrderIdProvider.notifier).set(l[1].id); gOpen(context, '09'); } }),
      if (demoContent) gTap(24, 404, 342, 60, () { final l = ref.read(ordersAllProvider); if (l.length > 2) { ref.read(selectedOrderIdProvider.notifier).set(l[2].id); gOpen(context, '09'); } }),
      if (demoContent) gTap(24, 470, 342, 60, () { final l = ref.read(ordersAllProvider); if (l.length > 3) { ref.read(selectedOrderIdProvider.notifier).set(l[3].id); gOpen(context, '09'); } }),
      if (!demoContent) gTap(250, 226, 116, 28, () { final s = ref.read(ordersSortProvider); ref.read(ordersSortProvider.notifier).set((s + 1) % ordersSortLabels.length); }),
    ]);
  }
}

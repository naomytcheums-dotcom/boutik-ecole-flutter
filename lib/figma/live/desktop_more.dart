import 'messages.dart' show ConversationsList, selectedConversationProvider, selectedConversationItemProvider;
import 'chat_server.dart' show ServerChatPanel;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../nav.dart' show gOpen, gBack;
import 'desktop_pages.dart';
import 'evenements.dart';
import 'inert_actions.dart' show shareMyProfile;
import 'notifs.dart' show NotificationsList, notifFilterProvider;
import 'orders_list.dart';
import 'qr.dart' show myQrDialog;
import 'referral.dart';
import 'vendeur.dart' show MyProfileCard;
import 'avatars.dart';

/// Deuxième série de pages tablette et ordinateur : notifications (50), commandes (45), événements (100), Talent Passport (74) et
/// parrainage (240). Les mêmes données et actions que sur téléphone.

/// Deux colonnes à partir de 1100 px, sinon l'une sous l'autre.
Widget _columns(BuildContext context, Widget left, Widget right, {double rightWidth = 360}) => MediaQuery.of(context).size.width >= 900
    ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: left), const SizedBox(width: 22), SizedBox(width: rightWidth, child: right)])
    : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [left, const SizedBox(height: 18), right]);

Widget _chips(BuildContext context, List<String> labels, int selected, ValueChanged<int> onSelected) => Wrap(spacing: 10, runSpacing: 8, children: [
      for (final (i, label) in labels.indexed) ChoiceChip(label: Text(label, style: wideStyle(context, 13, w: FontWeight.w600)), selected: selected == i, onSelected: (_) => onSelected(i)),
    ]);

double _height(BuildContext context) {
  final h = MediaQuery.of(context).size.height - 270;
  return h < 420 ? 420 : h;
}

/// Discussion (53, 54) : les conversations à gauche, les messages à droite.
class WideChat extends ConsumerWidget {
  const WideChat({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = ref.watch(selectedConversationProvider);
    final item = ref.watch(selectedConversationItemProvider);
    final two = MediaQuery.of(context).size.width >= 760;
    Widget panel({required Widget child}) => Container(decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), border: Border.all(color: const Color(0xFFECE8F2))), clipBehavior: Clip.antiAlias, child: Material(type: MaterialType.transparency, child: child));
    return Material(
      color: const Color(0xFFF6F3F6),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1300),
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                if (two) ...[
                  SizedBox(width: 340, child: panel(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Padding(padding: const EdgeInsets.fromLTRB(16, 16, 16, 8), child: Text('Messages', style: wideStyle(context, 18, w: FontWeight.w800))),
                    const Expanded(child: Padding(padding: EdgeInsets.symmetric(horizontal: 8), child: ConversationsList(stay: true))),
                  ]))),
                  const SizedBox(width: 18),
                ],
                Expanded(
                  child: panel(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(8, 12, 16, 4),
                        child: Row(children: [
                          IconButton(tooltip: 'Retour', onPressed: () => gBack(context), icon: const Icon(Icons.arrow_back)),
                          if (item != null) Padding(padding: const EdgeInsets.only(right: 10), child: PersonPhoto(name: item.otherName, url: ref.watch(conversationPhotosProvider).asData?.value[item.id], size: 40)),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(item?.otherName ?? 'Conversation', maxLines: 1, overflow: TextOverflow.ellipsis, style: wideStyle(context, 18, w: FontWeight.w800)),
                              if (item != null && item.listingTitle.isNotEmpty) Text('À propos de « ${item.listingTitle} »', maxLines: 1, overflow: TextOverflow.ellipsis, style: wideStyle(context, 12, color: const Color(0xFF57545F))),
                            ]),
                          ),
                        ]),
                      ),
                      const Divider(height: 1),
                      Expanded(child: ServerChatPanel(key: ValueKey(id), wide: true)),
                    ]),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class WideNotifications extends ConsumerWidget {
  const WideNotifications({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => WidePage(
        title: 'Notifications',
        actions: [wideButton(context, 'Réglages', () => gOpen(context, '56'), icon: Icons.tune_rounded, dark: false)],
        children: [
          _chips(context, const ['Toutes', 'Commandes', 'Messages', 'Autres'], ref.watch(notifFilterProvider), (i) => ref.read(notifFilterProvider.notifier).set(i)),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 900), child: wideCard(padding: const EdgeInsets.all(10), child: SizedBox(height: _height(context), child: const NotificationsList()))),
          ),
        ],
      );
}

class WideOrders extends ConsumerWidget {
  const WideOrders({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sort = ref.watch(ordersSortProvider);
    return WidePage(
      title: 'Mes commandes',
      actions: [wideButton(context, 'Trier : ${ordersSortLabel(sort)}', () => ref.read(ordersSortProvider.notifier).set((sort + 1) % ordersSortLabels.length), icon: Icons.swap_vert_rounded, dark: false)],
      children: [
        wideSearch(context, 'Rechercher une commande', onChanged: (v) => ref.read(ordersQueryProvider.notifier).set(v)),
        const SizedBox(height: 14),
        _chips(context, const ['Toutes', 'En cours', 'Livrées', 'Annulées'], ref.watch(ordersFilterProvider), (i) => ref.read(ordersFilterProvider.notifier).set(i)),
        const SizedBox(height: 16),
        const OrderCards(),
      ],
    );
  }
}

class WideEvents extends ConsumerWidget {
  const WideEvents({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final calendar = wideCard(child: LayoutBuilder(builder: (context, c) => EventsCalendar(width: c.maxWidth)));
    final list = wideCard(child: LayoutBuilder(builder: (context, c) => EventsList(width: c.maxWidth, height: _height(context), calendar: true)));
    return WidePage(
      title: 'Événements',
      actions: [wideButton(context, 'Mes inscriptions', () => gOpen(context, '162'), icon: Icons.confirmation_number_outlined, dark: false)],
      children: [
        _chips(context, const ['Tous', 'Expositions', 'Ateliers', 'Conférences'], ref.watch(eventKindProvider), (i) => ref.read(eventKindProvider.notifier).set(i)),
        const SizedBox(height: 16),
        if (MediaQuery.of(context).size.width >= 900)
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [SizedBox(width: 420, child: calendar), const SizedBox(width: 22), Expanded(child: list)])
        else ...[calendar, const SizedBox(height: 16), list],
      ],
    );
  }
}

class WidePassport extends ConsumerWidget {
  const WidePassport({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => WidePage(
        title: 'Talent Passport',
        children: [
          _columns(
            context,
            Container(padding: const EdgeInsets.all(18), decoration: BoxDecoration(color: const Color(0xFFEEE9F4), borderRadius: BorderRadius.circular(24)), child: LayoutBuilder(builder: (context, c) => MyProfileCard(width: c.maxWidth))),
            wideCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text('Montrer mon passport', style: wideStyle(context, 15, w: FontWeight.w800)),
                const SizedBox(height: 6),
                Text('Envoyez le lien de votre profil ou faites scanner votre QR code.', style: wideStyle(context, 12.5, color: const Color(0xFF57545F))),
                const SizedBox(height: 14),
                wideButton(context, 'Partager mon profil', () => shareMyProfile(context, ref), icon: Icons.ios_share_rounded),
                const SizedBox(height: 10),
                wideButton(context, 'Mon QR', () => myQrDialog(context, ref), icon: Icons.qr_code_rounded, dark: false),
              ]),
            ),
          ),
        ],
      );
}

class WideReferral extends ConsumerWidget {
  const WideReferral({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final code = ref.watch(referralCodeProvider);
    final summary = ref.watch(referralProvider);
    final signedOut = referralSignedOut(ref);
    final invite = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Container(
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(28), gradient: const LinearGradient(begin: Alignment.centerLeft, end: Alignment.centerRight, colors: [Color(0xFF1B1630), Color(0xFF4A38B8)])),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Invite, partage, gagne.', style: wideStyle(context, 24, w: FontWeight.w800, color: Colors.white)),
              const SizedBox(height: 8),
              Text('Une prime dès la 1ʳᵉ commande payée de chaque ami (10 000 FCFA minimum).', style: wideStyle(context, 13, color: Colors.white)),
              const SizedBox(height: 14),
              wideButton(context, referralGainsText(ref), () => gOpen(context, '243'), icon: Icons.account_balance_wallet_outlined, dark: false),
            ]),
          ),
          Image.asset('assets/figma/img/dcc189ec3061c0a7f846c33f817967caebc73f00.png', width: 150, height: 150, fit: BoxFit.contain),
        ]),
      ),
      const SizedBox(height: 18),
      wideCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Ton lien d’invitation', style: wideStyle(context, 15, w: FontWeight.w800, color: const Color(0xFF5A3FE0))),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: SelectableText(invitationText(code, signedOut: signedOut), style: wideStyle(context, 13.5, w: FontWeight.w600))),
            const SizedBox(width: 12),
            wideButton(context, 'Copier', () => copyInvitation(context, ref), icon: Icons.copy_rounded),
          ]),
          const SizedBox(height: 18),
          Text('Partager via', style: wideStyle(context, 14, w: FontWeight.w700)),
          const SizedBox(height: 8),
          Wrap(spacing: 10, runSpacing: 10, children: [
            for (final (label, via, icon) in const [
              ('WhatsApp', 'whatsapp', Icons.chat_rounded),
              ('Facebook', 'facebook', Icons.facebook_rounded),
              ('Instagram', 'instagram', Icons.camera_alt_outlined),
              ('TikTok', 'tiktok', Icons.music_note_rounded),
              ('SMS', 'sms', Icons.sms_outlined),
              ('Autres applications', 'system', Icons.ios_share_rounded),
            ])
              wideButton(context, label, () => shareInvitation(context, ref, via), icon: icon, dark: false),
            wideButton(context, 'Contacts', () => gOpen(context, '241'), icon: Icons.people_outline_rounded, dark: false),
          ]),
        ]),
      ),
    ]);
    final level = wideCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(referralTierText(ref), style: wideStyle(context, 16, w: FontWeight.w800)),
        const SizedBox(height: 2),
        Text('${refStat(summary, (s) => s.active, ' actifs')} · ${referralNextText(ref)}', style: wideStyle(context, 12.5, color: const Color(0xFF57545F))),
        const SizedBox(height: 14),
        const SizedBox(height: 260, child: ReferralTiers()),
      ]),
    );
    return WidePage(title: 'Parrainer et gagner', subtitle: 'Invite, partage, gagne', children: [_columns(context, invite, level, rightWidth: 440)]);
  }
}

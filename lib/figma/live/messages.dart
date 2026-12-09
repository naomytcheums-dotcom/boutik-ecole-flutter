import 'dart:async';

import 'package:flutter/material.dart' hide Text;
import '../i18n.dart' show Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../gen.dart';
import '../nav.dart';
import 'assistance.dart' show SupportPinnedTile;
import 'auth.dart';
import 'avatars.dart';
import 'backend.dart';
import 'retry_note.dart';
import 'seller.dart' show currentSellerOrderProvider, selectedSellerOrderProvider;
import 'store.dart';

/// Messagerie réelle : conversations et messages enregistrés sur le serveur, visibles des seuls participants (RLS).
class ConversationItem {
  const ConversationItem({required this.id, required this.listingTitle, required this.otherName, required this.lastBody, required this.lastAt, required this.unread, this.orderNumber = ''});
  final String id, listingTitle, otherName, lastBody, orderNumber;
  final DateTime? lastAt;
  final int unread;

  factory ConversationItem.fromRow(Map<String, dynamic> r) => ConversationItem(
        id: (r['id'] ?? '').toString(),
        listingTitle: (r['listing_title'] ?? '').toString(),
        otherName: (r['other_name'] ?? 'Utilisateur').toString(),
        lastBody: (r['last_body'] ?? '').toString(),
        lastAt: DateTime.tryParse((r['last_at'] ?? '').toString())?.toLocal(),
        unread: (r['unread'] as num?)?.toInt() ?? 0,
        orderNumber: (r['order_number'] ?? '').toString(),
      );
}

class Conversations extends Notifier<List<ConversationItem>> {
  @override
  List<ConversationItem> build() {
    if (!Backend.ready) return const [];
    final uid = ref.watch(authProvider.select((a) => a.current?.serverId ?? ''));
    if (uid.isNotEmpty) {
      Future.microtask(refresh);
      final t = Timer.periodic(const Duration(seconds: 10), (_) => refresh());
      ref.onDispose(t.cancel);
    }
    return const [];
  }

  Future<void> refresh() async {
    final rows = await Backend.conversationsOrNull();
    if (!ref.mounted) return;
    if (rows == null) {
      // lecture échouée : la liste déjà affichée est conservée, jamais remplacée par « aucune conversation »
      ref.read(conversationsStatusProvider.notifier).set(LoadStatus.failed);
      return;
    }
    state = [for (final r in rows) ConversationItem.fromRow(r)];
    ref.read(conversationsStatusProvider.notifier).set(LoadStatus.ok);
  }
}

final conversationsProvider = NotifierProvider<Conversations, List<ConversationItem>>(Conversations.new);

/// Conversations archivées par la personne connectée (pour elle seule) ; un nouveau message les fait revenir.
final archivedConversationsProvider = FutureProvider.autoDispose<Set<String>>((ref) async {
  final all = ref.watch(conversationsProvider); // relu à chaque nouveau message
  if (!Backend.ready || all.isEmpty) return const {};
  final r = await Backend.rpc('conversation_archived', const {});
  return r.error == null && r.data is List ? {for (final x in r.data as List) '$x'} : const {};
}, retry: (_, _) => null);

class ShowArchived extends Notifier<bool> {
  @override
  bool build() => false;
  void toggle() => state = !state;
}

final showArchivedProvider = NotifierProvider.autoDispose<ShowArchived, bool>(ShowArchived.new);

/// Résultat de la dernière lecture des conversations : « chargement » tant qu'aucune lecture n'a abouti pour le compte connecté.
class ConversationsStatus extends Notifier<LoadStatus> {
  @override
  LoadStatus build() => ref.watch(authProvider.select((a) => a.current?.serverId ?? '')).isEmpty ? LoadStatus.ok : LoadStatus.loading;
  void set(LoadStatus s) => state = s;
}

final conversationsStatusProvider = NotifierProvider<ConversationsStatus, LoadStatus>(ConversationsStatus.new);

/// Conversation ouverte (identifiant serveur).
final selectedConversationProvider = NotifierProvider<StrV, String>(StrV.new);

final selectedConversationItemProvider = Provider<ConversationItem?>((ref) {
  final id = ref.watch(selectedConversationProvider);
  for (final c in ref.watch(conversationsProvider)) {
    if (c.id == id) return c;
  }
  return null;
});

/// Écran 54 : titre « Commande #… » et interlocuteur réels (conservés tels quels hors connexion).
Widget chatHeaderOrder(String demo) => gP(
      76, 70, 299, 26,
      Consumer(builder: (context, ref, _) {
        final c = ref.watch(selectedConversationItemProvider);
        final t = demoContent ? demo : (c == null ? 'Conversation' : (c.orderNumber.isEmpty ? c.otherName : 'Commande ${c.orderNumber}'));
        return Text(t, maxLines: 1, overflow: TextOverflow.ellipsis, style: _t(21, FontWeight.w700, const Color(0xFF111015)));
      }),
    );

Widget chatHeaderOrderSub(String demo) => gP(
      76, 96, 240, 15,
      Consumer(builder: (context, ref, _) {
        final c = ref.watch(selectedConversationItemProvider);
        final t = demoContent ? demo : (c?.otherName ?? '');
        return Text(t, maxLines: 1, overflow: TextOverflow.ellipsis, style: _t(12, FontWeight.w400, const Color(0xFF57545F)));
      }),
    );

/// Lien « Voir la commande » de l'écran 54 (conversation liée à une commande) : la commande de l'acheteur, ou celle que prépare le vendeur.
Widget chatOrderLink() => gP(
76, 114, 200, 18,
      Consumer(builder: (context, ref, _) {
        final c = ref.watch(selectedConversationItemProvider);
        if (c == null || c.orderNumber.isEmpty) return const SizedBox.shrink();
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            final num = c.orderNumber.replaceAll('#', '');
            final mine = ref.read(ordersProvider).where((o) => o.id.replaceAll('#', '') == num);
            if (mine.isNotEmpty) {
              ref.read(selectedOrderIdProvider.notifier).set(mine.first.id);
              gOpen(context, '09');
            } else {
              ref.read(selectedSellerOrderProvider.notifier).set(c.orderNumber);
              gOpen(context, '64');
            }
          },
          child: Align(alignment: Alignment.centerLeft, child: Text('Voir la commande', style: _t(11.5, FontWeight.w600, const Color(0xFF6D4AFF)))),
        );
      }),
      show: !demoContent,
    );

/// « Contacter le vendeur » depuis une commande : ouvre la conversation liée à cette commande (écran 54).
/// Si cette conversation existe déjà, elle est simplement rouverte : la salutation n'est pas renvoyée à chaque fois.
Future<void> contactOrderSeller(WidgetRef ref, BuildContext context) async {
  if (!Backend.ready) {
    gToast(context, 'La messagerie nécessite la connexion au serveur.');
    return;
  }
  if (!await requireLogin(context, ref, 'écrire au vendeur')) return;
  if (!context.mounted) return;
  final o = ref.read(viewedOrderProvider);
  final existing = await _existingConversation(ref, (c) => c.orderNumber.isNotEmpty && c.orderNumber.replaceAll('#', '') == o.id.replaceAll('#', ''));
  if (!context.mounted) return;
  if (existing != null) {
    ref.read(selectedConversationProvider.notifier).set(existing.id);
    return gOpen(context, '54');
  }
  final r = await Backend.startOrderConversation(o.id, 'Bonjour, je vous écris au sujet de la commande ${o.id}.');
  if (!context.mounted) return;
  if (r.error != null) return gAlert(context, 'Message non envoyé', r.error!);
  ref.read(selectedConversationProvider.notifier).set(r.id!);
  await ref.read(conversationsProvider.notifier).refresh();
  if (context.mounted) gOpen(context, '54');
}

/// Conversation déjà ouverte qui répond au critère, d'après la liste à jour du serveur.
Future<ConversationItem?> _existingConversation(WidgetRef ref, bool Function(ConversationItem) test) async {
  await ref.read(conversationsProvider.notifier).refresh();
  for (final c in ref.read(conversationsProvider)) {
    if (test(c)) return c;
  }
  return null;
}

/// 64 « Signaler un souci » pendant la préparation : le vendeur écrit à l'acheteur dans la conversation de la commande
/// (le serveur vérifie qu'il vend bien un article de cette commande). Avant : faux message « Signalement envoyé au département ».
Future<void> contactOrderBuyer(WidgetRef ref, BuildContext context) async {
  if (!Backend.ready) {
    gToast(context, 'La messagerie nécessite la connexion au serveur.');
    return;
  }
  if (!await requireLogin(context, ref, 'écrire à l’acheteur')) return;
  if (!context.mounted) return;
  final id = ref.read(currentSellerOrderProvider).id;
  if (id.isEmpty) return gAlert(context, 'Aucune commande', 'Choisissez d’abord la commande à préparer.');
  final r = await Backend.startOrderConversation(id, 'Bonjour, je vous écris au sujet de la préparation de la commande $id.');
  if (!context.mounted) return;
  if (r.error != null) return gAlert(context, 'Message non envoyé', r.error!);
  ref.read(selectedConversationProvider.notifier).set(r.id!);
  await ref.read(conversationsProvider.notifier).refresh();
  if (context.mounted) gOpen(context, '54');
}

String _ago(DateTime? d) {
  if (d == null) return '';
  final m = DateTime.now().difference(d).inMinutes;
  if (m < 1) return 'À l’instant';
  if (m < 60) return '$m min';
  if (m < 1440) return '${m ~/ 60} h';
  return '${m ~/ 1440} j';
}

TextStyle _t(double size, FontWeight w, Color c) => TextStyle(inherit: false, fontFamily: 'PlusJakartaSans', fontSize: size, fontWeight: w, color: c, textBaseline: TextBaseline.alphabetic);


/// Liste réelle des conversations (écran 52).
Widget conversationsPanel() => gP(24, 180, 342, 560, const ConversationsList(), show: !demoContent);

/// Liste des conversations réelles (téléphone et ordinateur).
class ConversationsList extends StatelessWidget {
  const ConversationsList({super.key, this.stay = false});

  /// Vrai dans la vue à deux volets : choisir une conversation change le volet de droite, sans ouvrir un nouvel écran.
  final bool stay;

  @override
  Widget build(BuildContext context) => Column(children: [
        const SupportPinnedTile(), // assistance Boutik-École, toujours en tête (rien si le serveur ne la connaît pas)
        Expanded(child: _list()),
      ]);

  Widget _list() => Consumer(builder: (context, ref, _) {
        final all = ref.watch(conversationsProvider);
        final hidden = ref.watch(archivedConversationsProvider).asData?.value ?? const <String>{};
        final showArchived = ref.watch(showArchivedProvider);
        final items = [for (final c in all) if (hidden.contains(c.id) == showArchived) c];
        final toggle = hidden.isEmpty && !showArchived
            ? null
            : TextButton(
                key: const Key('conversations-archived'),
                onPressed: () => ref.read(showArchivedProvider.notifier).toggle(),
                child: Text(showArchived ? 'Revenir aux conversations' : 'Conversations archivées (${hidden.length})'),
              );
        if (items.isEmpty && toggle != null) return Align(alignment: Alignment.topCenter, child: Padding(padding: const EdgeInsets.only(top: 40), child: toggle));
        if (items.isEmpty && Backend.ready) {
          switch (ref.watch(conversationsStatusProvider)) {
            case LoadStatus.loading:
              return const LoadingNote('Chargement de vos conversations…');
            case LoadStatus.failed:
              return RetryNote(message: 'Vos conversations ne peuvent pas être chargées pour le moment. Vérifiez votre connexion.', onRetry: () => ref.read(conversationsProvider.notifier).refresh());
            case LoadStatus.ok:
              break;
          }
        }
        if (items.isEmpty) {
          return Padding(
            padding: const EdgeInsets.only(top: 80, left: 16, right: 16),
            child: Align(
              alignment: Alignment.topCenter,
              child: Text('Aucune conversation pour le moment.\nOuvrez une commande ou une annonce, puis touchez « Contacter le vendeur ».', textAlign: TextAlign.center, style: _t(13, FontWeight.w500, const Color(0xFF57545F)).copyWith(height: 1.5)),
            ),
          );
        }
        final photos = ref.watch(conversationPhotosProvider).asData?.value ?? const <String, String>{};
        return ListView.separated(
          padding: EdgeInsets.zero,
          itemCount: items.length + (toggle == null ? 0 : 1),
          separatorBuilder: (_, _) => const Divider(height: 1, indent: 72, color: Color(0xFFF2EFF6)),
          itemBuilder: (context, i) {
            if (i == items.length) return toggle!;
            final c = items[i];
            return InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () {
                ref.read(selectedConversationProvider.notifier).set(c.id);
                if (!stay) gOpen(context, '53');
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                child: Row(children: [
                  PersonPhoto(name: c.otherName, url: photos[c.id], size: 48),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(c.otherName, maxLines: 1, overflow: TextOverflow.ellipsis, style: _t(13.5, FontWeight.w600, const Color(0xFF111015))),
                      const SizedBox(height: 3),
                      Text(c.orderNumber.isEmpty ? c.lastBody : 'Commande ${c.orderNumber} · ${c.lastBody}', maxLines: 1, overflow: TextOverflow.ellipsis, style: _t(11.5, c.unread > 0 ? FontWeight.w600 : FontWeight.w400, const Color(0xFF57545F))),
                    ]),
                  ),
                  const SizedBox(width: 8),
                  Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text(_ago(c.lastAt), style: _t(10.5, FontWeight.w400, const Color(0xFF57545F))),
                    const SizedBox(height: 6),
                    if (c.unread > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(color: const Color(0xFF6D4AFF), borderRadius: BorderRadius.circular(10)),
                        child: Text('${c.unread}', style: _t(11, FontWeight.w700, Colors.white)),
                      ),
                  ]),
                ]),
              ),
            );
          },
        );
      });
}

/// Titre de l'écran 53 : interlocuteur réel. Hors connexion, le nom d'exemple de la maquette est conservé.
Widget chatHeaderName(String demo) => gP(
      76, 70, 240, 26,
      Consumer(builder: (context, ref, _) {
        final c = ref.watch(selectedConversationItemProvider);
        final t = demoContent ? demo : (c?.otherName ?? 'Conversation');
        return Text(t, maxLines: 1, overflow: TextOverflow.ellipsis, style: _t(21, FontWeight.w700, const Color(0xFF111015)));
      }),
    );

Widget chatHeaderSub() => gP(
      76, 96, 240, 15,
      Consumer(builder: (context, ref, _) {
        final c = ref.watch(selectedConversationItemProvider);
        if (demoContent) return Text('En ligne', style: _t(12, FontWeight.w400, const Color(0xFF57545F)));
        return Text(c == null || c.listingTitle.isEmpty ? '' : 'À propos de « ${c.listingTitle} »', maxLines: 1, overflow: TextOverflow.ellipsis, style: _t(12, FontWeight.w400, const Color(0xFF57545F)));
      }),
    );

/// « Contacter le vendeur » : ouvre (ou retrouve) la conversation avec le vendeur du produit. Un compte est demandé à ce moment seulement.
Future<void> contactSeller(WidgetRef ref, BuildContext context, String productTitle, {String? message}) async {
  if (!Backend.ready) {
    gToast(context, 'La messagerie nécessite la connexion au serveur.');
    return;
  }
  if (!await requireLogin(context, ref, 'écrire au vendeur')) return;
  if (!context.mounted) return;
  final info = await Backend.listingContact(productTitle);
  if (!context.mounted) return;
  if (info == null) return gAlert(context, 'Annonce introuvable', 'Ce produit n’est plus disponible à la vente.');
  if (!info.hasSeller) {
    return gAlert(context, 'Produit de la plateforme', 'Ce produit est vendu directement par Boutik-École : il n’a pas de vendeur étudiant à qui écrire.');
  }
  final custom = (message ?? '').trim().isNotEmpty;
  if (!custom) {
    final existing = await _existingConversation(ref, (c) => c.orderNumber.isEmpty && c.listingTitle == productTitle);
    if (!context.mounted) return;
    if (existing != null) {
      ref.read(selectedConversationProvider.notifier).set(existing.id);
      return gOpen(context, '53');
    }
  }
  final body = !custom ? 'Bonjour, je vous contacte au sujet de « $productTitle ».' : 'À propos de « $productTitle » : ${message!.trim()}';
  final r = await Backend.startConversation(info.listingId, body);
  if (!context.mounted) return;
  if (r.error != null) return gAlert(context, 'Message non envoyé', r.error!);
  ref.read(selectedConversationProvider.notifier).set(r.id!);
  await ref.read(conversationsProvider.notifier).refresh();
  if (context.mounted) gOpen(context, '53');
}

/// Titre du produit de la dernière commande consultée (contexte des boutons « Contacter le vendeur »).
String viewedOrderProductTitle(WidgetRef ref) {
  final o = ref.read(viewedOrderProvider);
  return o.lines.isEmpty ? '' : o.lines.first.title;
}

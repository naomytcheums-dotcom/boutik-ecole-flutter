import 'package:flutter/material.dart' hide Text;
import '../i18n.dart' show Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../gen.dart';
import '../nav.dart';
import 'access.dart' show canOpen;
import 'decisions.dart' show cmsPagesProvider;
import 'guide_pages.dart' show helpResults, openHelpHit;
import 'auth.dart' show authProvider;
import 'backend.dart';
import 'messages.dart' show selectedConversationProvider;
import 'store.dart' show favoritesProvider, normText, productByTitle, selectedProductProvider;
import 'support_screens.dart' show openHelpTarget;
import 'talents.dart' show talentQueryProvider;

/// Recherches des écrans 49 (aide), 179 (guide), 52 (messages), 25b (mes listes) et 104 (carte de l'innovation) :
/// chaque saisie produit un vrai résultat (articles du guide, conversations, favoris, talents) ou dit qu'il n'y en a pas.

/// Articles d'aide : chacun ouvre l'écran qui réalise l'action décrite (« Contacter le support » : la demande d'aide réelle).
const helpArticles = <(String, String, String)>[
  ('Créer et publier une annonce', 'annonce produit vendre publier stock prix photo', '58'),
  ('Suivre ma commande', 'commande suivi livraison retrait code', '45'),
  ('Annuler une commande', 'annuler commande remboursement', '45'),
  ('Retirer ma commande au kiosque', 'retrait kiosque code six chiffres borne', '45'),
  ('Payer par Mobile Money', 'paiement orange money mobile money payer', '08'),
  ('S’inscrire à un hackathon', 'hackathon concours inscription équipe', '160'),
  ('Déposer un besoin de mission', 'mission besoin devis prestataire', '191'),
  ('Compléter mon dossier', 'profil dossier certification étudiant', '10'),
  ('Parrainer un ami', 'parrainage filleul gains code', '240'),
  ('Publier un reel', 'reel vidéo publication', '250'),
  ('Changer mon mot de passe', 'mot de passe sécurité compte connexion', '15'),
  ('Contacter le support', 'support aide réclamation problème', '49'),
];

/// Articles d'aide rédigés (ouverts dans l'application, sans quitter l'aide).
const _topicSearch = <(String, String, String)>[
  ('Commandes et livraisons', 'commande livraison retrait suivi colis réclamation', 'faq:commandes'),
  ('Paiements et remboursements', 'paiement rembourser remboursement mobile money orange mtn', 'faq:paiements'),
  ('Compte et sécurité', 'compte sécurité mot de passe code vérification', 'faq:compte'),
  ('Comment devenir vendeur ?', 'vendeur vendre boutique annonce', 'faq:vendeur'),
  ('Quels sont les délais de retrait ?', 'délai retrait prête commande', 'faq:retrait'),
];

List<(String, String, String)> searchHelp(String q) {
  final n = normText(q.trim());
  if (n.length < 2) return const [];
  final words = n.split(RegExp(r'\s+')).where((w) => w.length >= 2);
  return [for (final a in [...helpArticles, ..._topicSearch]) if (words.any((w) => normText('${a.$1} ${a.$2}').contains(w))) a];
}

/// Destination d'un résultat d'aide : la demande au support, un article rédigé, ou l'écran concerné s'il est ouvert au rôle du compte.
void openHelpResult(BuildContext context, (String, String, String) a) => _openHelpResult(context, a);

void _openHelpResult(BuildContext context, (String, String, String) a) {
  if (a.$3 == '49') return openHelpTarget(context, '/aide/contact');
  // « Mot de passe oublié » n'a pas de sens pour un compte connecté : l'article « Compte et sécurité » explique le changement de mot de passe.
  if (a.$3 == '15' && ProviderScope.containerOf(context).read(authProvider).current != null) return openHelpTarget(context, 'faq:compte');
  openHelpTarget(context, a.$3, fallback: a.$3 == '58' ? 'vendeur' : '');
}

Future<void> _sheet(BuildContext context, String title, List<Widget> items, String empty) => showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: ListView(shrinkWrap: true, children: [
          ListTile(title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700))),
          if (items.isEmpty) ListTile(title: Text(empty)),
          ...items,
        ]),
      ),
    );

/// 49 et 179 : articles d'aide correspondants ; chacun ouvre l'écran concerné (ou un article rédigé si l'écran n'est pas ouvert à ce compte).
Future<void> helpSearch(BuildContext context, String q) async {
  if (q.trim().length < 2) return gToast(context, 'Saisissez au moins 2 caractères.');
  final hits = helpResults(ProviderScope.containerOf(context).read(cmsPagesProvider), q);
  await _sheet(context, 'Aide : « ${q.trim()} »', [
    for (final h in hits.take(10))
      ListTile(leading: const Icon(Icons.help_outline), title: Text(h.title), subtitle: Text(h.snippet, maxLines: 2, overflow: TextOverflow.ellipsis), onTap: () {
        Navigator.of(context).pop();
        openHelpHit(context, h);
      }),
  ], 'Aucun article. Écrivez au support depuis « Contacter le support ».');
}

/// 52 : conversations réelles dont l'interlocuteur ou l'annonce correspond ; le résultat ouvre cette conversation.
Future<void> conversationSearch(BuildContext context, String q) async {
  if (q.trim().length < 2) return gToast(context, 'Saisissez au moins 2 caractères.');
  if (!Backend.ready) return gToast(context, 'Recherche disponible avec un compte connecté.');
  final rows = await Backend.conversationsOrNull();
  if (!context.mounted) return;
  if (rows == null) return gToast(context, 'Recherche impossible : vos conversations ne peuvent pas être lues pour le moment.');
  final n = normText(q.trim());
  final hits = [for (final c in rows) if (normText('${c['other_name'] ?? ''} ${c['listing_title'] ?? ''} ${c['order_number'] ?? ''} ${c['last_body'] ?? ''}').contains(n)) c];
  await _sheet(context, 'Conversations : « ${q.trim()} »', [
    for (final c in hits)
      ListTile(leading: const Icon(Icons.chat_bubble_outline), title: Text('${c['other_name'] ?? 'Conversation'}'), subtitle: Text('${c['listing_title'] ?? ''}'), onTap: () {
        ProviderScope.containerOf(context).read(selectedConversationProvider.notifier).set('${c['id']}');
        Navigator.of(context).pop();
        gOpen(context, '53');
      }),
  ], 'Aucune conversation ne correspond.');
}

/// 25b : favoris enregistrés dont le titre correspond ; chacun ouvre la fiche produit.
Future<void> favoritesSearch(BuildContext context, WidgetRef ref, String q) async {
  if (q.trim().length < 2) return gToast(context, 'Saisissez au moins 2 caractères.');
  final n = normText(q.trim());
  final hits = [for (final t in ref.read(favoritesProvider)) if (normText(t).contains(n)) t];
  await _sheet(context, 'Mes listes : « ${q.trim()} »', [
    for (final t in hits)
      ListTile(leading: const Icon(Icons.favorite_border), title: Text(t), onTap: () {
        Navigator.of(context).pop();
        ref.read(selectedProductProvider.notifier).select(productByTitle(t).title);
        gOpen(context, '05');
      }),
  ], 'Aucun favori ne correspond.');
}

/// 104 : recherche d'acteurs dans l'annuaire des talents (70).
void innovationMapSearch(BuildContext context, WidgetRef ref, String q) {
  if (q.trim().length < 2) return gToast(context, 'Saisissez au moins 2 caractères.');
  ref.read(talentQueryProvider.notifier).set(q.trim());
  gOpen(context, '70');
}

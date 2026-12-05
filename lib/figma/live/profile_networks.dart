import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../gen.dart' show gAlert, gDialog;
import '../i18n.dart' show Text;
import '../nav.dart' show gOpen;
import 'auth.dart' show requireLogin;

import 'integrations_widgets.dart' show intText, kAccent, kBad, kInk, kMuted;
import 'profile_links.dart';
import 'share.dart' show openUrl;
import 'talent_pages.dart' show PortfolioPage;

/// Réseaux et liens du profil : choix d'un réseau groupé par catégorie, saisie du lien, contrôle (https + domaine du réseau), enregistrement
/// serveur (`profiles.links` via `save_profile_links`), icône cliquable pour le propriétaire et les visiteurs. Un seul composant pour tous les profils.

class ProfileNetwork {
  const ProfileNetwork(this.id, this.name, this.category, this.hosts, this.icon, this.color, this.example);
  final String id, name, category, example;
  final List<String> hosts;
  final FaIconData icon;
  final Color color;

  bool matchesHost(String host) {
    final h = host.toLowerCase().replaceFirst(RegExp(r'^www\.'), '');
    return hosts.any((d) => h == d || h.endsWith('.$d'));
  }
}

const kNetworkCategories = ['Réseaux sociaux', 'Vidéo et direct', 'Messagerie', 'Pro et portfolio', 'Code'];

const kProfileNetworks = <ProfileNetwork>[
  ProfileNetwork('facebook', 'Facebook', 'Réseaux sociaux', ['facebook.com', 'fb.com', 'fb.me'], FontAwesomeIcons.facebookF, Color(0xFF1877F2), 'https://www.facebook.com/votre.page'),
  ProfileNetwork('instagram', 'Instagram', 'Réseaux sociaux', ['instagram.com'], FontAwesomeIcons.instagram, Color(0xFFE1306C), 'https://www.instagram.com/votre.compte'),
  ProfileNetwork('x', 'X', 'Réseaux sociaux', ['x.com', 'twitter.com'], FontAwesomeIcons.xTwitter, Color(0xFF111015), 'https://x.com/votre_compte'),
  ProfileNetwork('tiktok', 'TikTok', 'Réseaux sociaux', ['tiktok.com'], FontAwesomeIcons.tiktok, Color(0xFF111015), 'https://www.tiktok.com/@votre.compte'),
  ProfileNetwork('snapchat', 'Snapchat', 'Réseaux sociaux', ['snapchat.com'], FontAwesomeIcons.snapchat, Color(0xFFF2C500), 'https://www.snapchat.com/add/votre.compte'),
  ProfileNetwork('pinterest', 'Pinterest', 'Réseaux sociaux', ['pinterest.com'], FontAwesomeIcons.pinterestP, Color(0xFFE60023), 'https://www.pinterest.com/votre.compte'),
  ProfileNetwork('threads', 'Threads', 'Réseaux sociaux', ['threads.net', 'threads.com'], FontAwesomeIcons.threads, Color(0xFF111015), 'https://www.threads.net/@votre.compte'),
  ProfileNetwork('youtube', 'YouTube', 'Vidéo et direct', ['youtube.com', 'youtu.be'], FontAwesomeIcons.youtube, Color(0xFFD92D20), 'https://www.youtube.com/@votre.chaine'),
  ProfileNetwork('twitch', 'Twitch', 'Vidéo et direct', ['twitch.tv'], FontAwesomeIcons.twitch, Color(0xFF9146FF), 'https://www.twitch.tv/votre_chaine'),
  ProfileNetwork('whatsapp', 'WhatsApp', 'Messagerie', ['wa.me', 'whatsapp.com'], FontAwesomeIcons.whatsapp, Color(0xFF25D366), 'https://wa.me/237600000000'),
  ProfileNetwork('telegram', 'Telegram', 'Messagerie', ['t.me', 'telegram.me'], FontAwesomeIcons.telegram, Color(0xFF229ED9), 'https://t.me/votre_compte'),
  ProfileNetwork('linkedin', 'LinkedIn', 'Pro et portfolio', ['linkedin.com'], FontAwesomeIcons.linkedinIn, Color(0xFF0A66C2), 'https://www.linkedin.com/in/votre-profil'),
  ProfileNetwork('behance', 'Behance', 'Pro et portfolio', ['behance.net'], FontAwesomeIcons.behance, Color(0xFF1769FF), 'https://www.behance.net/votre-compte'),
  ProfileNetwork('dribbble', 'Dribbble', 'Pro et portfolio', ['dribbble.com'], FontAwesomeIcons.dribbble, Color(0xFFEA4C89), 'https://dribbble.com/votre-compte'),
  ProfileNetwork('medium', 'Medium', 'Pro et portfolio', ['medium.com'], FontAwesomeIcons.medium, Color(0xFF111015), 'https://medium.com/@votre-compte'),
  ProfileNetwork('github', 'GitHub', 'Code', ['github.com'], FontAwesomeIcons.github, Color(0xFF24292E), 'https://github.com/votre-compte'),
  ProfileNetwork('gitlab', 'GitLab', 'Code', ['gitlab.com'], FontAwesomeIcons.gitlab, Color(0xFFFC6D26), 'https://gitlab.com/votre-compte'),
];

/// Libellé réservé au lien « Site web » du profil (bouton Site web) : il n'apparaît pas parmi les icônes de réseaux.
const kWebsiteLabel = 'Site web';

bool isWebsiteLink(ProfileLink l) => l.label.trim().toLowerCase() == kWebsiteLabel.toLowerCase();

ProfileNetwork? networkForUrl(String url) {
  final host = Uri.tryParse(url)?.host ?? '';
  if (host.isEmpty) return null;
  for (final n in kProfileNetworks) {
    if (n.matchesHost(host)) return n;
  }
  return null;
}

/// Ajoute « https:// » quand l'adresse est collée sans protocole (ex. « instagram.com/moi ») ; une adresse « http:// » n'est pas modifiée (refusée plus loin).
String normalizeLinkInput(String raw) {
  final t = raw.trim();
  if (t.isEmpty || RegExp(r'^[a-zA-Z][a-zA-Z0-9+.-]*://').hasMatch(t) || t.contains(' ')) return t;
  return RegExp(r'^[^/\s]+\.[^/\s]{2,}(/.*)?$').hasMatch(t) ? 'https://$t' : t;
}

/// Erreur d'une adresse saisie pour [network] (null : valide) : https:// obligatoire (mêmes règles que le serveur) et domaine du réseau choisi.
String? networkLinkError(ProfileNetwork? network, String url) {
  final base = profileLinkError('', url);
  if (base != null) return base;
  final host = Uri.tryParse(url)?.host ?? '';
  if (host.isEmpty || !host.contains('.')) return 'Cette adresse n’est pas valide.';
  if (network != null && !network.matchesHost(host)) return 'Cette adresse n’est pas celle de ${network.name} (attendu : ${network.hosts.first}).';
  return null;
}

class NetworkBadge extends StatelessWidget {
  const NetworkBadge({super.key, this.network, this.size = 26, this.host = ''});
  final ProfileNetwork? network;
  final double size;
  final String host;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: network?.color ?? kAccent, borderRadius: BorderRadius.circular(size * .31)),
        child: network == null ? Icon(Icons.link_rounded, size: size * .62, color: Colors.white) : FaIcon(network!.icon, size: size * .56, color: network!.id == 'snapchat' ? kInk : Colors.white),
      );
}

/// Contenu de la feuille « Ajouter un réseau ».
class _NetworkSheet extends StatelessWidget {
  const _NetworkSheet({required this.linked});
  final Set<String> linked;

  @override
  Widget build(BuildContext context) {
    Widget tile(ProfileNetwork n) => Semantics(
          button: true,
          label: n.name,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => Navigator.pop(context, n),
            child: SizedBox(
              width: 76,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Stack(clipBehavior: Clip.none, children: [
                  NetworkBadge(network: n, size: 44),
                  if (linked.contains(n.id)) const Positioned(right: -4, top: -4, child: CircleAvatar(radius: 8, backgroundColor: Colors.white, child: Icon(Icons.check_circle, size: 16, color: Color(0xFF0F7A52)))),
                ]),
                const SizedBox(height: 4),
                Text(n.name, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: intText(11.5, weight: FontWeight.w600)),
              ]),
            ),
          ),
        );
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .88),
        child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(20, 16, 20, 14), children: [
          Text('Ajouter un réseau', style: intText(17, weight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text('Choisissez le réseau, collez le lien de votre compte : son icône s’affiche à côté de « Liens », sur votre profil, pour tous ceux qui le consultent.', style: intText(12.5, color: kMuted, height: 1.4)),
          for (final cat in kNetworkCategories) ...[
            Padding(padding: const EdgeInsets.only(top: 16, bottom: 8), child: Text(cat, style: intText(13, weight: FontWeight.w700))),
            Wrap(spacing: 8, runSpacing: 12, children: [for (final n in kProfileNetworks) if (n.category == cat) tile(n)]),
          ],
          Padding(padding: const EdgeInsets.only(top: 16, bottom: 4), child: Text('Autres', style: intText(13, weight: FontWeight.w700))),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const NetworkBadge(size: 40),
            title: Text('Autre lien (Drive, blog, boutique…)', style: intText(13.5, weight: FontWeight.w600)),
            onTap: () => Navigator.pop(context, 'other'),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Container(width: 40, height: 40, decoration: BoxDecoration(color: const Color(0xFFF4F3F6), borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.link_rounded, color: kInk)),
            title: Text('Lier un compte en un clic', style: intText(13.5, weight: FontWeight.w600)),
            subtitle: Text('Facebook, Instagram, TikTok, LinkedIn… : connexion officielle, disponible quand le fournisseur est configuré.', style: intText(11.5, color: kMuted)),
            onTap: () => Navigator.pop(context, 'connect'),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Container(width: 40, height: 40, decoration: BoxDecoration(color: const Color(0xFFF4F3F6), borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.edit_note_rounded, color: kInk)),
            title: Text('Gérer tous mes liens', style: intText(13.5, weight: FontWeight.w600)),
            onTap: () => Navigator.pop(context, 'manage'),
          ),
        ]),
      ),
    );
  }
}

/// « + » du profil : liste des réseaux par catégorie, puis saisie et enregistrement du lien.
Future<void> addNetworkLink(BuildContext context, WidgetRef ref) async {
  if (!await requireLogin(context, ref, 'ajouter un lien à votre profil') || !context.mounted) return;
  final List<ProfileLink> current;
  try {
    current = await ref.read(savedProfileLinksProvider.future);
  } catch (_) {
    if (context.mounted) await gAlert(context, 'Liens indisponibles', 'Vos liens actuels n’ont pas pu être lus : rien n’a été modifié pour ne pas les écraser. Réessayez.');
    return;
  }
  if (!context.mounted) return;
  final linkedIds = {for (final l in current) if (networkForUrl(l.url) != null) networkForUrl(l.url)!.id};
  final pick = await showModalBottomSheet<Object>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    constraints: const BoxConstraints(maxWidth: 520),
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => _NetworkSheet(linked: linkedIds),
  );
  if (pick == null || !context.mounted) return;
  if (pick == 'manage') return gOpen(context, '271');
  if (pick == 'connect') return gOpen(context, 'P5');
  final network = pick is ProfileNetwork ? pick : null;
  final existing = network == null ? null : current.where((l) => networkForUrl(l.url)?.id == network.id).firstOrNull;
  final url = await _askLink(context, title: network == null ? 'Ajouter un lien' : network.name, network: network, initial: existing?.url ?? '', hint: network?.example ?? 'https://…');
  if (url == null || !context.mounted) return;
  if (current.any((l) => l.url == url && l != existing)) return gAlert(context, 'Lien déjà enregistré', 'Cette adresse figure déjà dans vos liens.');
  if (existing == null && current.length >= 12) return gAlert(context, 'Trop de liens', 'Un profil peut afficher 12 liens au maximum : supprimez-en un depuis « Gérer tous mes liens ».');
  final label = network?.name ?? (Uri.tryParse(url)?.host.replaceFirst('www.', '') ?? 'Lien');
  final next = [for (final l in current) if (l == existing) ProfileLink(label, url) else l, if (existing == null) ProfileLink(label, url)];
  await saveAllProfileLinks(context, ref, next, existing == null ? 'Lien ajouté : l’icône est sur votre profil.' : 'Lien modifié.');
}

/// Fenêtre de saisie d'un lien : contrôle à la validation (adresse https, domaine du réseau), message d'erreur sous le champ.
Future<String?> _askLink(BuildContext context, {required String title, ProfileNetwork? network, String initial = '', String hint = 'https://…', String? intro, String submit = 'OK'}) {
  final ctrl = TextEditingController(text: initial);
  String? error;
  return gDialog<String>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setS) {
        void ok() {
          final url = normalizeLinkInput(ctrl.text);
          final err = networkLinkError(network, url);
          if (err != null) return setS(() => error = err);
          Navigator.pop(ctx, url);
        }

        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          title: Row(children: [
            if (network != null) ...[NetworkBadge(network: network, size: 30), const SizedBox(width: 10)],
            Expanded(child: Text(title, style: intText(16, weight: FontWeight.w700))),
          ]),
          content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (intro != null) Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(intro, style: intText(12.5, color: kMuted, height: 1.4))),
            TextField(
              controller: ctrl,
              autofocus: true,
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.done,
              onChanged: (_) => error == null ? null : setS(() => error = null),
              onSubmitted: (_) => ok(),
              decoration: InputDecoration(labelText: 'Collez le lien (https://…)', hintText: hint, errorText: error, errorMaxLines: 3, border: const OutlineInputBorder(), isDense: true),
              style: intText(14),
            ),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Annuler', style: intText(13.5, color: kMuted))),
            FilledButton(style: FilledButton.styleFrom(backgroundColor: kInk, shape: const StadiumBorder()), onPressed: ok, child: Text(submit)),
          ],
        );
      },
    ),
  );
}

/// Liste complète des liens (au-delà des icônes visibles) : ouverture au toucher, pour le propriétaire comme pour les visiteurs.
Future<void> showAllProfileLinks(BuildContext context, List<ProfileLink> links) => showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      constraints: const BoxConstraints(maxWidth: 520),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(20, 16, 20, 14), children: [
          Text('Liens', style: intText(17, weight: FontWeight.w800)),
          const SizedBox(height: 8),
          for (final l in links)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: NetworkBadge(network: networkForUrl(l.url), size: 36),
              title: Text(l.label.isEmpty ? l.host : l.label, style: intText(14, weight: FontWeight.w600)),
              subtitle: Text(l.host, style: intText(12, color: kMuted)),
              onTap: () {
                Navigator.pop(ctx);
                openUrl(context, l.url);
              },
            ),
        ]),
      ),
    );

/// Lien « Site web » enregistré (propriétaire : ses liens ; visiteur : ceux de la personne consultée).
final profileWebsiteProvider = Provider.autoDispose.family<AsyncValue<String>, String>((ref, userId) {
  final links = userId.isEmpty ? ref.watch(savedProfileLinksProvider) : ref.watch(publicProfileLinksProvider(userId));
  return links.whenData((l) => l.where(isWebsiteLink).map((e) => e.url).firstOrNull ?? '');
});

/// Texte du bouton « Site web » : le nom de domaine du site quand il est enregistré, sinon « Site web ↗ ».
class ProfileWebsiteLabel extends ConsumerWidget {
  const ProfileWebsiteLabel({super.key, this.userId = ''});
  final String userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final url = ref.watch(profileWebsiteProvider(userId)).value ?? '';
    final host = url.isEmpty ? '' : (Uri.tryParse(url)?.host.replaceFirst('www.', '') ?? '');
    return Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(host.isEmpty ? '$kWebsiteLabel ↗' : '$host ↗', maxLines: 1, style: const TextStyle(fontFamily: 'PlusJakartaSans', fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF120F14))),
      ),
    );
  }
}

enum _SiteAction { save, open, remove, portfolio }

/// Bouton « Site web » du profil. Propriétaire : fenêtre de saisie du lien (enregistrement réel, affichage direct dans le bouton, ouverture au toucher).
/// Visiteur : ouvre le site de la personne ; sans site enregistré, son portfolio (comportement d'avant).
Future<void> onProfileWebsiteTap(BuildContext context, WidgetRef ref, {String userId = '', String ownerName = ''}) async {
  final other = userId.isNotEmpty;
  if (other) {
    final r = await ref.read(publicProfileLinksProvider(userId).future).then<String?>((l) => l.where(isWebsiteLink).map((e) => e.url).firstOrNull, onError: (_) => null);
    if (!context.mounted) return;
    if (r != null && r.isNotEmpty) return openUrl(context, r);
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PortfolioPage(userId: userId, ownerName: ownerName)));
    return;
  }
  if (!await requireLogin(context, ref, 'enregistrer votre site web') || !context.mounted) return;
  final List<ProfileLink> all;
  try {
    all = await ref.read(savedProfileLinksProvider.future);
  } catch (_) {
    if (context.mounted) await gAlert(context, 'Site web indisponible', 'Vos liens actuels n’ont pas pu être lus : rien n’a été modifié. Réessayez.');
    return;
  }
  if (!context.mounted) return;
  final current = all.where(isWebsiteLink).firstOrNull;
  final ctrl = TextEditingController(text: current?.url ?? '');
  String? error;
  final res = await gDialog<(_SiteAction, String)>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setS) {
        void save() {
          final url = normalizeLinkInput(ctrl.text);
          final err = networkLinkError(null, url);
          if (err != null) return setS(() => error = err);
          Navigator.pop(ctx, (_SiteAction.save, url));
        }

        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          title: Text('Votre site web', style: intText(16, weight: FontWeight.w700)),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Collez le lien de votre portfolio ou de votre site : il s’affiche dans le bouton « Site web » de votre profil et s’ouvre au toucher, pour vous comme pour les visiteurs.', style: intText(12.5, color: kMuted, height: 1.4)),
              const SizedBox(height: 12),
              TextField(
                controller: ctrl,
                autofocus: true,
                keyboardType: TextInputType.url,
                textInputAction: TextInputAction.done,
                onChanged: (_) => error == null ? null : setS(() => error = null),
                onSubmitted: (_) => save(),
                decoration: InputDecoration(labelText: 'Lien du site (https://…)', hintText: 'https://mon-portfolio.com', errorText: error, errorMaxLines: 3, border: const OutlineInputBorder(), isDense: true),
                style: intText(14),
              ),
              Align(alignment: Alignment.centerLeft, child: TextButton(onPressed: () => Navigator.pop(ctx, (_SiteAction.portfolio, '')), child: Text('Voir mon portfolio', style: intText(12.5, weight: FontWeight.w700, color: kAccent)))),
            ]),
          ),
          actionsOverflowButtonSpacing: 4,
          actions: [
            if (current != null) TextButton(onPressed: () => Navigator.pop(ctx, (_SiteAction.remove, '')), child: Text('Retirer', style: intText(13.5, weight: FontWeight.w700, color: kBad))),
            if (current != null) TextButton(onPressed: () => Navigator.pop(ctx, (_SiteAction.open, current.url)), child: Text('Ouvrir', style: intText(13.5, weight: FontWeight.w700))),
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Annuler', style: intText(13.5, color: kMuted))),
            FilledButton(style: FilledButton.styleFrom(backgroundColor: kInk, shape: const StadiumBorder()), onPressed: save, child: Text('Enregistrer')),
          ],
        );
      },
    ),
  );
  if (res == null || !context.mounted) return;
  switch (res.$1) {
    case _SiteAction.open:
      return openUrl(context, res.$2);
    case _SiteAction.portfolio:
      await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const PortfolioPage()));
      return;
    case _SiteAction.remove:
      final ok = await saveAllProfileLinks(context, ref, [for (final l in all) if (!isWebsiteLink(l)) l], 'Site web retiré.');
      if (ok) ref.invalidate(profileWebsiteProvider);
    case _SiteAction.save:
      final others = [for (final l in all) if (!isWebsiteLink(l)) l];
      if (others.any((l) => l.url == res.$2)) return gAlert(context, 'Lien déjà enregistré', 'Cette adresse figure déjà dans vos liens : retirez-la d’abord de la liste, ou choisissez une autre adresse.');
      if (current == null && all.length >= 12) return gAlert(context, 'Trop de liens', 'Un profil peut afficher 12 liens au maximum : supprimez-en un depuis « Gérer tous mes liens ».');
      await saveAllProfileLinks(context, ref, [...others, ProfileLink(kWebsiteLabel, res.$2)], 'Site web enregistré.');
  }
}

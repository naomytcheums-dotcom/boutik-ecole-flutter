import 'package:flutter/material.dart' hide Text;
import '../i18n.dart' show Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../nav.dart';
import 'backend.dart';
import 'auth.dart';
import 'premium_pub.dart';
import 'interests.dart' show forYouFeedProvider;
import 'reels.dart';
import 'social_posts.dart';
export 'profile_covers.dart' show FeaturedVideo, profileCoversProvider;

/// Fil du réseau social (écran 244), connecté au serveur : publications réelles, j'aime, enregistrement, commentaires, publication
/// d'une photo ou d'une vidéo, et filtres. Aucune publication de maquette n'est affichée ; sans publication, un état vide explicite.

const _ink = Color(0xFF111015);
const _grey = Color(0xFF57545F);
TextStyle _st(double size, {FontWeight w = FontWeight.w500, Color c = _ink}) => TextStyle(fontFamily: 'PlusJakartaSans', fontSize: size, fontWeight: w, color: c);

class CircleTab extends Notifier<int> {
  @override
  int build() => 0;
  void set(int v) => state = v;
}

/// Onglet choisi : 0 Pour toi · 1 Abonnements · 2 Vidéos · 3 Boutique · autres : tout.
final circleTabProvider = NotifierProvider<CircleTab, int>(CircleTab.new);

/// Publications du compte qui attendent la validation du département (ou ont été masquées) : invisibles dans le fil tant qu'elles ne sont pas validées.
final myPendingPostsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  if (ref.watch(authProvider.select((a) => a.current == null))) return const [];
  final r = await Backend.rpc('my_posts_status', {'p_limit': 20});
  if (r.error != null || r.data is! List) return const [];
  return [for (final x in r.data as List) Map<String, dynamic>.from(x as Map)];
}, retry: (_, _) => null);

/// Bandeau « Mes publications en attente » au-dessus du fil : visible seulement s'il y en a ; ouvre le détail avec le motif d'un éventuel masquage.
class PendingPostsBanner extends ConsumerWidget {
  const PendingPostsBanner({super.key, this.compact = false});

  /// Version basse (sur le profil, entre les liens et les vidéos).
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rows = ref.watch(myPendingPostsProvider).value ?? const [];
    if (rows.isEmpty) return const SizedBox.shrink();
    final waiting = rows.where((r) => r['status'] == 'pending').length;
    final hidden = rows.length - waiting;
    final label = [
      if (waiting > 0) '$waiting publication${waiting > 1 ? 's' : ''} en attente de validation',
      if (hidden > 0) '$hidden masquée${hidden > 1 ? 's' : ''}',
    ].join(' · ');
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => showModalBottomSheet<void>(
        context: context,
        backgroundColor: Colors.white,
        isScrollControlled: true,
        builder: (ctx) => SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.7),
            child: ListView(padding: const EdgeInsets.fromLTRB(20, 18, 20, 20), shrinkWrap: true, children: [
              Text('Mes publications en attente', style: _st(16, w: FontWeight.w700)),
              const SizedBox(height: 6),
              Text('Une publication d’un compte non certifié est visible dans le fil après validation par l’équipe.', style: _st(12.5, c: _grey).copyWith(height: 1.45)),
              const SizedBox(height: 10),
              for (final r in rows)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${r['text']}'.isEmpty ? (r['media_kind'] == 'video' ? 'Vidéo' : 'Publication') : '${r['text']}', maxLines: 2, overflow: TextOverflow.ellipsis, style: _st(13.5, w: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(r['status'] == 'pending' ? 'En attente de validation' : 'Masquée${'${r['note'] ?? ''}'.isEmpty ? '' : ' : ${r['note']}'}', style: _st(12, c: r['status'] == 'pending' ? const Color(0xFFB26A00) : const Color(0xFFB3261E))),
                  ]),
                ),
            ]),
          ),
        ),
      ),
      child: Container(
        margin: EdgeInsets.symmetric(vertical: compact ? 0 : 6),
        padding: EdgeInsets.symmetric(horizontal: 14, vertical: compact ? 6 : 11),
        decoration: BoxDecoration(color: const Color(0xFFFFF1D6), borderRadius: BorderRadius.circular(14)),
        child: Row(children: [
          const Icon(Icons.hourglass_top_rounded, size: 16, color: Color(0xFFB26A00)),
          const SizedBox(width: 8),
          Expanded(child: Text(label, style: _st(12.5, w: FontWeight.w600, c: const Color(0xFF7A4A00)))),
          const Icon(Icons.chevron_right, size: 18, color: Color(0xFF7A4A00)),
        ]),
      ),
    );
  }
}

/// Publications visibles selon l'onglet. « Abonnements » ne garde que les auteurs réellement suivis
/// (`engagements.follow`) ou dont on suit la boutique ; `following` vaut null tant que la liste n'est pas lue.
List<Reel> filterCircle(List<Reel> all, int tab, {Set<String>? following}) => switch (tab) {
      1 => [for (final r in all) if (following?.contains(r.authorId) ?? false) r],
      2 => [for (final r in all) if (r.video) r],
      3 => [for (final r in all) if (r.listing.isNotEmpty) r],
      _ => all,
    };

class CircleFeed extends ConsumerWidget {
  const CircleFeed({super.key, this.width = 350, this.height = 560, this.focusPostId = '', this.header = const []});
  final double width, height;

  /// Histoires et filtres : ils défilent avec le fil au lieu de rester figés au-dessus des publications.
  final List<Widget> header;

  /// Publication visée par un lien partagé (`?post=<id>`) : remontée en tête du fil si elle s'y trouve, sinon ignorée.
  final String focusPostId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = ref.watch(reelsProvider);
    final failed = ref.watch(reelsLoadErrorProvider);
    final tab = ref.watch(circleTabProvider);
    final followingProfiles = ref.watch(followingIdsProvider);
    final shopOwners = ref.watch(followedShopOwnersProvider).asData?.value ?? const <String>{};
    final following = followingProfiles == null ? null : {...followingProfiles, ...shopOwners};
    Widget framed(Widget body) => header.isEmpty ? body : SizedBox(width: width, height: height, child: ListView(padding: const EdgeInsets.only(bottom: 120), children: [...header, body]));
    Widget note(String t, {String? action, VoidCallback? onTap}) => framed(Column(mainAxisSize: MainAxisSize.min, children: [
          SizedBox(width: width, child: const PendingPostsBanner()),
          Container(
          width: width,
          height: 260,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(t, textAlign: TextAlign.center, style: _st(13, c: _grey).copyWith(height: 1.5)),
            if (action != null) ...[
              const SizedBox(height: 14),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onTap,
                child: Container(padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11), decoration: const BoxDecoration(color: _ink), child: Text(action, style: _st(13, w: FontWeight.w600, c: Colors.white))),
              ),
            ],
          ]),
        ),
        ]));
    if (all == null) {
      if (failed) return note('Les publications ne peuvent pas être chargées pour le moment.', action: 'Réessayer', onTap: () => ref.read(reelsProvider.notifier).retry());
      return note('Chargement des publications…');
    }
    if (tab == 1 && following == null) return note('Chargement des abonnements…');
    var list = filterCircle(all, tab, following: following);
    if (tab == 4) {
      final mine = ref.watch(forYouFeedProvider);
      if (mine.hasError) return note('${mine.error}'.replaceFirst('Exception: ', ''), action: 'Réessayer', onTap: () => ref.invalidate(forYouFeedProvider));
      final posts = mine.asData?.value;
      if (posts == null) return note('Chargement des publications…');
      if (posts.isEmpty) return note('Aucune publication ne correspond encore à vos centres d’intérêt.', action: 'Mes centres d’intérêt', onTap: () => GoRouter.of(context).push('/mes-interets'));
      final known = {for (final r in all) r.id: r};
      final missing = [for (final r in posts) if (!known.containsKey(r.id)) r];
      if (missing.isNotEmpty) {
        // le cœur, l'enregistrement et les commentaires agissent sur le fil commun : les publications ciblées y sont ajoutées
        WidgetsBinding.instance.addPostFrameCallback((_) {
          for (final r in missing) {
            ref.read(reelsProvider.notifier).ensure(r);
          }
        });
      }
      list = [for (final r in posts) known[r.id] ?? r];
    }
    if (list.isEmpty) {
      if (tab == 1) {
        return note(following!.isEmpty ? 'Vous ne suivez personne pour le moment.\nSuivez un créateur pour retrouver ses publications ici.' : 'Aucune publication récente des créateurs que vous suivez.', action: 'Découvrir', onTap: () => gOpen(context, '251'));
      }
      if (tab == 3 && all.isNotEmpty) return note('Aucune publication liée à une boutique pour le moment.', action: 'Publier', onTap: () => publishPost(context, ref));
      return note(all.isEmpty ? 'Aucune publication pour le moment.\nSoyez le premier à partager une photo ou une vidéo.' : 'Aucune publication dans cette catégorie.', action: 'Publier', onTap: () => publishPost(context, ref));
    }
    if (focusPostId.isNotEmpty) {
      final target = list.where((r) => r.id == focusPostId).firstOrNull;
      if (target != null) list = [target, ...list.where((r) => r.id != focusPostId)];
    }
    final canMore = ref.read(reelsProvider.notifier).canLoadMore;
    // publicités validées, toujours marquées « Sponsorisé » : une après la 2e publication, une après la 5e
    final ads = tab == 0 ? ref.watch(adFeedProvider) : const <Map<String, dynamic>>[];
    final items = <Object>[];
    for (var k = 0; k < list.length; k++) {
      items.add(list[k]);
      if (k == 1 && ads.isNotEmpty) items.add(ads[0]);
      if (k == 4 && ads.length > 1) items.add(ads[1]);
    }
    return SizedBox(
      width: width,
      height: height,
      child: ListView.separated(
        padding: const EdgeInsets.only(bottom: 120),
        itemCount: items.length + 1 + (canMore ? 1 : 0),
        separatorBuilder: (_, _) => const SizedBox(height: 16),
        itemBuilder: (_, i) {
          if (i == 0) {
            return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              ...header,
              Semantics(
                button: true,
                label: 'Nouvelle publication',
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => publishPost(context, ref),
                  child: Container(
                    height: 48,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), border: Border.all(color: const Color(0xFFECE8F2))),
                    child: Row(children: [
                      Expanded(child: Text('Quoi de neuf ?', style: _st(13.5, c: _grey))),
                      const Icon(Icons.add_photo_alternate_outlined, size: 22, color: _ink),
                    ]),
                  ),
                ),
              ),
              const PendingPostsBanner(),
            ]);
          }
          if (i > items.length) return const _MoreButton();
          final it = items[i - 1];
          if (it is Map<String, dynamic>) return SponsoredCard(key: ValueKey('ad-${it['id']}'), ad: it);
          final post = it as Reel;
          return PostCard(key: ValueKey('post-${post.id}'), post: post, index: all.indexWhere((r) => r.id == post.id));
        },
      ),
    );
  }
}

/// Filtres du fil : « Pour toi », « Abonnements », « Vidéos », « Boutiques », « Mon domaine » ; puis l'accès à mon profil.
class CircleTabs extends ConsumerWidget {
  const CircleTabs({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab = ref.watch(circleTabProvider);
    return SizedBox(
      height: 36,
      child: ListView(scrollDirection: Axis.horizontal, children: [
        for (final (i, label) in const ['Pour toi', 'Abonnements', 'Vidéos', 'Boutiques', 'Mon domaine'].indexed)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Semantics(
              button: true,
              selected: tab == i,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => ref.read(circleTabProvider.notifier).set(i),
                child: Container(
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(color: tab == i ? _ink : Colors.white, borderRadius: BorderRadius.circular(18)),
                  child: Text(label, style: _st(11.5, w: tab == i ? FontWeight.w600 : FontWeight.w400, c: tab == i ? Colors.white : _ink)),
                ),
              ),
            ),
          ),
        Semantics(
          button: true,
          child: GestureDetector(
            key: const Key('circle-mon-profil'),
            behavior: HitTestBehavior.opaque,
            onTap: () => gOpen(context, '247'),
            child: Container(
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: _ink)),
              child: Text('Mon profil', style: _st(11.5, w: FontWeight.w600)),
            ),
          ),
        ),
      ]),
    );
  }
}

/// « Voir plus » : page suivante du fil par curseur (date, identifiant), sans doublon.
class _MoreButton extends ConsumerStatefulWidget {
  const _MoreButton();
  @override
  ConsumerState<_MoreButton> createState() => _MoreButtonState();
}

class _MoreButtonState extends ConsumerState<_MoreButton> {
  bool _busy = false;

  Future<void> _more() async {
    if (_busy) return;
    setState(() => _busy = true);
    await ref.read(reelsProvider.notifier).loadMore();
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _more,
        child: Container(
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: Colors.white, border: Border.all(color: const Color(0xFFECE8F2))),
          child: _busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : Text('Voir plus', style: _st(13, w: FontWeight.w600)),
        ),
      );
}

// Les trois couvertures du profil (écran 10) : composant commun à tous les profils, dans profile_covers.dart.

/// Supprime du stockage public l'ancien fichier d'une couverture remplacée ou retirée (chemin renvoyé par le serveur, vide s'il est encore utilisé ailleurs).
Future<void> purgeReplacedPostMedia(Object? path) async {
  final p = '${path ?? ''}';
  if (p.length > 4 && !p.startsWith('{') && !p.startsWith('[')) await Backend.removeFile('post-media', p);
}


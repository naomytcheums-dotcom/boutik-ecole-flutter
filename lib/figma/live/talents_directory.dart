import 'profile_dossier.dart' show inviterDansMonEquipe;
import 'innovations_screens.dart' show UserLevelBadge;
import 'talent_pages.dart' show PortfolioPage;
import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../i18n.dart' show Text;
import '../nav.dart' show gOpen;
import 'desktop_pages.dart' show WidePage, wideButton, wideCard, wideSearch, wideStyle;
import 'auth.dart';
import 'backend.dart';
import 'home_live.dart' show LiveTalent, TalentAvatar;
import 'l8_common.dart';
import 'talents.dart';
import 'lists.dart' show iutFiliereSearch;
import 'reels.dart' show followingIdsProvider;
import 'social_listes.dart' show toggleFollowUser;

/// Liste des talents (écran 70) : défilante, lue et filtrée par le serveur (recherche et catégorie), avec ouverture du profil
/// (et du portfolio) de la personne et proposition de mission. Aucune disponibilité n'est affichée pour un vrai profil : le serveur n'en fournit pas.
class TalentsDirectory extends ConsumerWidget {
  const TalentsDirectory({super.key, this.width = 342, this.height = 484});
  final double width, height;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!Backend.ready) {
      final demo = ref.watch(visibleTalentsProvider);
      if (demo.isEmpty) return l8Note(width, 'Aucun talent ne correspond à votre recherche.', height: height);
      return SizedBox(
        width: width,
        height: height,
        child: ListView.separated(
          padding: const EdgeInsets.only(bottom: 90),
          itemCount: demo.length,
          separatorBuilder: (_, _) => const Divider(height: 1, thickness: 1, color: Color(0xFFF2EFF6)),
          itemBuilder: (_, i) => _TalentTile(
            name: demo[i].name,
            sub: demo[i].sub,
            avatar: TalentAvatar(demoIndex: i),
            status: demo[i].showStatus ? (demo[i].available ? 'Disponible' : 'Occupée') : null,
            available: demo[i].available,
            onTap: () => talentDialog(context, ref, demo[i]),
            onPropose: () => talentDialog(context, ref, demo[i]),
          ),
        ),
      );
    }
    if (ref.watch(authProvider.select((a) => a.current == null))) {
      return l8Note(width, 'Connectez-vous pour découvrir les talents.', height: height, action: 'Se connecter', onAction: () => requireLogin(context, ref, 'découvrir les talents'));
    }
    final async = ref.watch(talentSearchProvider);
    final limit = ref.watch(talentLimitProvider);
    // le secteur se choisit au-dessus de la liste, y compris quand elle est vide
    const barre = 56.0;
    final resultats = async.when(
      loading: () => l8Note(width, 'Recherche des talents…', height: height - barre),
      error: (_, _) => l8Note(width, 'Les talents ne peuvent pas être chargés pour le moment.', height: height - barre, action: 'Réessayer', onAction: () => ref.invalidate(talentSearchProvider)),
      data: (list) {
        if (list.isEmpty) {
          final filtered = ref.read(talentQueryProvider).trim().isNotEmpty || ref.read(talentTabProvider) != 0;
          return l8Note(width, filtered ? 'Aucun talent ne correspond à votre recherche.' : 'Aucun talent à présenter pour le moment.\nLes étudiants qui complètent leur profil apparaissent ici.', height: height - barre);
        }
        final canMore = list.length >= limit && limit < 50;
        return SizedBox(
          width: width,
          height: height - barre,
          child: ListView.separated(
            padding: const EdgeInsets.only(bottom: 90),
            itemCount: list.length + 1,
            separatorBuilder: (_, _) => const SizedBox(height: 14),
            itemBuilder: (_, i) {
              if (i == list.length) {
                if (canMore) return Padding(padding: const EdgeInsets.only(top: 14), child: Center(child: l8Pill('Voir plus de talents', onTap: () => ref.read(talentLimitProvider.notifier).more())));
                if (list.length >= 50) return Padding(padding: const EdgeInsets.all(16), child: Text('Les 50 premiers résultats sont affichés : précisez votre recherche pour affiner.', textAlign: TextAlign.center, style: l8St(11.5, c: l8Grey)));
                return const SizedBox.shrink();
              }
              final t = list[i];
              return _TalentCard(
                t: t,
                aspect: 4 / 3,
                onOpen: () => GoRouter.of(context).push('/etudiant/${t.id}'),
                action: _action(context, ref, _asTalent(t)),
              );
            },
          ),
        );
      },
    );
    return SizedBox(
      width: width,
      height: height,
      child: Column(children: [
        SizedBox(height: barre, child: Align(alignment: Alignment.topCenter, child: TalentFiliereFilter(width: width))),
        Expanded(child: resultats),
      ]),
    );
  }

  Talent _asTalent(LiveTalent t) => Talent(t.name, t.department, t.skills, '', showStatus: false, avatarUrl: t.avatarUrl, userId: t.id, certified: t.certified);
}

class _TalentTile extends StatelessWidget {
  const _TalentTile({required this.name, required this.sub, required this.avatar, required this.onTap, required this.onPropose, this.certified = false, this.status, this.available = true, this.action});
  final (String, VoidCallback)? action;
  final String name, sub;
  final Widget avatar;
  final bool certified, available;
  final String? status;
  final VoidCallback onTap, onPropose;

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(children: [
            SizedBox(width: 50, height: 50, child: avatar),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Flexible(child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: l8St(13.5, w: FontWeight.w600))),
                  if (certified) const Padding(padding: EdgeInsets.only(left: 4), child: Icon(Icons.verified, size: 14, color: Color(0xFF2F6BFF))),
                ]),
                const SizedBox(height: 2),
                Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: l8St(11.5, c: l8Grey)),
                if (status != null) Padding(padding: const EdgeInsets.only(top: 3), child: Text(status!, style: l8St(11, w: FontWeight.w600, c: available ? const Color(0xFF0F7A52) : const Color(0xFF8F5400)))),
              ]),
            ),
            const SizedBox(width: 8),
            l8Pill(action?.$1 ?? 'Proposer', onTap: action?.$2 ?? onPropose),
          ]),
        ),
      );
}

/// « 12 talents » (« 1 talent ») : le nombre de résultats lus par le serveur ; en démonstration, les talents disponibles de la maquette.
class TalentsCount extends ConsumerWidget {
  const TalentsCount({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    String plural(int n) => '$n talent${n > 1 ? 's' : ''}';
    if (!Backend.ready) {
      final n = ref.watch(visibleTalentsProvider).where((t) => t.showStatus ? t.available : true).length;
      return Text('${plural(n)} disponibles', style: l8St(15, w: FontWeight.w700));
    }
    final list = ref.watch(talentSearchProvider).asData?.value;
    if (list == null) return const SizedBox.shrink();
    final more = list.length >= ref.watch(talentLimitProvider) && list.length < 50;
    return Text(list.isEmpty ? '' : '${plural(list.length)}${more ? ' ou plus' : ''}', style: l8St(15, w: FontWeight.w700));
  }
}

/// « Talents étudiants » à partir de la tablette : toute la largeur, cartes en grille, actions à taille normale.
class WideTalents extends ConsumerWidget {
  const WideTalents({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab = ref.watch(talentTabProvider);
    final visiteur = Backend.ready && ref.watch(authProvider.select((a) => a.current == null));
    Widget message(IconData icone, String texte, {List<Widget> actions = const []}) => Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: wideCard(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 36),
              child: Column(children: [
                CircleAvatar(radius: 34, backgroundColor: const Color(0xFFEDE9F6), child: Icon(icone, size: 32, color: l8Violet)),
                const SizedBox(height: 16),
                Text(texte, textAlign: TextAlign.center, style: wideStyle(context, 15, color: l8Grey)),
                if (actions.isNotEmpty) ...[const SizedBox(height: 18), Wrap(spacing: 12, runSpacing: 10, alignment: WrapAlignment.center, children: actions)],
              ]),
            ),
          ),
        );
    return WidePage(
      title: 'Talents étudiants',
      subtitle: 'Les compétences des étudiants, pour une mission ou un projet',
      retourToujours: true,
      children: [
        if (visiteur)
          message(Icons.groups_rounded, 'Connectez-vous pour découvrir les talents : leurs compétences, leur filière et leurs réalisations.', actions: [
            wideButton(context, 'Se connecter', () => requireLogin(context, ref, 'découvrir les talents'), icon: Icons.login_rounded),
            wideButton(context, 'Créer un compte', () => gOpen(context, '02'), icon: Icons.person_add_alt_1_rounded, dark: false),
          ])
        else ...[
          wideSearch(context, 'Rechercher un talent…', onChanged: (v) { ref.read(talentQueryProvider.notifier).set(v); ref.read(talentLimitProvider.notifier).reset(); }),
          const SizedBox(height: 14),
          Wrap(spacing: 10, runSpacing: 8, children: [
            for (final (i, label) in talentCats.indexed)
              ChoiceChip(label: Text(label, style: wideStyle(context, 13, w: FontWeight.w600)), selected: tab == i, onSelected: (_) { ref.read(talentTabProvider.notifier).set(i); ref.read(talentLimitProvider.notifier).reset(); }),
          ]),
          const SizedBox(height: 10),
          const Align(alignment: Alignment.centerLeft, child: TalentFiliereFilter(width: 420)),
          const SizedBox(height: 16),
          const TalentsCount(),
          const SizedBox(height: 10),
          if (!Backend.ready)
            _grille([for (final d in ref.watch(visibleTalentsProvider)) _carte(_TalentTile(name: d.name, sub: d.sub, avatar: const CircleAvatar(child: Icon(Icons.person_rounded)), onTap: () => talentDialog(context, ref, d), onPropose: () => talentDialog(context, ref, d)))])
          else
            ref.watch(talentSearchProvider).when(
                  loading: () => message(Icons.hourglass_empty_rounded, 'Recherche des talents…'),
                  error: (_, _) => message(Icons.cloud_off_rounded, 'Les talents ne peuvent pas être chargés pour le moment.', actions: [wideButton(context, 'Réessayer', () => ref.invalidate(talentSearchProvider), icon: Icons.refresh_rounded)]),
                  data: (list) {
                    final limit = ref.watch(talentLimitProvider);
                    if (list.isEmpty) {
                      final filtre = ref.read(talentQueryProvider).trim().isNotEmpty || tab != 0;
                      return message(Icons.person_search_rounded, filtre ? 'Aucun talent ne correspond à votre recherche.' : 'Aucun talent à présenter pour le moment.\nLes étudiants qui complètent leur profil apparaissent ici.');
                    }
                    return Column(children: [
                      _grille([
                        for (final x in list)
                          _TalentCard(
                            t: x,
                            onOpen: () => GoRouter.of(context).push('/etudiant/${x.id}'),
                            action: _action(context, ref, Talent(x.name, x.department, x.skills, '', showStatus: false, avatarUrl: x.avatarUrl, userId: x.id, certified: x.certified)),
                          ),
                      ], min: 230),
                      if (list.length >= limit && limit < 50) Padding(padding: const EdgeInsets.only(top: 16), child: wideButton(context, 'Voir plus de talents', () => ref.read(talentLimitProvider.notifier).more(), icon: Icons.expand_more_rounded, dark: false)),
                    ]);
                  },
                ),
        ],
      ],
    );
  }

  Widget _carte(Widget enfant) => wideCard(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8), child: enfant);

  Widget _grille(List<Widget> cartes, {double min = 340}) => LayoutBuilder(builder: (context, c) {
        final n = (c.maxWidth / min).floor().clamp(1, 5);
        final w = (c.maxWidth - 14 * (n - 1)) / n;
        return SizedBox(width: c.maxWidth, child: Wrap(spacing: 14, runSpacing: 14, children: [for (final x in cartes) SizedBox(width: w, child: x)]));
      });
}

/// Carte d'un talent : grande photo carrée en haut, nom et filière, compétences, puis les deux actions.
class _TalentCard extends StatelessWidget {
  const _TalentCard({required this.t, required this.onOpen, required this.action, this.aspect = 1});
  final double aspect;
  final LiveTalent t;
  final VoidCallback onOpen;
  final (String, VoidCallback) action;

  @override
  Widget build(BuildContext context) {
    final skills = [for (final s in t.skills.split(RegExp(r'[,;\n]'))) if (s.trim().isNotEmpty) s.trim()].take(3).toList();
    return wideCard(
      padding: EdgeInsets.zero,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onOpen,
          child: AspectRatio(
            aspectRatio: aspect,
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
              child: t.avatarUrl.isEmpty
                  ? ColoredBox(color: const Color(0xFFEDE9F6), child: Center(child: Text(t.name.isEmpty ? '?' : t.name.characters.first.toUpperCase(), style: wideStyle(context, 44, w: FontWeight.w800, color: l8Grey))))
                  : Image.network(t.avatarUrl, fit: BoxFit.cover, errorBuilder: (_, _, _) => const ColoredBox(color: Color(0xFFEDE9F6))),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Flexible(child: Text(t.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: wideStyle(context, 15, w: FontWeight.w800))),
              if (t.certified) const Padding(padding: EdgeInsets.only(left: 4), child: Icon(Icons.verified, size: 16, color: Color(0xFF2F6BFF))),
            ]),
            if (t.department.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 2), child: Text(t.department, maxLines: 1, overflow: TextOverflow.ellipsis, style: wideStyle(context, 12.5, color: l8Grey))),
            if (skills.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Wrap(spacing: 6, runSpacing: 6, children: [for (final s in skills) Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4), decoration: BoxDecoration(color: const Color(0xFFF1EEF8), borderRadius: BorderRadius.circular(10)), child: Text(s, style: wideStyle(context, 11.5, w: FontWeight.w600)))])),
            const SizedBox(height: 6),
            Row(children: [
              UserLevelBadge(userId: t.id, compact: true),
              const Spacer(),
              // « Suivre » n'est proposé qu'entre étudiants : c'est aussi là qu'on peut inviter dans son équipe
              if (action.$1 != 'Proposer') IconButton(tooltip: 'Inviter dans mon équipe', icon: const Icon(Icons.group_add_outlined, color: l8Violet), onPressed: () => inviterDansMonEquipe(context, t.id, t.name)),
              IconButton(tooltip: 'Portfolio', icon: const Icon(Icons.collections_outlined, color: l8Violet), onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PortfolioPage(userId: t.id, ownerName: t.name)))),
              IconButton(tooltip: 'CV', icon: const Icon(Icons.description_outlined, color: l8Violet), onPressed: () => GoRouter.of(context).push('/s/229?user=${Uri.encodeComponent(t.id)}')),
            ]),
            const SizedBox(height: 6),
            Row(children: [
              Expanded(child: l8Pill('Voir le profil', onTap: onOpen)),
              const SizedBox(width: 8),
              Expanded(child: l8Pill(action.$1, onTap: action.$2)),
            ]),
          ]),
        ),
      ]),
    );
  }
}

/// Action proposée sur un talent selon qui regarde : une organisation ou un client propose une mission ; entre étudiants, on se suit
/// (comme sur un réseau professionnel), on ne se confie pas de mission.
(String, VoidCallback) _action(BuildContext context, WidgetRef ref, Talent talent) {
  final etudiant = Backend.ready && ref.watch(authProvider.select((a) => a.current?.role == 1 && (a.current?.staff.isEmpty ?? false)));
  final id = talent.userId;
  if (!etudiant || id.isEmpty) return ('Proposer', () => talentDialog(context, ref, talent));
  final suivi = ref.watch(followingIdsProvider)?.contains(id) ?? false;
  return (suivi ? 'Suivi' : 'Suivre', () => toggleFollowUser(context, ref, id, suivi));
}

/// Choix du secteur (filière) avant de parcourir les talents.
class TalentFiliereFilter extends ConsumerWidget {
  const TalentFiliereFilter({super.key, this.width});
  final double? width;

  @override
  Widget build(BuildContext context, WidgetRef ref) => SizedBox(
        width: width,
        child: DropdownButtonFormField<String>(
          initialValue: ref.watch(talentFiliereProvider),
          isExpanded: true,
          decoration: InputDecoration(labelText: 'Secteur (filière)', filled: true, fillColor: Colors.white, isDense: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none)),
          items: [
            DropdownMenuItem(value: '', child: Text('Tous les secteurs', style: l8St(13))),
            for (final e in iutFiliereSearch.entries) DropdownMenuItem(value: e.key, child: Text(e.value, overflow: TextOverflow.ellipsis, style: l8St(13))),
          ],
          onChanged: (v) {
            ref.read(talentFiliereProvider.notifier).set(v ?? '');
            ref.read(talentLimitProvider.notifier).reset();
          },
        ),
      );
}

import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../gdata.dart' show gNetImage;
import '../gen.dart' show gAlert, gConfirm, gDialog, gToast;
import '../i18n.dart' show Text;
import '../nav.dart' show gBack, gOpen;
import 'assistance.dart' show BadgesBlock;
import 'auth.dart';
import 'avatars.dart' show initialsOf;
import 'backend.dart';
import 'inert_actions.dart' show shareProfile;
import 'investors.dart' show InvestorSection;
import 'lives.dart' show openLive;
import 'marche/marche_data.dart';
import 'marche/marche_widgets.dart';
import 'profile_covers.dart' show FeaturedVideo;
import 'profile_dossier.dart';
import 'profile_links.dart' show ProfileLinkIcons;
import 'profile_networks.dart' show onProfileWebsiteTap;
import 'reels.dart';
import 'social_h13.dart' show CreatorItem, CreatorTabList, creatorTabsProvider;
import 'social_posts.dart' show VerifiedBadge;
import 'social_profile.dart';
import 'stories.dart' show ProfileStoryRing;
import 'talent_passport.dart' show TalentPassportPage;
import 'teachers.dart' show TeacherSection;
import 'tp_ui.dart' show GlassBack;

/// Lot 2 : LA page publique d'une personne (téléphone, tablette, ordinateur). Même composition que l'écran 10 (trois cadres, photo ronde,
/// chiffres, liens), puis des rubriques. Le réseau social, les listes d'abonnés et « Talents » ouvrent tous cette page ; la gestion privée
/// (visites, épingles, modification) reste dans « Mon profil ».

const publicTabLabels = {
  'apercu': 'À propos',
  'publications': 'Publications',
  'projets': 'Projets',
  'produits': 'Produits',
  'lives': 'Lives',
  'clips': 'Clips',
  'reposts': 'Reposts',
};

/// Rubriques d'un investisseur (lot 4).
const investorTabLabels = {'apercu': 'À propos', 'portefeuille': 'Projets soutenus', 'publications': 'Publications', 'reposts': 'Reposts'};

/// Rubriques d'un enseignant (lot 3) : son activité académique d'abord, puis ses publications du réseau.
const teacherTabLabels = {
  'apercu': 'À propos',
  'travaux': 'Travaux',
  'encadres': 'Projets encadrés',
  'evenements': 'Événements',
  'publications': 'Publications',
  'clips': 'Clips',
  'reposts': 'Reposts',
};

class PublicProfileView extends ConsumerStatefulWidget {
  const PublicProfileView({super.key, required this.profile, required this.onMessage});
  final SocialProfile profile;
  final VoidCallback onMessage;

  @override
  ConsumerState<PublicProfileView> createState() => _PublicProfileViewState();
}

class _PublicProfileViewState extends ConsumerState<PublicProfileView> {
  String tab = 'apercu';
  bool _visitSent = false, _busy = false;

  SocialProfile get p => widget.profile;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _recordVisit());
  }

  void _recordVisit() {
    final me = ref.read(authProvider).current?.serverId ?? '';
    if (_visitSent || !mounted || !Backend.ready || me.isEmpty || me == p.id) return;
    _visitSent = true;
    // compteur agrégé (jamais l'identité du visiteur) : un échec ne change rien pour la personne qui consulte
    Backend.rpc('profile_visit_record', {'p_user': p.id});
  }

  Future<void> _follow(bool followed) async {
    if (!await requireLogin(context, ref, 'suivre une personne') || !mounted || _busy) return;
    setState(() => _busy = true);
    final err = followed ? await Backend.cancelEngagement('follow', p.id) : await Backend.engage('follow', p.id, const {});
    if (!mounted) return;
    setState(() => _busy = false);
    if (err != null) return gAlert(context, 'Action impossible', Backend.userMessage(err));
    ref.invalidate(followingIdsProvider);
    ref.invalidate(publicProfileProvider(p.id));
    gToast(context, followed ? 'Vous ne suivez plus ${p.name}' : 'Vous suivez ${p.name}');
  }

  Future<void> _block() async {
    if (!await requireLogin(context, ref, 'bloquer cette personne') || !mounted) return;
    final name = p.name.isEmpty ? 'cette personne' : p.name;
    final yes = await gConfirm(context, 'Bloquer $name ?',
        'Vous ne verrez plus ses publications, ses histoires ni ses commentaires, et elle ne pourra plus vous écrire. Vous pourrez la débloquer depuis « Personnes bloquées » (menu du compte).',
        yes: 'Bloquer');
    if (!yes || !mounted) return;
    final r = await Backend.rpc('block_user', {'p_user': p.id, 'p_block': true});
    if (!mounted) return;
    if (r.error != null) return gAlert(context, 'Blocage impossible', Backend.userMessage(r.error!));
    ref.invalidate(followingIdsProvider);
    await ref.read(reelsProvider.notifier).refresh();
    if (!mounted) return;
    gToast(context, '$name est bloqué(e)');
    gBack(context);
  }

  Future<void> _open(String tab, CreatorItem it) async {
    switch (tab) {
      case 'produits':
        context.push('/marche/produit/${it.id}');
        return;
      case 'lives':
        openLive(context, it.id);
        return;
      case 'publications' || 'reposts':
        final posts = await ref.read(authorPostsProvider(p.id).future).catchError((_) => const <Reel>[]);
        if (!mounted) return;
        final reel = posts.where((r) => r.id == it.id).firstOrNull;
        if (reel != null) {
          ref.read(reelsProvider.notifier).ensure(reel);
          final all = ref.read(reelsProvider) ?? const <Reel>[];
          ref.read(reelIndexProvider.notifier).set(all.indexWhere((x) => x.id == reel.id).clamp(0, all.length));
          gOpen(context, '245');
          return;
        }
    }
    await gDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(it.title, style: mst(16, w: FontWeight.w800)),
        content: it.subtitle.isEmpty ? null : Text(it.subtitle, style: mst(13.5).copyWith(height: 1.5)),
        actions: [TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text('Fermer', style: mst(13.5, w: FontWeight.w700)))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(authProvider.select((a) => a.current?.serverId ?? ''));
    final mine = me == p.id; // « Voir comme un visiteur » : pas d'abonnement ni de blocage de soi-même
    final following = ref.watch(followingIdsProvider);
    final followed = following?.contains(p.id) ?? false;
    final counts = ref.watch(creatorTabsProvider(p.id)).asData?.value;
    final student = p.role == 'student';
    final teacher = p.role == 'teacher';
    final investor = p.role == 'investor';
    return Scaffold(
      backgroundColor: const Color(0xFFF4EFE6),
      body: Container(
        decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFF4EFE6), Color(0xFFEEE8F3), Color(0xFFF7E6D6)])),
        child: SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
              child: SizedBox(
                height: 48,
                child: Row(children: [
                  Semantics(button: true, label: 'Retour', excludeSemantics: true, child: GlassBack(onTap: () => gBack(context))),
                  Expanded(child: Text(student ? 'Profil étudiant' : (teacher ? 'Profil enseignant' : (investor ? 'Profil investisseur' : 'Profil')), textAlign: TextAlign.center, maxLines: 1, style: mst(16, w: FontWeight.w700))),
                  const SizedBox(width: 48),
                ]),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      _head(),
                      const SizedBox(height: 14),
                      Row(children: [
                        _stat('${p.postsCount}', 'Publications', () => setState(() => tab = 'publications'), const Key('profile-stat-posts')),
                        const SizedBox(width: 8),
                        _stat('${p.followersCount}', 'Abonnés', () => context.push('/abonnes/${p.id}'), const Key('social-stat-followers')),
                        const SizedBox(width: 8),
                        _stat('${p.followingCount}', 'Suivis', () => context.push('/abonnements/${p.id}'), const Key('social-stat-following')),
                      ]),
                      const SizedBox(height: 12),
                      Wrap(alignment: WrapAlignment.center, spacing: 10, runSpacing: 10, children: [
                        if (mine) mButton('Créer une publication', () => gOpen(context, '250'), width: 210, icon: Icons.add),
                        if (!mine) KeyedSubtree(key: const Key('social-follow'), child: mButton(followed ? 'Suivi' : 'S’abonner', following == null && me.isNotEmpty ? null : () => _follow(followed), dark: !followed, busy: _busy, width: 150)),
                        if (!mine) KeyedSubtree(key: const Key('social-message'), child: mButton('Écrire', widget.onMessage, dark: false, width: 150, icon: Icons.chat_bubble_outline)),
                        mButton('Partager', () => shareProfile(context, id: p.id, name: p.name, department: p.department, institution: p.institution), dark: false, width: 150, icon: Icons.ios_share_rounded),
                        mButton('Site web', () => onProfileWebsiteTap(context, ref, userId: p.id, ownerName: p.name), dark: false, width: 150, icon: Icons.language_rounded),
                        if (student) mButton('Talent Passport', () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => TalentPassportPage(userId: p.id, ownerName: p.name))), dark: false, width: 200, icon: Icons.verified_outlined),
                        if (!student) mButton('Passeport', () => context.push('/passeport-activite/${p.id}'), dark: false, width: 200, icon: Icons.verified_outlined),
                      ]),
                      const SizedBox(height: 10),
                      SizedBox(height: 40, child: Center(child: ProfileLinkIcons(userId: p.id))),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 48,
                        child: ListView(scrollDirection: Axis.horizontal, children: [
                          for (final t in (teacher ? teacherTabLabels : (investor ? investorTabLabels : publicTabLabels)).entries)
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                key: Key('profile-tab-${t.key}'),
                                label: Row(mainAxisSize: MainAxisSize.min, children: [Text(t.value), if (counts?[t.key] != null) Text(' (${counts![t.key]})')]),
                                selected: tab == t.key,
                                onSelected: (_) => setState(() => tab = t.key),
                              ),
                            ),
                        ]),
                      ),
                      const SizedBox(height: 8),
                      if (teacher && const {'apercu', 'travaux', 'encadres', 'evenements'}.contains(tab)) ...[
                        TeacherSection(key: ValueKey('${p.id}-ens-$tab'), userId: p.id, tab: tab),
                        if (tab == 'apercu') _about(false, teacher: true),
                      ] else if (investor && const {'apercu', 'portefeuille'}.contains(tab)) ...[
                        InvestorSection(key: ValueKey('${p.id}-inv-$tab'), userId: p.id, tab: tab),
                        if (tab == 'apercu') _about(false, teacher: true),
                      ] else if (tab == 'apercu') ...[
                        _about(student),
                        if (p.role == 'company') InvestorSection(key: ValueKey('${p.id}-aussi-inv'), userId: p.id, tab: 'apercu', quiet: true),
                      ] else CreatorTabList(key: ValueKey('${p.id}-$tab'), userId: p.id, tab: tab, own: false, onOpen: (it) => _open(tab, it)),
                      if (!mine) ...[
                        const SizedBox(height: 20),
                        TextButton.icon(
                          key: const Key('social-block'),
                          style: TextButton.styleFrom(minimumSize: const Size(48, 48), foregroundColor: kGrey),
                          onPressed: _block,
                          icon: const Icon(Icons.block, size: 16),
                          label: Text('Bloquer cette personne', style: mst(12.5, c: kGrey)),
                        ),
                      ],
                    ]),
                  ),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _head() {
    final avatar = ClipOval(
      child: p.avatarUrl.isEmpty
          ? ColoredBox(color: const Color(0xFFEDE9F6), child: Center(child: Text(initialsOf(p.name), style: mst(30, w: FontWeight.w800, c: kGrey))))
          : gNetImage(p.avatarUrl, fit: BoxFit.cover, errorBuilder: (_, _, _) => const ColoredBox(color: Color(0xFFEDE9F6))),
    );
    return Column(children: [
      LayoutBuilder(builder: (context, c) {
        final h = ((c.maxWidth - 16) / 3 / 0.62).clamp(150.0, 280.0);
        return SizedBox(
          height: h + 56,
          child: Stack(children: [
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: h,
              child: Row(children: [
                for (var i = 0; i < 3; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(child: FeaturedVideo(slot: i, userId: p.id)),
                ],
              ]),
            ),
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Center(
                child: ProfileStoryRing(
                  userId: p.id,
                  child: Container(width: 112, height: 112, padding: const EdgeInsets.all(5), decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle), child: avatar),
                ),
              ),
            ),
          ]),
        );
      }),
      const SizedBox(height: 10),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Flexible(child: Text(p.name.isEmpty ? 'Membre' : p.name, textAlign: TextAlign.center, maxLines: 2, style: mst(22, w: FontWeight.w800))),
        if (p.certified) ...[const SizedBox(width: 6), const VerifiedBadge(size: 18)],
      ]),
      const SizedBox(height: 4),
      Text([profileSubtitle(p), p.city.trim()].where((e) => e.isNotEmpty).join(' · '), textAlign: TextAlign.center, style: mst(12.5, c: kGrey)),
      if (p.certified) Text('Badge bleu : compte vérifié par l’établissement.', textAlign: TextAlign.center, style: mst(11, c: const Color(0xFF2F7DF6))),
    ]);
  }

  Widget _stat(String value, String label, VoidCallback onTap, Key key) => Expanded(
        child: InkWell(
          key: key,
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            constraints: const BoxConstraints(minHeight: 52),
            alignment: Alignment.center,
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
            child: Column(mainAxisSize: MainAxisSize.min, children: [Text(value, style: mst(16, w: FontWeight.w800)), Text(label, style: mst(11, c: kGrey))]),
          ),
        ),
      );

  Widget _about(bool student, {bool teacher = false /* page à rubrique propre : pas de « aucune présentation » */}) {
    final skills = [for (final s in p.skills.split(RegExp(r'[,;•\n]'))) if (s.trim().isNotEmpty) s.trim()];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (p.bio.trim().isNotEmpty) Text(p.bio.trim(), style: mst(14).copyWith(height: 1.5)),
      if (skills.isNotEmpty) ...[
        mSectionTitle('Compétences', h: 0),
        Wrap(spacing: 8, runSpacing: 8, children: [for (final s in skills) Chip(label: Text(s, style: mst(12, w: FontWeight.w600)))]),
      ],
      BadgesBlock(userId: p.id),
      if (student) ...[const SizedBox(height: 14), ProfileDossier(userId: p.id, ownerName: p.name)],
      if (p.bio.trim().isEmpty && skills.isEmpty && !student && !teacher) mNote('Aucune présentation pour le moment.'),
    ]);
  }
}

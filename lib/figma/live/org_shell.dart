import 'dart:math' as math;

import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../gdata.dart' show gNetImage;
import '../gen.dart' show gImg;
import '../i18n.dart' show Text;
import '../registry.dart' show gWidths;
import '../../core/router/paths.dart' show screenPath;
import 'account_menu.dart' show accountMenu;
import 'admin.dart' show backofficeSearch;
import 'b2b_screens.dart' show b2bCompanyName, b2bExportNeeds, b2bExportProposals, b2bExportQuotes, b2bRefresh;
import 'auth.dart' show authProvider, profileAccountProvider;
import 'backend.dart' show Backend;
import 'company_screens.dart' show companyProvider;
import 'responsive.dart' show sidebarCollapsed, tabletFrom;

/// Tableau de bord de l'organisation (maquette Figma 187) : sa barre du haut et son menu latéral sont la structure
/// principale de l'espace organisation sur tablette et ordinateur. Toutes les rubriques s'ouvrent dans la zone de travail.

const orgFond = Color(0xFFF7F5FB);
const _menuFond = Color(0xFFF1EFEC);
const _encre = Color(0xFF111015);
const _gris = Color(0xFF55524C);
const _section = Color(0xFF716D65);

/// Écrans sans le cadre du tableau de bord : démarrage, connexion, pages publiques, portails.
const _horsCadre = {'S1', '01', '02', '175', '176', '177', '11', '12', '13', '14', '15', '16', '17', '18', '18b', '18c', 'A1', 'A3', 'L1', '41'};
const _consolesOrg = {'187', '188', '189', '190', '262'};

/// Le cadre du tableau de bord s'applique-t-il à [path] ?
bool orgShellFor(String path, {bool equipe = false}) {
  if (path == '/' || path.startsWith('/equipe') || path.startsWith('/cv/') || path.startsWith('/invitation/') || path == '/paiement') return false;
  if (!path.startsWith('/s/')) return true;
  final id = path.substring(3);
  // équipe de l'établissement : ses consoles Figma gardent leur propre menu ; le cadre ne sert qu'aux autres pages
  if (!equipe && _consolesOrg.contains(id)) return true;
  return !_horsCadre.contains(id) && (gWidths[id] ?? 390) < 700;
}

/// Une entrée du menu : libellé, destination, écrans qui la gardent allumée, pictogramme (maquette ou matériel).
class _Entree {
  const _Entree(this.label, this.cible, this.actifs, {this.figma = const [], this.haut = 0, this.icone});
  final String label, cible;
  final List<String> actifs;

  /// Fragments vectoriels de la maquette : (x, y, largeur, hauteur, fichier) dans le repère de la maquette.
  final List<(double, double, double, double, String)> figma;

  /// Ordonnée de la ligne dans la maquette (origine des fragments).
  final double haut;
  final IconData? icone;
}

const _talents = [(23.375, 186.375, 17.25, 17.25, '0e8e9b6945f1c7'), (32.75, 190.125, 6.0, 11.0, '4b7c01062373f8'), (29.625, 187.625, 6.0, 13.5, '9e3bcb7e9c574c'), (26.5, 193.25, 6.0, 7.875, '5eccc4607ecf23')];
const _personne = [(25.875, 258.375, 12.25, 12.25, '24e83dedb394fa'), (24.0, 264.625, 16.0, 11.0, '4d0783d7dec623')];

const _menu = <(String, List<_Entree>)>[
  ('Principal', [
    _Entree('Tableau de bord', '/s/187', ['/s/187', '/s/262', '/s/03'], haut: 103.5, figma: [(23.375, 106.375, 10.375, 10.375, '46f5855326ca3f'), (30.25, 106.375, 10.375, 10.375, '46f5855326ca3f'), (30.25, 113.25, 10.375, 10.375, '46f5855326ca3f'), (23.375, 113.25, 10.375, 10.375, '46f5855326ca3f')]),
    _Entree('Besoins publiés', '/s/99', ['/s/99', '/s/90', '/entreprise/besoins'], haut: 143.5, figma: [(22.75, 145.75, 18.5, 12.25, 'a8962ce588a956'), (22.75, 155.125, 18.5, 9.125, '24a45f8b5f58fe'), (22.75, 152.0, 18.5, 9.125, '24a45f8b5f58fe')]),
    _Entree('Recherche de talents', '/s/188', ['/s/188', '/s/91', '/s/92', '/entreprise/vivier'], haut: 183.5, figma: _talents),
  ]),
  ('Gestion', [
    _Entree('Propositions', '/s/189', ['/s/189', '/s/93', '/s/93b', '/s/94'], haut: 255.5, figma: _personne),
    _Entree('Devis', '/s/190', ['/s/190', '/s/95', '/s/95b'], haut: 255.5, figma: _personne),
    _Entree('Collaborations', '/s/98', ['/s/98', '/s/285', '/entreprise/suivi-missions'], haut: 335.5, figma: [(22.75, 345.875, 14.75, 9.75, '1782796e9e22c0'), (24.625, 338.375, 11.0, 11.0, '3bae74da037db6'), (31.5, 338.438, 9.75, 17.188, '220d9dfaf6b6b7')]),
  ]),
  ('Suivi', [
    _Entree('Hackathons et défis', '/s/96', ['/s/96', '/concours'], haut: 409.5, figma: [(22.75, 412.37, 17.88, 17.88, '53b47db12afe77')]),
    _Entree('Recrutement', '/s/97', ['/s/97', '/opportunites'], haut: 183.5, figma: _talents),
  ]),
  ('Compte', [
    _Entree('Profil de l’organisation', '/s/10', ['/s/10', '/entreprise/profil'], icone: Icons.business_outlined),
    _Entree('Équipe', '/entreprise/equipe', ['/entreprise/equipe'], icone: Icons.groups_2_outlined),
    _Entree('Paramètres', '/s/148_1', ['/s/148_1', '/s/148-1', '/parametres'], haut: 523.5, figma: [(27.125, 530.125, 9.75, 9.75, 'b916ebbd5954b5'), (22.75, 525.75, 18.5, 18.5, '6cbb5365a7f38e')]),
    _Entree('Aide et retours', '/s/49', ['/s/49'], haut: 563.5, figma: [(22.75, 565.75, 18.5, 18.5, '273a872595c6ee'), (27.188, 568.922, 9.625, 12.203, '1032e6b01eb553')]),
  ]),
  ('Boutik-École', [
    _Entree('Marketplace', '/marche', ['/marche'], icone: Icons.storefront_outlined),
    _Entree('Messages', '/s/52', ['/s/52', '/s/53', '/s/54'], icone: Icons.chat_bubble_outline_rounded),
    _Entree('Réseau social', '/s/244', ['/s/244', '/s/247', '/s/250'], icone: Icons.groups_outlined),
    _Entree('Kéla', '/s/231', ['/s/230', '/s/231', '/s/232']),
    _Entree('Projets innovants', '/s/78', ['/s/78'], icone: Icons.lightbulb_outline_rounded),
  ]),
];

/// Menus de l'équipe de l'établissement, repris de leurs consoles Figma (108, 117, 127, 139 et 145), avec leurs destinations.
const _menusEquipe = <String, List<(String, List<(String, String, IconData)>)>>{
  'Resp. département': [
    ('Principal', [('Tableau de bord', '108', Icons.dashboard_outlined), ('Étudiants et vendeurs', '109', Icons.school_outlined), ('Validations', '110', Icons.fact_check_outlined)]),
    ('Gestion', [('Projets', '111', Icons.lightbulb_outline_rounded), ('Statistiques', '112', Icons.bar_chart_rounded), ('Productions', '113', Icons.inventory_2_outlined), ('Médiathèque', '263', Icons.perm_media_outlined), ('Catalogue', '288', Icons.grid_view_rounded)]),
    ('Suivi', [('Mentors', '114', Icons.groups_outlined), ('Événements', '115', Icons.event_outlined)]),
    ('Compte', [('Rapports', '116', Icons.summarize_outlined), ('Aide et retours', '49', Icons.help_outline_rounded)]),
  ],
  'Direction': [
    ('Principal', [('Tableau de bord', '117', Icons.dashboard_outlined), ('Établissement', '118', Icons.account_balance_outlined), ('Départements', '119', Icons.apartment_outlined)]),
    ('Gestion', [('Étudiants', '120', Icons.school_outlined), ('Responsables', '121', Icons.badge_outlined), ('Validations institutionnelles', '122', Icons.fact_check_outlined)]),
    ('Suivi', [('Activité et ventes', '123', Icons.bar_chart_rounded), ('Événements', '124', Icons.event_outlined)]),
    ('Compte', [('Rapports', '125', Icons.summarize_outlined), ('Journal des décisions', '126', Icons.history_rounded)]),
    ('Outils', [('Validations', '/direction/validations', Icons.verified_outlined), ('Partenariats', '/direction/partenariats', Icons.handshake_outlined)]),
  ],
  // Administration : ses consoles d'origine (127 à 138) et les responsabilités financières (139 à 144) qui lui sont rattachées, plus les outils de la plateforme.
  'Admin global': [
    ('Principal', [('Tableau de bord', '127', Icons.dashboard_outlined), ('Établissements', '129', Icons.account_balance_outlined), ('Utilisateurs', '128', Icons.group_outlined)]),
    ('Gestion', [('Modération', '130', Icons.shield_outlined), ('Signalements', '131', Icons.flag_outlined), ('Commandes et incidents', '132', Icons.local_shipping_outlined), ('Litiges et remboursements', '133', Icons.gavel_outlined), ('Circuits de validation', '122', Icons.fact_check_outlined)]),
    ('Finances', [('Tableau financier', '139', Icons.payments_outlined), ('Paiements déclarés', '140', Icons.receipt_long_outlined), ('Journal financier', '141', Icons.menu_book_outlined), ('Rapports financiers', '142', Icons.summarize_outlined), ('Versements', '143', Icons.account_balance_wallet_outlined), ('Moyens de paiement', '144', Icons.credit_card_outlined), ('Transactions', '134', Icons.swap_horiz_rounded), ('Commissions', '135', Icons.percent_rounded)]),
    ('Réseau', [('Kiosques', '145', Icons.storefront_outlined), ('Incidents et support', '147_1', Icons.support_agent_outlined), ('Sécurité', '136', Icons.lock_outline_rounded), ('Journal d’audit', '137', Icons.history_rounded)]),
    ('Plateforme', [('Pages éditoriales', '264', Icons.article_outlined), ('Notifications', '265', Icons.notifications_outlined), ('État technique', '266', Icons.monitor_heart_outlined), ('Portail national', '267', Icons.public_outlined), ('Analytics des bornes', '268', Icons.insights_outlined), ('Innovation Radar', '269', Icons.radar_outlined), ('Concours et offres', '169', Icons.emoji_events_outlined), ('Rôles et permissions', '181', Icons.admin_panel_settings_outlined), ('Certificats', '213', Icons.workspace_premium_outlined)]),
    ('Outils', [('Classement', '/admin/classement', Icons.leaderboard_outlined), ('Contrôle des diplômes', '/admin/diplomes', Icons.workspace_premium_outlined), ('Entreprises', '/admin/entreprises', Icons.business_outlined), ('Évaluations', '/admin/evaluations', Icons.star_outline_rounded), ('Validation des évaluations', '/admin/evaluations/validation', Icons.fact_check_outlined), ('Forfaits', '/admin/forfaits', Icons.sell_outlined), ('Séquestre', '/admin/sequestre', Icons.lock_clock_outlined), ('Campagnes à valider', '/campagnes/validation', Icons.campaign_outlined), ('Modération du réseau', '/moderation/reseau', Icons.shield_outlined), ('API et intégrations', '/integrations/api', Icons.api_outlined)]),
    ('Compte', [('Paramètres', '138', Icons.settings_outlined), ('Aide et retours', '49', Icons.help_outline_rounded)]),
  ],
  // Support : points de retrait, incidents, tickets et interventions (maquettes 145 et 147) ; aucune donnée financière.
  'Support': [
    ('Principal', [('Points de retrait', '145', Icons.storefront_outlined), ('Incidents kiosques', '147_2', Icons.report_gmailerrorred_outlined)]),
    ('Suivi', [('Tickets support', '147_1', Icons.support_agent_outlined), ('Interventions', '147_3', Icons.build_outlined)]),
    ('Compte', [('Paramètres', '148_1', Icons.settings_outlined), ('Aide et retours', '49', Icons.help_outline_rounded)]),
  ],
  'Finance': _menuFinance,
};

const _menuFinance = <(String, List<(String, String, IconData)>)>[
  ('Principal', [('Tableau de bord', '139', Icons.dashboard_outlined), ('Paiements déclarés', '140', Icons.receipt_long_outlined), ('Journal financier', '141', Icons.menu_book_outlined)]),
  ('Gestion', [('Rapports', '142', Icons.summarize_outlined), ('Points de retrait', '145', Icons.storefront_outlined), ('Incidents kiosques', '147_2', Icons.report_gmailerrorred_outlined)]),
  ('Suivi', [('Tickets support', '147_1', Icons.support_agent_outlined), ('Interventions', '147_3', Icons.build_outlined)]),
  ('Compte', [('Paramètres', '148_1', Icons.settings_outlined), ('Aide et retours', '49', Icons.help_outline_rounded)]),
];

/// L'équipe [staff] a-t-elle un menu de console ?
bool menuEquipe(String staff) => _menusEquipe.containsKey(staff);

/// Identifiant d'écran ou route écrite à la main (commence par « / »).
String _chemin(String id) => id.startsWith('/') ? id : screenPath(id);

List<(String, List<_Entree>)> _menuDe(String staff) {
  final equipe = _menusEquipe[staff];
  if (equipe == null) return _menu;
  return [
    for (final (titre, entrees) in equipe)
      (titre, [for (final (label, id, icone) in entrees) _Entree(label, _chemin(id), [_chemin(id)], icone: icone)]),
    // la plateforme reste accessible : accueil, puis les mêmes entrées que pour l'organisation
    (_menu.last.$1, [const _Entree('Accueil', '/s/03', ['/s/03'], icone: Icons.home_outlined), ..._menu.last.$2]),
  ];
}

/// Largeur du menu : 220 sur ordinateur (200 dans la maquette), 64 replié ou sur tablette.
double orgMenuWidth(double window) => window < menuDeployeFrom || sidebarCollapsed.value ? 64 : (window >= 1440 ? 240 : 212);

const orgBarHeight = 64.0;

/// À partir de cette largeur (tablette large comprise), le menu garde ses libellés ; en dessous, il se réduit aux pictogrammes.
const menuDeployeFrom = 800.0;

String _adresse(String cible) => cible.startsWith('/s/') ? screenPath(cible.substring(3)) : cible;

bool _allumee(_Entree e, String path) => e.actifs.any((a) => path == a || (!a.startsWith('/s/') && path.startsWith('$a/')));

/// Barre du haut de la maquette : logo, recherche, export.
class OrgTopBar extends ConsumerStatefulWidget {
  const OrgTopBar({super.key, required this.router, required this.path, required this.menuWidth});
  final GoRouter router;
  final String path;
  final double menuWidth;

  @override
  ConsumerState<OrgTopBar> createState() => _OrgTopBarState();
}

class _OrgTopBarState extends ConsumerState<OrgTopBar> {
  final _recherche = TextEditingController();

  @override
  void dispose() {
    _recherche.dispose();
    super.dispose();
  }

  /// Logo de l'organisation, sinon photo du compte : même choix que dans le menu.
  String _photoCompte(WidgetRef ref) {
    final staff = ref.watch(authProvider.select((a) => a.current?.staff ?? ''));
    final logo = menuEquipe(staff) ? '' : '${ref.watch(companyProvider).asData?.value?['logo_path'] ?? ''}';
    return logo.isNotEmpty ? Backend.postMediaUrl(logo) : ref.watch(profileAccountProvider.select((a) => a.avatarUrl));
  }

  /// Contexte placé sous le navigateur : les boîtes de dialogue et les messages en ont besoin.
  BuildContext? get _dessous => widget.router.routerDelegate.navigatorKey.currentContext;

  @override
  Widget build(BuildContext context) {
    final export = switch (widget.path) {
      '/s/189' => b2bExportProposals,
      '/s/190' => b2bExportQuotes,
      '/s/187' || '/s/262' || '/s/03' || '/s/99' => b2bExportNeeds,
      _ => null,
    };
    final etroit = widget.menuWidth < 100;
    final repliable = MediaQuery.sizeOf(context).width >= menuDeployeFrom;
    // posée sur le fond de la page : ni bande blanche ni trait de séparation
    return Material(
      color: orgFond,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Row(children: [
          SizedBox(
            width: etroit ? 170 : math.max(170, widget.menuWidth - 54),
            child: InkWell(
              key: const ValueKey('menu-org-bascule'),
              // le logo replie (ou déplie) le menu sur grand écran ; sur petit écran il ramène à l'accueil
              onTap: () {
                if (repliable) {
                  sidebarCollapsed.value = !sidebarCollapsed.value;
                  return;
                }
                final staff = ref.read(authProvider).current?.staff ?? '';
                widget.router.go(screenPath(menuEquipe(staff) ? _menusEquipe[staff]!.first.$2.first.$2 : '187'));
              },
              child: Row(children: [
                const SizedBox(width: 4),
                Image.asset('assets/figma/img/2e8548b8fa2eb7935169a49b6595e1aa760c7c62.png', width: 36, height: 34, fit: BoxFit.contain),
                const SizedBox(width: 8),
                const Flexible(child: Text('Boutik-École', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontFamily: 'Inter', fontSize: 17, fontWeight: FontWeight.w700, color: Color(0xFF18181B)))),
              ]),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 380),
                child: SizedBox(
                  height: 40,
                  child: Overlay.wrap(
                    child: TextField(
                      controller: _recherche,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (v) {
                        final c = _dessous;
                        if (c != null) backofficeSearch(c, ref, v);
                      },
                      style: const TextStyle(fontFamily: 'Inter', fontSize: 13, color: _encre),
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: 'Rechercher données, rapports, produits…',
                        hintStyle: const TextStyle(fontFamily: 'Inter', fontSize: 12.5, color: Color(0xFF57545F)),
                        prefixIcon: const Icon(Icons.search_rounded, size: 18, color: _encre),
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: BorderSide.none),
                        contentPadding: const EdgeInsets.symmetric(vertical: 11),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (export != null) ...[
            const SizedBox(width: 12),
            Material(
              color: const Color(0xFF0B0B0D),
              borderRadius: BorderRadius.circular(22),
              child: InkWell(
                borderRadius: BorderRadius.circular(22),
                onTap: () {
                  final c = _dessous;
                  if (c != null) export(c, ref);
                },
                child: const Padding(padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12), child: Text('Exporter en CSV', style: TextStyle(fontFamily: 'Inter', fontSize: 12.5, fontWeight: FontWeight.w600, color: Colors.white))),
              ),
            ),
          ],
          const SizedBox(width: 6),
          Semantics(
            button: true,
            label: 'Mon compte et tous les menus',
            child: InkResponse(
              onTap: () {
                final c = _dessous;
                if (c != null) accountMenu(c, ref);
              },
              child: SizedBox(width: 44, height: 44, child: Center(child: _Rond(photo: _photoCompte(ref), rayon: 17))),
            ),
          ),
        ]),
      ),
    );
  }
}

class _Rond extends StatelessWidget {
  const _Rond({required this.photo, required this.rayon});
  final String photo;
  final double rayon;

  @override
  Widget build(BuildContext context) {
    const vide = ColoredBox(color: Color(0xFFEDE9F6), child: Icon(Icons.business_rounded, size: 16, color: Color(0xFF6D4AFF)));
    return ClipOval(child: SizedBox(width: rayon * 2, height: rayon * 2, child: photo.isEmpty ? vide : gNetImage(photo, fit: BoxFit.cover, errorBuilder: (_, _, _) => vide)));
  }
}

/// Menu latéral de la maquette : mêmes rubriques, mêmes pictogrammes, complété par les accès à la plateforme.
class OrgMenu extends ConsumerWidget {
  const OrgMenu({super.key, required this.router, required this.path, required this.width});
  final GoRouter router;
  final String path;
  final double width;

  Widget _picto(_Entree e, Color couleur) => SizedBox(
        width: 22,
        height: 22,
        child: e.cible == '/s/231'
            ? Image.asset('assets/figma/img/2b51b5d6469cca917952ac344a2ddf9cc1440830.png', fit: BoxFit.contain)
            : e.figma.isEmpty
            ? Icon(e.icone, size: 19, color: couleur)
            : Stack(clipBehavior: Clip.none, children: [
                for (final (x, y, w, h, f) in e.figma)
                  Positioned(left: x - 21.5, top: y - e.haut, width: w, height: h, child: gImg('assets/figma/v/$f.svg')),
              ]),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final etroit = width < 100;
    final company = b2bCompanyName(ref);
    final account = ref.watch(profileAccountProvider).name.trim();

    final staff = ref.watch(authProvider.select((a) => a.current?.staff ?? ''));
    // logo de l'organisation, sinon photo du compte
    final logo = menuEquipe(staff) ? '' : '${ref.watch(companyProvider).asData?.value?['logo_path'] ?? ''}';
    final photo = logo.isNotEmpty ? Backend.postMediaUrl(logo) : ref.watch(profileAccountProvider.select((a) => a.avatarUrl));
    return Material(
      color: _menuFond,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(10, 14, 10, 10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final (titre, entrees) in _menuDe(staff)) ...[
              if (etroit)
                const SizedBox(height: 8)
              else
                Padding(padding: const EdgeInsets.fromLTRB(10, 10, 8, 4), child: Text(titre, style: const TextStyle(fontFamily: 'Inter', fontSize: 11, fontWeight: FontWeight.w500, color: _section))),
              for (final e in entrees)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 1),
                  child: Semantics(
                    button: true,
                    selected: _allumee(e, path),
                    label: e.label,
                    child: Material(
                      key: ValueKey('menu-org-${e.cible}'),
                      color: _allumee(e, path) ? Colors.white : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () => router.go(_adresse(e.cible)),
                        child: SizedBox(
                          height: 36,
                          child: Row(mainAxisAlignment: etroit ? MainAxisAlignment.center : MainAxisAlignment.start, children: [
                            if (!etroit) const SizedBox(width: 10),
                            _picto(e, _allumee(e, path) ? _encre : _gris),
                            if (!etroit) ...[
                              const SizedBox(width: 10),
                              Expanded(child: ExcludeSemantics(child: Text(e.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontFamily: 'Inter', fontSize: 12.5, fontWeight: _allumee(e, path) ? FontWeight.w600 : FontWeight.w400, color: _allumee(e, path) ? _encre : _gris)))),
                            ],
                          ]),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
            ]),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 0, 10, 12),
          child: Semantics(
            button: true,
            label: 'Mon profil',
            child: Material(
              key: const ValueKey('menu-org-profil'),
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => router.go(screenPath('10')),
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Row(mainAxisAlignment: etroit ? MainAxisAlignment.center : MainAxisAlignment.start, children: [
                    _Rond(photo: photo, rayon: etroit ? 14 : 17), // replié : 28 px disponibles
                    if (!etroit) ...[
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(menuEquipe(staff) ? account : (company.isEmpty ? 'Mon organisation' : company), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontFamily: 'Inter', fontSize: 11.5, fontWeight: FontWeight.w600, color: _encre)),
                          Text(menuEquipe(staff) ? staff : (account.isEmpty || account == company ? 'Compte organisation' : account), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontFamily: 'Inter', fontSize: 10, color: Color(0xFF57545F))),
                        ]),
                      ),
                    ],
                  ]),
                ),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

/// Rubrique du tableau de bord (écrans 187 à 190 et 262) dans la zone de travail : titre de la maquette, actualisation, contenu réel.
class OrgPage extends ConsumerWidget {
  const OrgPage({super.key, required this.title, required this.subtitle, required this.child});
  final String title, subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
        key: const ValueKey('rubrique-tableau-de-bord'),
        backgroundColor: orgFond,
        body: Padding(
          padding: EdgeInsets.fromLTRB(MediaQuery.sizeOf(context).width < tabletFrom ? 12 : 22, 18, 22, 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontFamily: 'Inter', fontSize: 24, fontWeight: FontWeight.w500, color: Color(0xFF18181B))),
                  const SizedBox(height: 2),
                  Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontFamily: 'Inter', fontSize: 12.5, color: Color(0xFF57545F))),
                ]),
              ),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                onPressed: () => b2bRefresh(context, ref),
                style: OutlinedButton.styleFrom(minimumSize: const Size(48, 44), backgroundColor: Colors.white, foregroundColor: _encre, side: const BorderSide(color: Color(0xFFE5E1DA)), shape: const StadiumBorder()),
                icon: const Icon(Icons.sync_rounded, size: 17),
                label: const Text('Actualiser', style: TextStyle(fontFamily: 'Inter', fontSize: 12.5, fontWeight: FontWeight.w600)),
              ),
            ]),
            const SizedBox(height: 8),
            Expanded(child: DefaultTextStyle.merge(style: const TextStyle(fontSize: 14, color: _encre), child: child)),
          ]),
        ),
      );
}

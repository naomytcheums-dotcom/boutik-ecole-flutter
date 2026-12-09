import 'dart:math' as math;

import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../gen.dart' show GScreen;
import '../i18n.dart' show Text;
import '../registry.dart' show gWidths;
import 'access.dart' show isCompanyAccount;
import 'auth.dart' show authProvider;
import 'org_shell.dart';
import 'tour.dart' show TourAnchor;

/// Points de rupture communs à toute l'application (largeur de la fenêtre, en pixels logiques).
const tabletFrom = 600.0, desktopFrom = 1024.0, largeFrom = 1440.0;

enum Device { mobile, tablet, desktop, large }

Device deviceFor(double width) => width >= largeFrom ? Device.large : (width >= desktopFrom ? Device.desktop : (width >= tabletFrom ? Device.tablet : Device.mobile));

/// Largeur utile maximale d'une page « réelle » (formulaires, listes) : au-delà, le contenu reste centré et lisible.
double pageMaxWidth(double width) => width >= largeFrom ? 880 : (width >= desktopFrom ? 800 : 720);

/// Largeur de la barre latérale (ordinateur et grand écran).
double sidebarWidth(double width) => width >= largeFrom ? 272 : 232;

/// Largeur de la barre repliée (icônes seules).
const sidebarCollapsedWidth = 76.0;

/// Barre latérale repliée ou dépliée : choix gardé sur l'appareil.
final sidebarCollapsed = ValueNotifier<bool>(false);
const _cleBarre = 'be.barre_repliee';

Future<void> _lireBarre() async {
  try {
    sidebarCollapsed.value = (await SharedPreferences.getInstance()).getBool(_cleBarre) ?? false;
  } catch (_) {/* stockage indisponible : barre dépliée */}
}

Future<void> toggleSidebar() async {
  sidebarCollapsed.value = !sidebarCollapsed.value;
  try {
    await (await SharedPreferences.getInstance()).setBool(_cleBarre, sidebarCollapsed.value);
  } catch (_) {/* le choix reste valable pour la session */}
}

/// Rubriques de la marketplace dans la barre latérale : route, libellé, icône.
const marketEntries = <(String, String, IconData)>[
  ('/marche', 'Toutes les offres', Icons.grid_view_rounded),
  ('/marche/services', 'Services', Icons.handyman_outlined),
  ('/marche/appels', 'Appels et besoins', Icons.campaign_outlined),
  ('/marche/projets', 'Projets des instituts', Icons.school_outlined),
  ('/marche/ventes-flash', 'Ventes flash', Icons.bolt_outlined),
  ('/marche/panier', 'Mon panier', Icons.shopping_cart_outlined),
  ('/marche/suivies', 'Boutiques suivies', Icons.favorite_border_rounded),
  ('/marche/mes-boutiques', 'Mes boutiques', Icons.store_mall_directory_outlined),
];

/// Colonnes d'une grille de cartes selon la largeur disponible.
int gridColumns(double width) => width >= 1500 ? 6 : (width >= 1100 ? 5 : (width >= 860 ? 4 : (width >= 600 ? 3 : 2)));

/// Entrées de la navigation d'ordinateur : écran, libellé, icône.
const _logoBe = 'assets/figma/img/2e8548b8fa2eb7935169a49b6595e1aa760c7c62.png';
const _iconeKela = 'assets/figma/img/2b51b5d6469cca917952ac344a2ddf9cc1440830.png';

const sidebarEntries = <(String, String, IconData)>[
  ('03', 'Accueil', Icons.home_rounded),
  ('19', 'Explorer', Icons.search_rounded),
  ('52', 'Messages', Icons.chat_bubble_outline),
  ('244', 'Réseau social', Icons.groups_outlined),
  ('231', 'Kéla', Icons.assistant_outlined),
  ('61', 'Mon catalogue', Icons.storefront_outlined),
  ('78', 'Projets', Icons.lightbulb_outline_rounded),
  ('10', 'Profil', Icons.person_outline),
];

/// Écrans plein écran sans navigation : accueil de démarrage et connexion.
const _sansBarre = {'S1', '01', '02', '175', '176', '177', '11', '12', '13', '14', '15', '16', '17', '18', '18b', '18c'};

/// La barre latérale s'affiche-t-elle pour [path] ? Les consoles web et les bornes ont déjà leur propre navigation.
bool sidebarFor(String path) {
  if (path == '/' || path.startsWith('/equipe') || path.startsWith('/cv/') || path.startsWith('/invitation/') || path == '/paiement') return false;
  if (!path.startsWith('/s/')) return true;
  final id = path.substring(3);
  return !_sansBarre.contains(id) && (gWidths[id] ?? 390) < 700;
}

/// Adresse de l'écran réellement affiché : un écran ouvert par-dessus un autre (push) ne change pas l'adresse déclarée
/// au navigateur, la barre latérale et le menu commun doivent pourtant le suivre.
String topPath(GoRouter router) {
  try {
    final pile = router.routerDelegate.currentConfiguration;
    if (pile.isNotEmpty && pile.last is ImperativeRouteMatch) return pile.last.matchedLocation;
    return router.routeInformationProvider.value.uri.path;
  } catch (_) {
    return '';
  }
}

/// Indique aux écrans que la barre latérale est visible : leur menu du bas est alors inutile.
class SidebarScope extends InheritedWidget {
  const SidebarScope({super.key, required super.child});
  static bool of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<SidebarScope>() != null;
  @override
  bool updateShouldNotify(SidebarScope oldWidget) => false;
}

/// Indique aux écrans qu'ils sont dans la zone de travail du tableau de bord de l'organisation.
class OrgShellScope extends InheritedWidget {
  const OrgShellScope({super.key, required super.child});
  static bool of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<OrgShellScope>() != null;
  @override
  bool updateShouldNotify(OrgShellScope oldWidget) => false;
}

/// Coquille adaptative : barre latérale à partir de 1024 px, plein écran en dessous.
class ResponsiveShell extends ConsumerStatefulWidget {
  const ResponsiveShell({super.key, required this.router, required this.child});
  final GoRouter router;
  final Widget child;
  @override
  ConsumerState<ResponsiveShell> createState() => _ResponsiveShellState();
}

class _ResponsiveShellState extends ConsumerState<ResponsiveShell> {
  /// Barre repliée survolée : elle se déplie par-dessus la page (sans la déplacer) et se replie quand la souris la quitte.
  bool _survol = false;

  late String path = _current();

  String _current() => topPath(widget.router);

  void _onRoute() {
    final p = _current();
    if (p != path && mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => path = p);
      });
      WidgetsBinding.instance.ensureVisualUpdate();
    }
  }

  @override
  void initState() {
    super.initState();
    widget.router.routerDelegate.addListener(_onRoute);
    sidebarCollapsed.addListener(_onBarre);
    _lireBarre();
  }

  void _onBarre() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.router.routerDelegate.removeListener(_onRoute);
    sidebarCollapsed.removeListener(_onBarre);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    // organisation : à partir de la tablette, son tableau de bord (maquette 187) est la structure de toutes ses pages
    final company = ref.watch(authProvider.select((a) => isCompanyAccount(a.current)));
    final staff = ref.watch(authProvider.select((a) => a.current?.staff ?? ''));
    // équipe de l'établissement : même principe avec le menu de sa propre console
    final equipe = menuEquipe(staff);
    final org = (company || equipe) && !GScreen.mockupFrame && mq.size.width >= tabletFrom && orgShellFor(path, equipe: equipe);
    final wide = !org && !GScreen.mockupFrame && mq.size.width >= desktopFrom && sidebarFor(path);
    // démarrage, connexion, inscription : sur grand écran, moitié image et texte, moitié formulaire (plus de grand vide)
    final scinde = !org && !wide && !GScreen.mockupFrame && mq.size.width >= 900 && _pagesScindees(path);
    final repliee = sidebarCollapsed.value;
    final cible = wide ? (repliee ? sidebarCollapsedWidth : sidebarWidth(mq.size.width)) : (org ? orgMenuWidth(mq.size.width) : 0.0);
    final barre = org ? orgBarHeight + mq.padding.top : 0.0;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: cible),
      duration: wide || org ? const Duration(milliseconds: 220) : Duration.zero,
      curve: Curves.easeOutCubic,
      builder: (context, anime, _) {
        final side = wide || org ? anime.clamp(0.0, 320.0) : 0.0;
        // la même structure dans tous les cas : changer de taille de fenêtre ne reconstruit pas la navigation
        // tableau de bord sur tablette : la zone de travail garde la composition tablette même un peu sous 768 px
        final largeur = org ? math.max(tabletFrom, mq.size.width - side) : mq.size.width - side;
        final content = MediaQuery(
          data: mq.copyWith(size: Size(scinde ? largeur / 2 : largeur, mq.size.height - barre), padding: org ? mq.padding.copyWith(top: 0) : mq.padding),
          child: widget.child,
        );
        if (scinde) {
          return Row(textDirection: TextDirection.ltr, children: [
            const Expanded(child: _PanneauAccueil()),
            Expanded(child: content),
          ]);
        }
        final deploiement = wide && repliee && _survol;
        final pile = Column(textDirection: TextDirection.ltr, children: [
          if (org) SizedBox(height: barre, child: Padding(padding: EdgeInsets.only(top: mq.padding.top), child: OrgTopBar(router: widget.router, path: path, menuWidth: cible))),
          Expanded(
            child: Row(textDirection: TextDirection.ltr, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (wide || org)
                MouseRegion(
                  onEnter: wide && repliee ? (_) => setState(() => _survol = true) : null,
                  child: SizedBox(
                  width: side,
                  child: ClipRect(
                    child: OverflowBox(
                      alignment: Alignment.topLeft,
                      minWidth: cible,
                      maxWidth: cible,
                      child: org
                          ? OrgMenu(router: widget.router, path: path, width: cible)
                          : _Sidebar(router: widget.router, path: path, repliee: repliee),
                    ),
                  ),
                  ),
                ),
              Expanded(child: org ? OrgShellScope(child: SidebarScope(child: content)) : (wide ? SidebarScope(child: content) : content)),
            ]),
          ),
        ]);
        if (!deploiement) return pile;
        return Stack(textDirection: TextDirection.ltr, fit: StackFit.expand, children: [
          pile,
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: sidebarWidth(mq.size.width),
            child: MouseRegion(
              onExit: (_) => setState(() => _survol = false),
              child: Material(elevation: 12, shadowColor: const Color(0x33403366), child: _Sidebar(router: widget.router, path: path, repliee: false)),
            ),
          ),
        ]);
      },
    );
  }
}

const _idsScindes = {'S1', '01', '02', '11', '12', '13', '14', '15', '16', '17', '18', '18b', '18c'};

bool _pagesScindees(String path) => path == '/' || (path.startsWith('/s/') && _idsScindes.contains(path.substring(3)));

/// Moitié « image et texte » des pages d'accueil, de connexion et d'inscription sur grand écran.
class _PanneauAccueil extends StatelessWidget {
  const _PanneauAccueil();

  Widget _point(IconData icone, String texte) => Padding(
        padding: const EdgeInsets.only(top: 14),
        child: Row(children: [
          Icon(icone, color: Colors.white, size: 22),
          const SizedBox(width: 12),
          Expanded(child: Text(texte, style: const TextStyle(inherit: false, fontFamily: 'PlusJakartaSans', fontSize: 15, fontWeight: FontWeight.w600, color: Colors.white, textBaseline: TextBaseline.alphabetic))),
        ]),
      );

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: const Color(0xFF6D4AFF),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(64, 48, 64, 64),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
            const Text('Boutik-École', style: TextStyle(inherit: false, fontFamily: 'PlusJakartaSans', fontSize: 38, fontWeight: FontWeight.w800, color: Colors.white, textBaseline: TextBaseline.alphabetic)),
            const SizedBox(height: 12),
            const Text('Les créations, services et talents des étudiants de l’IUT de Douala.', style: TextStyle(inherit: false, fontFamily: 'PlusJakartaSans', fontSize: 18, height: 1.45, color: Color(0xFFEDE9FF), textBaseline: TextBaseline.alphabetic)),
            const SizedBox(height: 12),
            _point(Icons.storefront_outlined, 'Vendez et achetez'),
            _point(Icons.work_outline_rounded, 'Stages, missions et talents'),
            _point(Icons.verified_outlined, 'Profils vérifiés'),
          ]),
        ),
      );
}

class _Sidebar extends StatefulWidget {
  const _Sidebar({required this.router, required this.path, required this.repliee});
  final GoRouter router;
  final String path;
  final bool repliee;

  @override
  State<_Sidebar> createState() => _SidebarState();
}

class _SidebarState extends State<_Sidebar> {
  /// Rubriques de la marketplace : ouvertes d'office quand on s'y trouve, sinon selon le dernier clic.
  bool? _marche;

  static const _encre = Color(0xFF111015);

  static TextStyle _st(double size, FontWeight w, Color c) => TextStyle(inherit: false, fontFamily: 'PlusJakartaSans', fontSize: size, fontWeight: w, color: c, textBaseline: TextBaseline.alphabetic);

  Widget _ligne({required String label, required Widget icone, required bool actif, required VoidCallback onTap, Widget? fin, double retrait = 0, bool sous = false}) => Padding(
        padding: EdgeInsets.only(bottom: 4, left: retrait),
        child: Semantics(
          button: true,
          label: widget.repliee ? label : null,
          child: Material(
            color: actif ? (sous ? const Color(0xFFEDE9F6) : _encre) : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: onTap,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: sous ? 10 : 13),
                child: widget.repliee
                    ? SizedBox(height: 24, child: Center(child: icone))
                    : Row(children: [
                        icone,
                        const SizedBox(width: 12),
                        Expanded(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: _st(sous ? 13 : 14, FontWeight.w600, actif && !sous ? Colors.white : _encre))),
                        ?fin,
                      ]),
              ),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final path = widget.path;
    final repliee = widget.repliee;
    final surMarche = path == '/marche' || path.startsWith('/marche/');
    final ouvert = !repliee && (_marche ?? surMarche);
    final bascule = Semantics(
      button: true,
      label: repliee ? 'Déplier la barre latérale' : 'Replier la barre latérale',
      child: InkWell(
        key: const ValueKey('barre-bascule'),
        borderRadius: BorderRadius.circular(12),
        onTap: toggleSidebar,
        child: const SizedBox(width: 40, height: 40, child: Icon(Icons.menu_rounded, color: _encre)),
      ),
    );
    final logo = Image.asset(_logoBe, width: 36, height: 32, fit: BoxFit.contain, excludeFromSemantics: true);
    return Material(
      color: Colors.white,
      child: DecoratedBox(
        decoration: const BoxDecoration(border: Border(right: BorderSide(color: Color(0xFFE8E4EF)))),
        child: SafeArea(
          child: ListView(padding: const EdgeInsets.fromLTRB(12, 20, 12, 20), children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: repliee
                  ? Column(children: [logo, const SizedBox(height: 8), bascule])
                  : Row(children: [
                      const SizedBox(width: 4),
                      logo,
                      const SizedBox(width: 6),
                      Expanded(child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text('Boutik-École', maxLines: 1, style: _st(18, FontWeight.w800, _encre)))),
                      bascule,
                    ]),
            ),
            for (final (id, label, icon) in sidebarEntries) ...[
              TourAnchor(
                id: 'side.$id',
                child: _ligne(
                  label: label,
                  actif: path == '/s/$id',
                  icone: id == '231' ? Image.asset(_iconeKela, width: 24, height: 24, fit: BoxFit.contain, excludeFromSemantics: true) : Icon(icon, size: 21, color: path == '/s/$id' ? Colors.white : _encre),
                  onTap: () => widget.router.go('/s/$id'),
                ),
              ),
              if (id == '19') ...[
                _ligne(
                  label: 'Marketplace',
                  actif: surMarche,
                  icone: Icon(Icons.shopping_bag_outlined, size: 21, color: surMarche ? Colors.white : _encre),
                  fin: Icon(ouvert ? Icons.expand_less_rounded : Icons.expand_more_rounded, size: 20, color: surMarche ? Colors.white : _encre),
                  onTap: () {
                    if (repliee || !surMarche) {
                      setState(() => _marche = true);
                      widget.router.go('/marche');
                    } else {
                      setState(() => _marche = !ouvert);
                    }
                  },
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  child: !ouvert
                      ? const SizedBox(width: double.infinity)
                      : Column(children: [
                          for (final (route, nom, ic) in marketEntries)
                            _ligne(label: nom, sous: true, retrait: 14, actif: path == route, icone: Icon(ic, size: 18, color: _encre), onTap: () => widget.router.go(route)),
                        ]),
                ),
              ],
            ],
          ]),
        ),
      ),
    );
  }
}

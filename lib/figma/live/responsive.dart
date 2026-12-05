import 'package:flutter/material.dart' hide Text;
import 'package:go_router/go_router.dart';

import '../gen.dart' show GScreen;
import '../i18n.dart' show Text;
import '../registry.dart' show gWidths;
import 'tour.dart' show TourAnchor;

/// Points de rupture communs à toute l'application (largeur de la fenêtre, en pixels logiques).
const tabletFrom = 768.0, desktopFrom = 1024.0, largeFrom = 1440.0;

enum Device { mobile, tablet, desktop, large }

Device deviceFor(double width) => width >= largeFrom ? Device.large : (width >= desktopFrom ? Device.desktop : (width >= tabletFrom ? Device.tablet : Device.mobile));

/// Largeur utile maximale d'une page « réelle » (formulaires, listes) : au-delà, le contenu reste centré et lisible.
double pageMaxWidth(double width) => width >= largeFrom ? 880 : (width >= desktopFrom ? 800 : 720);

/// Largeur de la barre latérale (ordinateur et grand écran).
double sidebarWidth(double width) => width >= largeFrom ? 272 : 232;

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
const _sansBarre = {'01', '02', '11', '12', '13', '14', '15', '16', '17', '18', '18b', '18c'};

/// La barre latérale s'affiche-t-elle pour [path] ? Les consoles web et les bornes ont déjà leur propre navigation.
bool sidebarFor(String path) {
  if (path == '/' || path.startsWith('/equipe') || path.startsWith('/cv/') || path.startsWith('/invitation/') || path == '/paiement') return false;
  if (!path.startsWith('/s/')) return true;
  final id = path.substring(3);
  return !_sansBarre.contains(id) && (gWidths[id] ?? 390) < 700;
}

/// Indique aux écrans que la barre latérale est visible : leur menu du bas est alors inutile.
class SidebarScope extends InheritedWidget {
  const SidebarScope({super.key, required super.child});
  static bool of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<SidebarScope>() != null;
  @override
  bool updateShouldNotify(SidebarScope oldWidget) => false;
}

/// Coquille adaptative : barre latérale à partir de 1024 px, plein écran en dessous.
class ResponsiveShell extends StatefulWidget {
  const ResponsiveShell({super.key, required this.router, required this.child});
  final GoRouter router;
  final Widget child;
  @override
  State<ResponsiveShell> createState() => _ResponsiveShellState();
}

class _ResponsiveShellState extends State<ResponsiveShell> {
  late String path = _current();

  String _current() {
    try {
      return widget.router.routeInformationProvider.value.uri.path;
    } catch (_) {
      return '';
    }
  }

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
  }

  @override
  void dispose() {
    widget.router.routerDelegate.removeListener(_onRoute);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final wide = !GScreen.mockupFrame && mq.size.width >= desktopFrom && sidebarFor(path);
    final side = wide ? sidebarWidth(mq.size.width) : 0.0;
    // la même structure dans les deux cas : changer de taille de fenêtre ne reconstruit pas la navigation
    final content = MediaQuery(data: mq.copyWith(size: Size(mq.size.width - side, mq.size.height)), child: widget.child);
    return Row(textDirection: TextDirection.ltr, children: [
      if (wide) SizedBox(width: side, child: _Sidebar(router: widget.router, path: path)),
      Expanded(child: wide ? SidebarScope(child: content) : content),
    ]);
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({required this.router, required this.path});
  final GoRouter router;
  final String path;

  static TextStyle _st(double size, FontWeight w, Color c) => TextStyle(inherit: false, fontFamily: 'PlusJakartaSans', fontSize: size, fontWeight: w, color: c, textBaseline: TextBaseline.alphabetic);

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        child: DecoratedBox(
          decoration: const BoxDecoration(border: Border(right: BorderSide(color: Color(0xFFE8E4EF)))),
          child: SafeArea(
            child: ListView(padding: const EdgeInsets.fromLTRB(12, 20, 12, 20), children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 18),
                child: Row(children: [
                  Image.asset(_logoBe, width: 36, height: 32, fit: BoxFit.contain, excludeFromSemantics: true),
                  const SizedBox(width: 10),
                  Expanded(child: Text('Boutik-École', maxLines: 1, overflow: TextOverflow.ellipsis, style: _st(20, FontWeight.w800, const Color(0xFF111015)))),
                ]),
              ),
              for (final (id, label, icon) in sidebarEntries)
                TourAnchor(
                  id: 'side.$id',
                  child: Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Material(
                    color: path == '/s/$id' ? const Color(0xFF111015) : Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => router.go('/s/$id'),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
                        child: Row(children: [
                          id == '231' ? Image.asset(_iconeKela, width: 24, height: 24, fit: BoxFit.contain, excludeFromSemantics: true) : Icon(icon, size: 21, color: path == '/s/$id' ? Colors.white : const Color(0xFF111015)),
                          const SizedBox(width: 12),
                          Expanded(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: _st(14, FontWeight.w600, path == '/s/$id' ? Colors.white : const Color(0xFF111015)))),
                        ]),
                      ),
                    ),
                  ),
                ),
                ),
            ]),
          ),
        ),
      );
}

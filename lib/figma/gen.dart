import 'gdata.dart' show gNetImage;
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart' hide Text;
import 'i18n.dart' show Text;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' show Consumer;
import 'live/account_menu.dart' show accountMenu, accountMenuEntries;
import 'live/tp_ui.dart' show TpRound;
import 'live/date_pick.dart';
import 'live/menu_global.dart' show SharedMenuScope;
import 'live/responsive.dart' show OrgShellScope, SidebarScope, tabletFrom;
import 'live/decisions.dart' show CmsPageOverlay, cmsPagesProvider;
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'gsound.dart';
import 'gaccess.dart';
import 'i18n.dart' show I18n;
import 'nav.dart';
import 'live/backend.dart' show Backend;
import 'live/geo_stub.dart' if (dart.library.js_interop) 'live/geo_web.dart' as geo;
import 'live/lfav.dart' show GHeartLive;

export 'gsound.dart';

/// Visuels de marque ou décoratifs conservés connecté (logo, formes 3D, avion, logos de paiement, fonds d'accueil) ; toute autre
/// image de `assets/figma/img/` est une photo de maquette (personnes, produits, lieux) : connecté, elle est remplacée par un aplat neutre.
const _decorImg = {
  '080dae98', '2b51b5d6', '2e8548b8', '73da21b1', '75d62324', 'aa1a076f', 'b896412c', 'c64e9a62', 'c7764301', 'dcc189ec',
  '6baf8125', 'a30d4e56', 'e48f8827', 'neutre',
  // illustrations des six catégories de « Votre besoin » (écran 191) : elles décrivent un choix, ce ne sont pas des données
  '4b7b6cea', '4ca68f79', '1574e42a', '768cf16e', 'e3a1b510', 'b69ab5f7',
};
/// Photo du compte connecté : elle remplace la photo de maquette de « Mariam » partout où l'écran dessine l'avatar du titulaire.
String gSelfAvatarUrl = '';
const _selfMockPhoto = 'assets/figma/img/d902a4aa';
String _selfPhoto(String a) => Backend.ready && gSelfAvatarUrl.isNotEmpty && a.startsWith(_selfMockPhoto) ? gSelfAvatarUrl : a;
bool gIsMockPhoto(String a) =>
    Backend.ready && a.startsWith('assets/figma/img/') && !_decorImg.any((k) => a.startsWith('assets/figma/img/$k'));

/// Primitives utilisées par le code généré depuis Figma (tool/figma_export/convert.py).
/// Ne pas éditer à la main les fichiers lib/figma/g/*.dart : ils sont régénérés.
const _jakarta = 'PlusJakartaSans';
const _inter = 'Inter';

/// Bloc d'un écran : étendue en hauteur et éléments qu'il contient.
typedef _Group = ({double from, double to, List<int> members});

class GScreen extends StatelessWidget {
  const GScreen({super.key, required this.w, required this.h, required List<Widget> children, this.radius = 0, this.bg, this.color}) : _source = children;
  final double w, h, radius;
  final Gradient? bg;
  final Color? color;
  final List<Widget> _source;

  /// Accessibilité des écrans de format mobile (qualification Android / WCAG 2.2 AA) : chaque zone tactile reçoit un nœud TalkBack
  /// « bouton » dont le libellé est le texte qu'elle recouvre ou qui la jouxte, et une zone de toucher d'au moins 48 × 48 dp
  /// (anneau invisible autour de la zone dessinée, jamais au-dessus d'une autre zone tactile située plus bas dans la pile).
  /// L'apparence ne change pas. Désactivable pour comparer avant / après.
  static bool a11y = true;
  static const minTarget = 48.0;
  static final _enhanced = Expando<List<Widget>>();

  /// Éléments de l'écran, avec l'accessibilité ajoutée pour les écrans de format mobile.
  List<Widget> get children => _enhanced[this] ??= (a11y ? _withA11y(_source, w, h, rings: w < 700) : _source);

  static String _nearestLabel(Rect r, List<GPos> texts) {
    GPos? best;
    var bestScore = double.infinity;
    for (final t in texts) {
      final tr = t.rect;
      final inside = r.contains(tr.center);
      final near = r.inflate(10).overlaps(tr);
      if (!inside && !near) continue;
      final score = (tr.center - r.center).distance + (inside ? 0 : 40);
      if (score < bestScore) {
        bestScore = score;
        best = t;
      }
    }
    return (best?.label ?? '').trim();
  }

  /// Texte le plus proche dans un rayon plus large (carte, vignette, icône sans texte propre) : même ligne d'abord, puis au-dessus / en dessous.
  static String _wideLabel(Rect r, List<GPos> texts) {
    GPos? best;
    var bestScore = 170.0;
    for (final t in texts) {
      final tr = t.rect;
      final sameRow = (tr.center.dy - r.center.dy).abs() < math.max(24.0, r.height / 2 + 8);
      final dx = tr.center.dx < r.left ? r.left - tr.center.dx : (tr.center.dx > r.right ? tr.center.dx - r.right : 0.0);
      final dy = tr.center.dy < r.top ? r.top - tr.center.dy : (tr.center.dy > r.bottom ? tr.center.dy - r.bottom : 0.0);
      final score = sameRow ? dx : dx + dy * 1.4 + 30;
      if (score < bestScore) {
        bestScore = score;
        best = t;
      }
    }
    return (best?.label ?? '').trim();
  }

  /// Rôle d'une zone d'après sa place dans l'écran (en-tête, barre du bas) quand aucun texte ne la décrit.
  static String _roleLabel(Rect r, double w, double h, List<Rect> bottomTaps) {
    if (r.top < 120 && r.left < 90) return 'Retour';
    if (r.top < 120 && r.right > w - 90) return r.width < 60 ? 'Options de l’écran' : 'Action de l’en-tête';
    if (r.top > h - 120) {
      final i = bottomTaps.indexWhere((q) => q == r);
      return 'Onglet de navigation ${i + 1} sur ${bottomTaps.length}';
    }
    return '';
  }

  static List<Widget> _withA11y(List<Widget> src, double w, double h, {bool rings = true}) {
    final texts = <GPos>[
      for (final c in src)
        if (c is GPos && !c.tap && c.kind == null && RegExp(r'[A-Za-zÀ-ÿ0-9]{2}').hasMatch(c.label ?? '')) c
    ];
    final taps = [for (final c in src) if (c is GPos && c.tap) c.rect];
    final bottomTaps = [for (final r in taps) if (r.top > h - 120) r]..sort((a, b) => a.left.compareTo(b.left));
    // Libellés précis : texte de la zone, texte voisin, rôle selon la place, texte le plus proche ; jamais un « Bouton » générique.
    final labels = <String>[];
    for (final c in src) {
      if (c is! GPos || !c.tap) continue;
      final r = c.rect;
      var l = (c.label ?? '').trim();
      if (l.isEmpty) l = _nearestLabel(r, texts);
      if (l.isEmpty) l = _roleLabel(r, w, h, bottomTaps);
      if (l.isEmpty) {
        final near = _wideLabel(r, texts);
        l = near.isEmpty ? 'Zone interactive de l’écran' : 'Ouvrir : $near';
      }
      labels.add(l);
    }
    // Libellés identiques sur un même écran : numérotés pour que TalkBack les distingue.
    final totals = <String, int>{};
    for (final l in labels) {
      totals[l] = (totals[l] ?? 0) + 1;
    }
    final seen = <String, int>{};
    for (var i = 0; i < labels.length; i++) {
      final l = labels[i];
      if ((totals[l] ?? 0) > 1 && !l.startsWith('Onglet de navigation')) {
        seen[l] = (seen[l] ?? 0) + 1;
        labels[i] = '$l, ${seen[l]} sur ${totals[l]}';
      }
    }
    final out = <Widget>[];
    var k = 0;
    for (final c in src) {
      if (c is GPos && c.kind != null && !c.tap) {
        // Interrupteur, case ou champ : libellé TalkBack = texte voisin (ou intitulé du champ).
        var l = (c.label ?? '').trim();
        if (l.isEmpty) l = _nearestLabel(c.rect.inflate(30), texts);
        if (l.isEmpty) l = _wideLabel(c.rect, texts);
        if (l.isEmpty) l = c.kind == 'field' ? 'Champ de saisie' : c.kind == 'toggle' ? 'Interrupteur' : 'Case à cocher';
        out.add(GPos(x: c.left!, y: c.top!, gw: c.gw, gh: c.gh, label: c.label, kind: c.kind, child: c.kind == 'field' ? Semantics(label: l, child: c.child) : MergeSemantics(child: Semantics(label: l, child: c.child))));
        continue;
      }
      if (c is! GPos || !c.tap) {
        out.add(c);
        continue;
      }
      final r = c.rect;
      final label = labels[k++];
      var e = r;
      if (rings && c.onTap != null) {
        final needW = math.max(0.0, minTarget - r.width), needH = math.max(0.0, minTarget - r.height);
        if (needW > 0 || needH > 0) {
          bool nested(Rect q) => (q.left <= r.left + 0.5 && q.top <= r.top + 0.5 && q.right >= r.right - 0.5 && q.bottom >= r.bottom - 0.5) || (r.left <= q.left + 0.5 && r.top <= q.top + 0.5 && r.right >= q.right - 0.5 && r.bottom >= q.bottom - 0.5);
          // Une zone distincte n'est jamais recouverte en son centre ; entre rangées collées, un chevauchement de bord (5, puis 10, puis 16 dp) est toléré
          // pour atteindre 48 dp. Une zone imbriquée (icône dans son cercle) fait partie du même bouton.
          bool free(Rect q0, double tol) => !taps.any((q) => q != r && !nested(q) && (q.overlaps(q0.deflate(tol)) || (tol > 5 && q0.contains(q.center))));
          final hs = needW > 0 ? [(needW / 2, needW / 2), (0.0, needW), (needW, 0.0), (needW / 2, 0.0), (0.0, needW / 2), (0.0, 0.0)] : [(0.0, 0.0)];
          final vs = needH > 0 ? [(needH / 2, needH / 2), (0.0, needH), (needH, 0.0), (needH / 2, 0.0), (0.0, needH / 2), (0.0, 0.0)] : [(0.0, 0.0)];
          for (final tol in const [5.0, 10.0, 16.0]) {
            var bestGain = 0.0;
            for (final hh in hs) {
              for (final vv in vs) {
                final q0 = Rect.fromLTRB(r.left - hh.$1, r.top - vv.$1, r.right + hh.$2, r.bottom + vv.$2);
                final gain = (hh.$1 + hh.$2) + (vv.$1 + vv.$2);
                if (gain > bestGain && free(q0, tol)) {
                  bestGain = gain;
                  e = q0;
                }
              }
            }
            if (e.width >= minTarget - 0.5 && e.height >= minTarget - 0.5) break;
          }
        }
      }
      // Le nœud TalkBack « bouton » couvre toute la zone de toucher (au moins 48 × 48 dp quand la place le permet) ; la zone dessinée reste au centre, intacte.
      final inner = e == r
          ? c.child
          : SizedBox(
              width: e.width,
              height: e.height,
              child: Stack(clipBehavior: Clip.none, children: [
                Positioned.fill(child: _ring(r, e, c.onTap!)),
                Positioned(left: r.left - e.left, top: r.top - e.top, width: r.width, height: r.height, child: c.child),
              ]),
            );
      out.add(GPos(
        x: e.left,
        y: e.top,
        gw: e.width,
        gh: e.height,
        tap: true,
        onTap: c.onTap,
        label: c.label,
        child: Semantics(container: true, button: true, enabled: true, label: label, onTap: c.onTap, child: ExcludeSemantics(child: inner)),
      ));
    }
    return out;
  }

  /// Anneau invisible autour de la zone dessinée : prolonge la zone de toucher sans toucher à l'apparence.
  static Widget _ring(Rect r, Rect e, VoidCallback onTap) {
    Widget strip(double l, double t, double w, double h) => w <= 0 || h <= 0 ? const SizedBox.shrink() : Positioned(left: l, top: t, width: w, height: h, child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTap, child: const SizedBox.expand()));
    final lw = r.left - e.left, rw = e.right - r.right, th = r.top - e.top, bh = e.bottom - r.bottom;
    return Stack(clipBehavior: Clip.none, children: [
      strip(0, 0, lw, e.height),
      strip(e.width - rw, 0, rw, e.height),
      strip(lw, 0, r.width, th),
      strip(lw, e.height - bh, r.width, bh),
    ]);
  }

  /// Rendu « cadre de maquette » (taille Figma exacte) : réservé aux rendus de référence et aux tests de coordonnées.
  static bool mockupFrame = false;

  /// Largeur maximale de la colonne des écrans de format mobile sur grand écran.
  static const maxColumn = 480.0;

  /// Largeur de la colonne d'un écran de format mobile selon la place disponible : 480 px au plus sur téléphone et petite fenêtre,
  /// puis plus large sur tablette et ordinateur (même composition, mise à l'échelle) pour que le contenu occupe la page.
  static double columnWidth(double available) => available < tabletFrom ? math.min(available, maxColumn) : (available >= 1100 ? 520.0 : (available >= 900 ? 500.0 : 480.0));

  /// Hauteur de la fausse barre d'état iOS dessinée dans les maquettes (9:41, réseau, batterie).
  static const statusBand = 44.0;

  @override
  Widget build(BuildContext context) {
    var id = '';
    try {
      id = GoRouterState.of(context).uri.path;
    } catch (_) {}
    final off = id.startsWith('/s/') && kSansVerre.contains(id.substring(3));
    var ecran = _avecMenu(context, id);
    if (!mockupFrame && w < 700 && OrgShellScope.of(context)) ecran = ecran._surTableauDeBord();
    return _GlassPolicy(off: off, child: ecran._buildScreen(context));
  }

  /// Rubrique ouverte dans le tableau de bord de l'organisation : fond uni du tableau de bord, sans les halos de la version mobile.
  GScreen _surTableauDeBord() => GScreen(w: w, h: h, radius: 0, color: const Color(0xFFF7F5FB), children: [
        for (final e in _source)
          if (!(e is GPos && !e.tap && e.rect.width >= 250 && e.rect.height >= 250 && (e.rect.left < 0 || e.rect.right > w))) e,
      ]);

  /// Écrans ouverts depuis le menu « trois points » (tous les rôles).
  static final Set<String> _ecransDuMenu = {
    for (final role in const ['client', 'student', 'company', 'dept', 'direction', 'finance', 'support', 'admin'])
      for (final (_, screen) in accountMenuEntries(role))
        if (screen != null) screen.replaceAll('_', '-'),
  };

  /// Ajoute l'icône « Tous les menus » en haut à droite d'un écran du menu qui n'offre aucun autre accès : il faut un rond
  /// de retour en en-tête (même hauteur), pas de menu du bas, et la place libre ; sinon l'écran reste tel quel.
  GScreen _avecMenu(BuildContext context, String path) {
    if (mockupFrame || w >= 700 || !path.startsWith('/s/') || !_ecransDuMenu.contains(path.substring(3)) || SidebarScope.of(context)) return this;
    Rect? retour;
    for (final e in _source) {
      if (e is! GPos) continue;
      final r = e.rect;
      // rond de retour : petit carré en haut à gauche, sous la barre d'état
      if (retour == null && r.left < 40 && r.top >= statusBand && r.top < 130 && r.width >= 36 && r.width <= 50 && (r.width - r.height).abs() < 3) retour = r;
      // menu du bas à cinq onglets (pas un simple grand bouton de même taille) : l'accès existe déjà
      if (!e.tap && r.top > h * 0.8 && r.width >= 330 && r.width <= 360 && r.height >= 54 && r.height <= 74 && _source.where((q) => q is GPos && q.tap && r.contains(q.rect.center)).length >= 3) return this;
    }
    if (retour == null) return this;
    final place = Rect.fromLTWH(w - 22 - 44, retour.center.dy - 24, 48, 48);
    for (final e in _source) {
      if (e is GPos && e.rect.height < h * 0.5 && e.rect.overlaps(place.deflate(3))) return this;
    }
    return GScreen(w: w, h: h, radius: radius, bg: bg, color: color, children: [
      ..._source,
      GPos(
        x: place.left,
        y: place.top,
        gw: place.width,
        gh: place.height,
        kind: 'menu',
        label: 'Tous les menus',
        child: Consumer(builder: (ctx, ref, _) => TpRound(icon: Icons.menu_rounded, label: 'Tous les menus', onTap: () => accountMenu(ctx, ref))),
      ),
    ]);
  }

  Widget _buildScreen(BuildContext context) {
    final canvas = SizedBox(
      width: w,
      height: h,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: DecoratedBox(
          decoration: BoxDecoration(gradient: bg, color: color),
          child: Stack(clipBehavior: Clip.hardEdge, children: children),
        ),
      ),
    );
    return Scaffold(
      backgroundColor: const Color(0xFFE9E6EE),
      resizeToAvoidBottomInset: false,
      body: LayoutBuilder(builder: (context, c) {
        // Téléphone : plein écran (largeur entière, hauteur entière), menus du bas fixes, contenu défilant jusqu'au bout.
        // Console web (toile de 1272 px) sur tablette ou téléphone : barre d'application, menu latéral en tiroir, contenu à une échelle lisible.
        if (!mockupFrame && w >= 1000 && c.maxWidth < 1000) return _web(context, c);
        // Borne ou tablette (toile de 700 à 999 px) plus large que l'écran : largeur adaptée, défilement vertical.
        if (!mockupFrame && w >= 700 && w < 1000 && c.maxWidth < w) {
          final s = c.maxWidth / w;
          return SingleChildScrollView(child: SizedBox(width: c.maxWidth, height: h * s, child: FittedBox(fit: BoxFit.fill, child: canvas)));
        }
        if (!mockupFrame && w < 700) {
          // tablette et ordinateur : les blocs de l'écran sont répartis en colonnes quand il y a de quoi les remplir
          final grand = c.maxWidth >= (OrgShellScope.of(context) ? 600 : tabletFrom);
          final colonnes = grand ? _columns(context, c) : null;
          if (colonnes != null) return colonnes;
          // connexion et inscription sur tablette et ordinateur : le formulaire centré sur le fond, sans cadre
          if (grand && _isAccountScreen(context) && c.maxWidth >= tabletFrom) return _acces(context, c);
          // Écran de format mobile sur tablette ou ordinateur : même composition plein écran que sur téléphone, mais dans une
          // colonne dont la largeur suit la place disponible ([columnWidth]), centrée sur le fond de l'écran lui-même (ni cadre de téléphone, ni fausse barre d'état).
          final aside = c.maxWidth >= 840 ? GScreen.asides[_screenId(context)] : null;
          // connexion, inscription et vérification : un formulaire centré sur son propre fond, sans volet d'illustration à côté
          var cw = aside != null ? math.min(c.maxWidth, maxColumn) : (_isAccountScreen(context) ? math.min(c.maxWidth, 480.0) : columnWidth(c.maxWidth));
          // assistante vocale : l'écran tient en entier, sinon le micro passait sous le bas de la page sur ordinateur
          if (c.maxWidth >= tabletFrom && _screenId(context) == '230') cw = math.min(cw, c.maxHeight * w / (h - statusBand));
          final column = _phone(context, BoxConstraints.tightFor(width: cw, height: c.maxHeight), sansHalos: c.maxWidth > cw + 0.5);
          if (c.maxWidth <= cw + 0.5) return column;
          if (aside != null) {
            return DecoratedBox(
              decoration: BoxDecoration(gradient: bg, color: color ?? (bg == null ? const Color(0xFFFFFFFF) : null)),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                SizedBox(width: cw, height: c.maxHeight, child: column),
                const SizedBox(width: 24),
                SizedBox(width: math.min(380.0, c.maxWidth - cw - 48), height: c.maxHeight, child: Align(alignment: Alignment.center, child: SingleChildScrollView(child: Material(type: MaterialType.transparency, child: aside(context))))),
              ]),
            );
          }
          // écran d'ouverture sur tablette et ordinateur : voir [_ouverture]
          if (const {'01', 'S1'}.contains(_screenId(context))) return _ouverture(c);
          return DecoratedBox(
            decoration: BoxDecoration(gradient: bg, color: color ?? (bg == null ? const Color(0xFFFFFFFF) : null)),
            child: Center(child: SizedBox(width: cw, height: c.maxHeight, child: column)),
          );
        }
        if (!mockupFrame && w >= 1000 && c.maxWidth >= 1000) return _console(context, c);
        if (h > 860 && w < 700) {
          // Maquette entière visible sans défilement tant qu'elle reste lisible :
          // ≥ 70 % de sa taille sur ordinateur, ≥ 85 % de la largeur disponible sur téléphone.
          final ws = math.min(1.0, c.maxWidth / w);
          final fit = math.min(c.maxWidth / w, c.maxHeight / h);
          if (h * ws > c.maxHeight + 1 && fit >= (c.maxWidth >= 600 ? 0.7 : 0.85 * ws)) {
            return Center(child: SizedBox(width: w * fit, height: h * fit, child: FittedBox(fit: BoxFit.fill, child: canvas)));
          }
          // Sinon : largeur adaptée, centrée si elle tient, défilement si l'écran est très long (jamais de contenu réduit ou inaccessible).
          final s = ws;
          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: c.maxHeight),
              child: Center(child: SizedBox(width: w * s, height: h * s, child: FittedBox(fit: BoxFit.fill, child: canvas))),
            ),
          );
        }
        if (math.min(c.maxWidth / w, c.maxHeight / h) < 0.6) {
          // Maquette d'ordinateur sur petit écran : affichée en entier, agrandissable au pincement (jusqu'à 100 %) et déplaçable.
          return InteractiveViewer(
            maxScale: math.max(1.0, math.max(w / c.maxWidth, h / c.maxHeight)),
            child: Center(child: FittedBox(fit: BoxFit.contain, child: canvas)),
          );
        }
        return Center(child: FittedBox(fit: BoxFit.contain, child: canvas));
      }),
    );
  }

  /// Console web sur ordinateur : le tableau de bord occupe toute la fenêtre (ni cadre arrondi, ni marges). Il prend la largeur ;
  /// s'il reste de la hauteur, le fond du menu latéral descend jusqu'en bas et sa carte de compte avec lui ; sinon la page défile.
  Widget _console(BuildContext context, BoxConstraints c) {
    final s = c.maxWidth / w;
    final plus = math.max(0.0, c.maxHeight / s - h);
    Widget suit(Widget e) {
      if (plus <= 0 || e is! GPos) return e;
      final r = e.rect;
      final fondMenu = !e.tap && r.left <= 0.5 && r.width <= 260 && r.top <= 60 && r.bottom >= h - 1;
      final piedMenu = r.right <= 242 && r.top >= h - 110 && r.bottom <= h;
      if (!fondMenu && !piedMenu) return e;
      return GPos(x: r.left, y: r.top + (piedMenu ? plus : 0), gw: r.width, gh: r.height + (fondMenu ? plus : 0), tap: e.tap, onTap: e.onTap, decor: e.decor, optionnel: e.optionnel, label: e.label, kind: e.kind, child: e.child);
    }

    final haut = h + plus;
    final toile = SizedBox(
      width: c.maxWidth,
      height: haut * s,
      child: FittedBox(
        fit: BoxFit.fill,
        child: SizedBox(width: w, height: haut, child: DecoratedBox(decoration: BoxDecoration(gradient: bg, color: color), child: Stack(clipBehavior: Clip.hardEdge, children: [for (final e in children) suit(e)]))),
      ),
    );
    return haut * s <= c.maxHeight + 1 ? toile : SingleChildScrollView(child: toile);
  }

  /// Largeur du menu latéral des consoles web dans la maquette.
  static const webSidebar = 208.0;

  /// Console web sur écran étroit : le menu latéral devient un tiroir (entrées reconstruites depuis les zones cliquables de la
  /// maquette), la barre du haut devient une barre d'application, et le contenu garde une échelle lisible (au moins 60 %),
  /// avec défilement horizontal si nécessaire.
  Widget _web(BuildContext context, BoxConstraints c) {
    final side = <GPos>[];
    final main = <Widget>[];
    for (final ch in children) {
      if (ch is GPos) {
        final r = ch.rect;
        if (r.right <= webSidebar + 2 && r.bottom <= 58) continue; // logo et titre de la barre du haut
        // zones cliquables du menu : leur largeur déborde sur le contenu dans la maquette, on se fie à leur centre
        if (ch.tap && ch.onTap != null && r.center.dx < webSidebar && r.top >= 56) {
          side.add(ch);
          continue;
        }
        if (r.right <= webSidebar + 2 && r.top >= 56) continue;
      }
      main.add(ch);
    }
    final labels = [for (final ch in children) if (ch is GPos && ch.label != null && ch.rect.right <= webSidebar + 2 && ch.rect.top >= 56) ch];
    final entries = <({String label, VoidCallback onTap, double y})>[];
    for (final t in side) {
      final box = t.rect.inflate(4);
      final hit = labels.where((l) => box.contains(l.rect.center)).toList();
      if (hit.isEmpty) continue;
      if (entries.any((e) => e.label == hit.first.label)) continue;
      entries.add((label: hit.first.label!, onTap: t.onTap!, y: t.rect.top));
    }
    entries.sort((a, b) => a.y.compareTo(b.y));
    // Console dont la maquette ne rend pas ses entrées de menu cliquables : accès aux rubriques du rôle et à l'accueil.
    if (entries.isEmpty) {
      entries.add((label: 'Mes rubriques', onTap: () => gEspace(context), y: 0));
      entries.add((label: 'Accueil', onTap: () => gTab(context, '03'), y: 1));
    }
    final mainW = w - webSidebar;
    final s = math.max(c.maxWidth / mainW, 0.6);
    final canvasW = mainW * s;
    return Scaffold(
      backgroundColor: color ?? const Color(0xFFF7F5FB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text('Boutik-École', style: TextStyle(fontFamily: 'PlusJakartaSans', fontWeight: FontWeight.w700, fontSize: 17, color: Color(0xFF18181B))),
        iconTheme: const IconThemeData(color: Color(0xFF111015)),
        // F-036 : les consoles affichées sur téléphone gardent le même menu « trois points » que les autres pages
        actions: [Consumer(builder: (ctx, ref, _) => IconButton(icon: const Icon(Icons.more_vert_rounded), tooltip: 'Tous les menus', onPressed: () => accountMenu(ctx, ref)))],
      ),
      drawer: Drawer(
        backgroundColor: Colors.white,
        child: SafeArea(
          child: ListView(children: [
            for (final e in entries)
              ListTile(
                title: Text(e.label, style: const TextStyle(fontFamily: 'PlusJakartaSans', fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF18181B))),
                onTap: () {
                  Navigator.of(context).pop();
                  e.onTap();
                },
              ),
          ]),
        ),
      ),
      body: SingleChildScrollView(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: canvasW,
            height: h * s,
            child: FittedBox(
              fit: BoxFit.fill,
              child: SizedBox(
                width: mainW,
                height: h,
                child: ClipRect(
                  child: Stack(clipBehavior: Clip.hardEdge, children: [
                    Positioned(left: -webSidebar, top: 0, width: w, height: h, child: Stack(clipBehavior: Clip.none, children: main)),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  static const _accountScreens = {'11', '12', '13', '14', '15', '16', '17', '18', '18b', '18c'};

  /// Volets affichés à droite de certains écrans sur ordinateur (numéro d'écran → contenu), enregistrés au démarrage.
  static final Map<String, WidgetBuilder> asides = {};

  String _screenId(BuildContext context) {
    try {
      final path = GoRouterState.of(context).uri.path;
      return path.startsWith('/s/') ? path.substring(3) : '';
    } catch (_) {
      return '';
    }
  }

  bool _isAccountScreen(BuildContext context) => _accountScreens.contains(_screenId(context));

  /// Largeur d'un formulaire de compte sur tablette et ordinateur : boutons et champs restent à taille humaine.
  static const largeurAcces = 400.0;

  /// Page d'accès (connexion, inscription) sur tablette et ordinateur : le formulaire est posé au centre, directement sur le fond
  /// de la page, sans photo à côté ni carte autour, et garde toute la hauteur.
  Widget _acces(BuildContext context, BoxConstraints c) {
    final cw = math.min(largeurAcces, c.maxWidth - 32);
    return DecoratedBox(
      decoration: BoxDecoration(gradient: bg, color: color ?? (bg == null ? const Color(0xFFFFFFFF) : null)),
      child: Center(child: SizedBox(width: cw, height: c.maxHeight, child: _phone(context, BoxConstraints.tightFor(width: cw, height: c.maxHeight), sansHalos: true))),
    );
  }

  /// Écrans qui gardent une seule colonne : démarrage, présentation et connexion.
  static const _oneColumn = {'S1', '01', '02', '11', '12', '13', '14', '15', '16', '17', '18', '18b', '18c', '230', '245', '252', 'A1', 'A3', '41', '222', 'L1'};

  /// Mise en colonnes d'un écran de format mobile sur tablette et ordinateur. Chaque bloc (groupe d'éléments qui se touchent en
  /// hauteur) garde sa composition d'origine, ses boutons et ses données ; les blocs sont répartis, dans l'ordre de lecture, sur
  /// deux ou trois colonnes. Renvoie null (une seule colonne, comme avant) pour un formulaire, un écran court, un écran d'un seul
  /// tenant ou contenant un élément dont la position n'est pas connue.
  Widget? _columns(BuildContext context, BoxConstraints c) {
    var id = '';
    try {
      id = GoRouterState.of(context).uri.path;
    } catch (_) {
      return null;
    }
    if (!id.startsWith('/s/') || _oneColumn.contains(id.substring(3))) return null;
    // Composant réel plein écran (profil, directs, discussion…) : il occupe la page. Il ne doit jamais être écarté comme un fond,
    // sinon seule la maquette vide placée dessous resterait visible.
    final reels = [for (final e in children) if (e is GPos && !e.tap && !e.decor && e.optionnel == null && e.rect.width >= w - 2 && e.rect.height >= h * 0.6) e];
    if (reels.isNotEmpty) return _liveWide(context, c, reels.last);
    final pages = [for (final e in children) if (e is GPos && e.optionnel != null) e.optionnel!];
    if (pages.isNotEmpty) {
      return Consumer(builder: (ctx, ref, _) {
        final publiees = ref.watch(cmsPagesProvider);
        // page éditoriale publiée : composition d'origine, en une colonne, pour qu'elle recouvre bien l'écran
        if (pages.any((p) => p.publiee(publiees))) return _uneColonne(ctx, c);
        return _colonnes(ctx, c) ?? _uneColonne(ctx, c);
      });
    }
    return _colonnes(context, c);
  }

  /// Écran d'ouverture en grand : le fond de la maquette (photo et voile) est étiré sur toute la page, une seule fois.
  Widget _ouverture(BoxConstraints c) {
    bool fond(Widget e) => e is GPos && e.decor && e.rect.width >= w - 2 && e.rect.height >= h * 0.9;
    final devant = [for (final e in children) if (!fond(e) && !(e is GPos && !e.tap && e.rect.bottom <= statusBand + 2 && e.rect.width < 120) && !(e is GPos && e.tap && e.rect.height >= h * 0.9)) e];
    final toucher = [for (final e in children) if (e is GPos && e.tap && e.rect.height >= h * 0.9) e.onTap].whereType<VoidCallback>().firstOrNull;
    // La photo est en hauteur : étirée sur une page large, elle serait floue et réduite aux vêtements. Sur une page plus large
    // que haute, elle occupe donc un volet à droite, à sa netteté d'origine, visages visibles ; le contenu reste à gauche.
    final fonds = [for (final e in children) if (fond(e)) FittedBox(fit: BoxFit.cover, alignment: const Alignment(0, -0.6), clipBehavior: Clip.hardEdge, child: (e as GPos).child)];
    final contenu = Center(child: FittedBox(fit: BoxFit.contain, child: SizedBox(width: w, height: h, child: Stack(clipBehavior: Clip.none, children: devant))));
    return ColoredBox(
      color: color ?? const Color(0xFF120F1A),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: toucher,
        child: c.maxWidth > c.maxHeight
            ? Row(children: [
                Expanded(child: contenu),
                SizedBox(key: const ValueKey('ouverture-photo'), width: math.min(c.maxWidth * .48, c.maxHeight * .72), height: c.maxHeight, child: Stack(fit: StackFit.expand, children: fonds)),
              ])
            : Stack(fit: StackFit.expand, children: [...fonds, contenu]),
      ),
    );
  }

  /// Composition d'origine dans une colonne centrée, sur le fond de l'écran.
  Widget _uneColonne(BuildContext context, BoxConstraints c) {
    final cw = columnWidth(c.maxWidth);
    return DecoratedBox(
      decoration: BoxDecoration(gradient: bg, color: color ?? (bg == null ? const Color(0xFFFFFFFF) : null)),
      child: Center(child: SizedBox(width: cw, height: c.maxHeight, child: _phone(context, BoxConstraints.tightFor(width: cw, height: c.maxHeight)))),
    );
  }

  /// Largeur maximale d'un composant réel plein écran sur tablette et ordinateur.
  static const maxLivePanel = 960.0;

  /// Écran bâti autour d'un composant réel plein écran : en-tête au-dessus s'il y en a un, composant élargi, menu du bas conservé
  /// quand la barre latérale n'est pas affichée. La maquette recouverte par le composant n'est pas dessinée.
  Widget _liveWide(BuildContext context, BoxConstraints c, GPos panel) {
    final r = panel.rect;
    final width = math.min(maxLivePanel, c.maxWidth - 32);
    Rect? pill;
    for (final e in children) {
      if (e is! GPos) continue;
      final q = e.rect;
      if (_estMenuDuBas(e)) pill = q;
    }
    bool haut(GPos e) => r.top > statusBand + 20 && e.rect.bottom <= r.top + 4 && e.rect.top >= statusBand - 6 && e.rect.height < 80;
    final entete = [for (final e in children) if (e is GPos && haut(e)) e];
    final menu = pill == null || SidebarScope.of(context) || SharedMenuScope.of(context)
        ? const <Widget>[]
        : [for (final e in children) if (e is GPos && Rect.fromLTRB(pill.left - 4, pill.top - 24, pill.right + 4, pill.bottom + 8).contains(e.rect.center) && !identical(e, panel)) e];
    Widget bande(List<Widget> kids, double from, double to) => Center(
          child: SizedBox(
            width: w,
            height: to - from,
            child: Stack(clipBehavior: Clip.none, children: [Positioned(left: 0, top: -from, width: w, height: h, child: Stack(clipBehavior: Clip.none, children: kids))]),
          ),
        );
    return Scaffold(
      key: const ValueKey('ecran-panneau'),
      backgroundColor: color ?? const Color(0xFFF7F5FB),
      body: DecoratedBox(
        decoration: BoxDecoration(gradient: bg, color: color),
        child: SafeArea(
          child: Column(children: [
            if (entete.isNotEmpty) bande(entete, statusBand, r.top),
            Expanded(child: Center(child: SizedBox(width: width, height: double.infinity, child: panel.child))),
            if (menu.isNotEmpty) bande(menu, pill!.top - 8, math.min(h, pill.bottom + 8)),
          ]),
        ),
      ),
    );
  }

  /// La pastille du menu du bas : même gabarit qu'un grand bouton d'action, mais elle porte au moins trois cibles.
  /// Sans ce contrôle, le bouton « Envoyer » ou « Enregistrer » d'un formulaire disparaissait avec le menu sur ordinateur.
  bool _estMenuDuBas(GPos e) {
    final r = e.rect;
    if (e.tap || r.top <= h * 0.8 || r.width < 330 || r.width > 360 || r.height < 54 || r.height > 74) return false;
    return children.where((q) => q is GPos && q.tap && r.inflate(2).contains(q.rect.center)).length >= 3;
  }

  Widget? _colonnes(BuildContext context, BoxConstraints c) {
    // formulaire : les blocs ne sont séparés que par un espace net, jamais entre un libellé et son champ
    final joint = children.where((e) => e is GPos && e.kind == 'field').length >= 2 ? 12.0 : 7.0;

    final blocks = <({Rect rect, List<Widget> kids, bool nav})>[];
    Rect? pill;
    for (final e in children) {
      if (e is! GPos) continue;
      final r = e.rect;
      if (_estMenuDuBas(e)) pill = r;
    }
    final navKids = <Widget>[];
    for (final e in children) {
      Rect r;
      if (e is GPos) {
        r = e.rect;
        final status = !e.tap && r.bottom <= statusBand + 2 && r.height <= 30.5 && r.width < 120;
        final notch = r.top <= 12 && r.width >= 90 && r.width <= 130 && r.height <= 34;
        final homeBar = r.height <= 6 && r.width >= 100 && r.width <= 150 && r.top >= h - 80;
        final halo = r.width >= 250 && r.height >= 250 && (r.left < 0 || r.right > w);
        final background = !e.tap && r.width >= w - 2 && r.height >= h * 0.6;
        if (status || notch || homeBar || halo || background) continue;
        if (pill != null && Rect.fromLTRB(pill.left - 4, pill.top - 24, pill.right + 4, pill.bottom + 8).contains(r.center)) {
          navKids.add(e);
          continue;
        }
      } else if (e is Positioned && e.child is GChoiceGroup) {
        final chips = (e.child as GChoiceGroup).chips;
        if (chips.isEmpty) continue;
        r = chips.map((q) => Rect.fromLTWH(q.x, q.y, q.w, q.h)).reduce((a, b) => a.expandToInclude(b));
      } else if (e is Positioned && e.width == 0 && e.height == 0) {
        continue; // élément masqué (show: false)
      } else {
        return null;
      }
      blocks.add((rect: r, kids: [e], nav: false));
    }
    if (blocks.isEmpty) return null;

    // fusion des éléments qui se chevauchent ou se touchent en hauteur
    final order = List<int>.generate(blocks.length, (i) => i)..sort((a, b) => blocks[a].rect.top.compareTo(blocks[b].rect.top));
    final groups = <_Group>[];
    bool grandPanneau(Widget k) => k is GPos && !k.tap && k.rect.width >= 300 && k.rect.height >= 400 && k.child is SizedBox && (k.child as SizedBox).child is LayoutBuilder;
    for (final i in order) {
      final r = blocks[i].rect;
      if (groups.isNotEmpty && r.top < groups.last.to + (grandPanneau(blocks[i].kids.single) ? -4 : joint)) {
        final last = groups.removeLast();
        groups.add((from: last.from, to: math.max(last.to, r.bottom), members: [...last.members, i]));
      } else {
        groups.add((from: r.top, to: r.bottom, members: [i]));
      }
    }
    final head = [for (final gr in groups) if (gr.from < 125 && gr.to <= 190) gr];
    final body = [for (final gr in groups) if (!head.contains(gr)) gr];
    final bodyH = body.fold<double>(0, (s, gr) => s + (gr.to - gr.from) + 14);
    final room = ((c.maxWidth - 48 + 24) / (330 + 24)).floor().clamp(1, 3);
    // un panneau unique (liste, fiche, fil) : on l'élargit au lieu de le laisser à la largeur d'un téléphone
    final panel = body.where((gr) {
      if (gr.members.length != 1) return false;
      final only = blocks[gr.members.first];
      final k = only.kids.single;
      return k is GPos && !k.tap && only.rect.width >= 300 && only.rect.height >= 400;
    }).toList();
    if (panel.length == 1) return _widePanel(context, c, head, body, panel.single, blocks);
    // peu de blocs ou contenu court : une seule colonne ; un grand bloc isolé donnerait une colonne vide à côté
    if (body.length < 2 || bodyH < (body.length >= 6 ? 430 : 520)) return null;
    // un seul grand bloc en tête (couverture, portrait, nom) suivi d'assez de contenu : il prend une colonne, le reste l'autre
    final geant = body.where((gr) => gr.to - gr.from > bodyH * 0.62).toList();
    final enTete = geant.length == 1 && identical(geant.single, body.first) && bodyH - (geant.single.to - geant.single.from) >= 200;
    if (geant.isNotEmpty && !enTete) return null;
    double haut(Iterable<_Group> g) => g.fold<double>(0, (t, gr) => t + (gr.to - gr.from) + 18);
    final nav = pill != null && !SidebarScope.of(context) && !SharedMenuScope.of(context) && navKids.isNotEmpty;
    final libre = c.maxHeight - 40 - (nav ? 90 : 0);
    // tablette tenue debout : une seule colonne agrandie remplit la hauteur ; deux petites colonnes laissaient la page vide
    final debout = c.maxHeight > c.maxWidth * 1.15 && math.min((c.maxWidth - 48) / w, libre / (haut(body) + haut(head))) >= 1.1;
    if (room < 2 && !debout) return null;
    final count = debout ? 1 : math.min(room, math.max(2, (bodyH / 620).ceil()));

    final columns = List.generate(count, (_) => <_Group>[]);
    final target = bodyH / count;
    var col = 0;
    var filled = 0.0;
    for (final gr in body) {
      final gh = gr.to - gr.from + 14;
      if (col < count - 1 && columns[col].isNotEmpty && (enTete || filled + gh / 2 > target) && !(enTete && col > 0)) {
        col++;
        filled = 0;
      }
      columns[col].add(gr);
      filled += gh;
    }
    if (!debout && columns.where((x) => x.isNotEmpty).length < 2) return null;

    // taille : les blocs grandissent avec la page (jusqu'à 145 %) tant que l'ensemble tient en hauteur
    final plusHaute = columns.map(haut).fold<double>(0, math.max) + haut(head);
    final large = (c.maxWidth - 48 - 24 * (count - 1)) / count / w;
    final bienvenue = const {'175', '176', '177', '178'}.contains(_screenId(context));
    final s = math.min(large, (libre / plusHaute).clamp(1.1, bienvenue ? 1.9 : 1.45));
    // écrans de bienvenue sur deux colonnes : la photo, à gauche, prend plus de place que la liste d'actions
    final echelles = List<double>.filled(count, s);
    if (bienvenue && count == 2) {
      final dispo = c.maxWidth - 48 - 24;
      echelles[0] = math.min(dispo * 0.6 / w, math.min(1.9, math.max(s, libre / (haut(columns[0]) + haut(head)))));
      echelles[1] = math.min(dispo * 0.4 / w, math.min(1.45, s));
    }
    final tient = [for (var k = 0; k < count; k++) haut(columns[k]) * echelles[k] + haut(head) * s].every((t) => t <= libre);
    Widget block(_Group gr, [int k = 0]) => _block(gr, blocks, echelles[k]);

    final gridW = [for (final e in echelles) w * e].fold<double>(0, (t, x) => t + x) + 24 * (count - 1);
    final navFrom = nav ? pill.top - 8 : 0.0, navTo = nav ? math.min(h, pill.bottom + 8) : 0.0;
    return Scaffold(
      key: const ValueKey('ecran-en-colonnes'),
      backgroundColor: color ?? const Color(0xFFF7F5FB),
      body: DecoratedBox(
        decoration: BoxDecoration(gradient: bg, color: color),
        child: SafeArea(
          child: Column(children: [
            Expanded(
              child: LayoutBuilder(builder: (context, zone) => SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: math.max(0, zone.maxHeight - 36)),
                  child: Align(
                    alignment: tient && !OrgShellScope.of(context) ? Alignment.center : Alignment.topCenter,
                    heightFactor: 1,
                    child: SizedBox(
                      width: gridW,
                      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                        for (final gr in head) _block(gr, blocks, s),
                        Row(crossAxisAlignment: tient ? CrossAxisAlignment.center : CrossAxisAlignment.start, children: [
                          for (var k = 0; k < count; k++) ...[
                            if (k > 0) const SizedBox(width: 24),
                            SizedBox(width: w * echelles[k], child: Column(children: [for (final gr in columns[k]) block(gr, k)])),
                          ],
                        ]),
                      ]),
                    ),
                  ),
                ),
              )),
            ),
            if (nav)
              Center(
                child: SizedBox(
                  width: w,
                  height: navTo - navFrom,
                  child: Stack(clipBehavior: Clip.none, children: [Positioned(left: 0, top: -navFrom, width: w, height: h, child: Stack(clipBehavior: Clip.none, children: navKids))]),
                ),
              ),
          ]),
        ),
      ),
    );
  }

  Widget _block(_Group gr, List<({Rect rect, List<Widget> kids, bool nav})> blocks, double s) {
    final from = math.max(0.0, gr.from - 2), to = gr.to + 2;
    final kids = [for (final i in (gr.members.toList()..sort())) ...blocks[i].kids];
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: SizedBox(
        width: w * s,
        height: (to - from) * s,
        child: FittedBox(
          fit: BoxFit.fill,
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: w,
            height: to - from,
            // aucun rognage : le bloc ne contient que ses propres éléments ; un texte qui prend une ligne de plus reste lisible
            child: Stack(clipBehavior: Clip.none, children: [Positioned(left: 0, top: -from, width: w, height: math.max(h, to), child: Stack(clipBehavior: Clip.none, children: kids))]),
          ),
        ),
      ),
    );
  }

  /// Écran dont le contenu est un panneau unique : l'en-tête et les boutons gardent leur taille, le panneau prend la largeur
  /// (900 px au plus) et la hauteur disponibles.
  Widget _widePanel(BuildContext context, BoxConstraints c, List<_Group> head, List<_Group> body, _Group panel, List<({Rect rect, List<Widget> kids, bool nav})> blocks) {
    final tableau = OrgShellScope.of(context);
    final width = math.min(tableau ? 1180.0 : 900.0, c.maxWidth - 44);
    final child = (blocks[panel.members.first].kids.single as GPos).child;
    final before = [...head, ...body.where((g) => g != panel && g.from < panel.from)];
    final after = body.where((g) => g != panel && g.from >= panel.from).toList();
    final used = [...before, ...after].fold<double>(0, (t, g) => t + (g.to - g.from) + 18);
    return Scaffold(
      key: const ValueKey('ecran-large'),
      backgroundColor: color ?? const Color(0xFFF7F5FB),
      body: DecoratedBox(
        decoration: BoxDecoration(gradient: bg, color: color),
        child: SafeArea(
          child: LayoutBuilder(builder: (context, box) {
            final height = math.max(420.0, box.maxHeight - used - 24);
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 12, 22, 12),
              child: Align(
                // tableau de bord : la rubrique part du bord de la zone de travail, comme le tableau lui-même
                alignment: tableau ? Alignment.topLeft : Alignment.topCenter,
                child: SizedBox(
                  width: width,
                  child: Column(children: [
                    for (final g in before) tableau ? Align(alignment: Alignment.centerLeft, child: _block(g, blocks, 1)) : _enTetePanneau(g, blocks),
                    SizedBox(width: width, height: height, child: child),
                    for (final g in after) _block(g, blocks, 1),
                  ]),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  /// En-tête d'une page à panneau large : un titre précédé d'un bouton retour, sans rien à droite, s'aligne sur le bord gauche
  /// du panneau ; tout autre bloc reste centré.
  Widget _enTetePanneau(_Group g, List<({Rect rect, List<Widget> kids, bool nav})> blocks) {
    final rects = [for (final i in g.members) blocks[i].rect];
    final gauche = rects.map((r) => r.left).reduce(math.min), droite = rects.map((r) => r.right).reduce(math.max);
    if (g.from >= 125 || gauche > 30 || droite > 355) return _block(g, blocks, 1);
    return Align(alignment: Alignment.centerLeft, child: Transform.translate(offset: Offset(-math.max(0.0, gauche), 0), child: _block(g, blocks, 1)));
  }

  /// Plein écran sur téléphone. La maquette est mise à l'échelle de la largeur réelle de l'écran (référence Figma : `w`),
  /// sans cadre ni marges ; la fausse barre d'état et la fausse barre d'accueil iOS sont retirées (le téléphone a les siennes) ;
  /// le menu du bas et les barres d'actions pleine largeur restent fixes en bas, et le contenu reçoit en bas un espace de
  /// leur hauteur pour que la dernière section soit entièrement visible au-dessus.
  Widget _phone(BuildContext context, BoxConstraints c, {bool sansHalos = false}) {
    final pad = MediaQuery.paddingOf(context);
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    var s = c.maxWidth / w;
    final rects = [for (final ch in children) ch is GPos ? ch.rect : null];
    final taps = [for (final ch in children) ch is GPos && ch.tap];

    final hidden = <int>{};
    for (var i = 0; i < children.length; i++) {
      final r = rects[i];
      if (r == null || taps[i]) continue;
      final status = r.bottom <= statusBand + 2 && r.height <= 30.5 && r.width < 120;
      final homeBar = r.height <= 6 && r.width >= 100 && r.width <= 150 && (r.center.dx - w / 2).abs() < 12 && r.top >= h - 80;
      // colonne au milieu d'un grand écran : les halos de couleur, coupés net à ses bords, dessinaient un cadre de téléphone
      final halo = sansHalos && r.width == 300 && r.height == 300;
      if (status || homeBar || halo) hidden.add(i);
    }

    final band = <int>{};
    Rect? pill;
    var hasBar = false;
    for (var i = 0; i < children.length; i++) {
      final r = rects[i];
      if (r == null || taps[i] || r.top <= h * 0.6) continue;
      final nav = r.width >= 330 && r.width <= 360 && r.height >= 54 && r.height <= 74 && r.left >= 8 && r.left <= 36 && r.top > h * 0.8 && (r.height >= 58 || r.top > h * 0.85);
      final bar = r.left <= 1 && r.width >= w - 2 && r.bottom >= h - 2 && r.height >= 40 && r.height <= 160;
      if (!nav && !bar) continue;
      if (nav && (pill == null || r.top > pill.top)) pill = r;
      if (bar) hasBar = true;
      final zone = nav ? Rect.fromLTRB(r.left - 4, r.top - 24, r.right + 4, r.bottom + 8) : Rect.fromLTRB(-1, r.top - 2, w + 1, h + 1);
      for (var j = i; j < children.length; j++) {
        final q = rects[j];
        if (q != null && !hidden.contains(j) && zone.contains(q.center)) band.add(j);
      }
    }
    var bandTop = h, bandBottom = 0.0;
    for (final j in band) {
      bandTop = math.min(bandTop, rects[j]!.top);
      bandBottom = math.max(bandBottom, math.min(h, rects[j]!.bottom));
    }

    // Début du contenu : sous la fausse barre d'état, mais jamais au milieu d'une icône (logo, cloche et son point rouge dépassent
    // la ligne de 44) : on remonte jusqu'au sommet du plus haut élément visible qui la franchit, pour qu'aucune icône ne soit coupée.
    var contentFrom = statusBand;
    for (var i = 0; i < children.length; i++) {
      final r = rects[i];
      if (r == null || hidden.contains(i) || band.contains(i) || r.bottom <= statusBand || r.top < 8 || r.height > 140 || r.width > 340) continue;
      if (r.top - 4 < contentFrom) contentFrom = math.max(0.0, r.top - 4);
    }

    // Écran d'une page (hauteur de maquette ≤ 900) : pleine largeur de l'écran, quelle que soit la taille du téléphone ; le contenu s'arrête
    // au menu, qui reste fixe en bas (aucun fond ajouté).
    final single = h <= 900;
    final bandExtent = band.isEmpty ? 0.0 : (bandBottom - bandTop + 8);
    final contentTo = single && band.isNotEmpty ? bandTop : h;
    Widget layer(List<Widget> kids, double from, double to, {Clip clip = Clip.hardEdge}) => SizedBox(
          width: w * s,
          height: (to - from) * s,
          child: FittedBox(
            fit: BoxFit.fill,
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: w,
              height: to - from,
              child: Stack(clipBehavior: clip, children: [
                Positioned(left: 0, top: -from, width: w, height: h, child: Stack(clipBehavior: Clip.none, children: kids)),
              ]),
            ),
          ),
        );

    // Menu du bas : cinq onglets reconstruits (Kéla, messages, accueil, réseau social, profil). La pastille sombre, cerclée
    // d'argent, suit l'onglet de l'écran affiché ; la loupe est devenue Kéla et le micro le réseau social.
    final swapped = <int>{};
    final extra = <Widget>[];
    if (pill != null) {
      const slotsX = [57.5, 124.0, 195.0, 266.0, 332.0];
      final bySlot = List.generate(5, (_) => <int>[]);
      for (final j in band) {
        final q = rects[j];
        if (q == null || q == pill || q.width > 70 || q.height > 70 || q.center.dy < pill.top - 4 || q.center.dy > pill.bottom + 4) continue;
        for (var k = 0; k < 5; k++) {
          if ((q.center.dx - slotsX[k]).abs() < 30) bySlot[k].add(j);
        }
      }
      if (bySlot.every((l) => l.isNotEmpty)) {
        for (final l in bySlot) {
          swapped.addAll(l);
        }
        var path = '';
        try {
          path = GoRouter.of(context).routeInformationProvider.value.uri.path;
        } catch (_) {}
        final id = path.startsWith('/s/') ? path.substring(3) : '';
        const kela = {'230', '231', 'A1', 'A2'};
        const reseau = {'244', '244b', '245', '246', '247', '248', '249', '250', '251', '252', '253', '254', '255'};
        final active = kela.contains(id) ? 0 : (id == '52' ? 1 : (id == '03' ? 2 : (reseau.contains(id) ? 3 : (id == '10' ? 4 : -1))));
        final cy = pill.center.dy;
        const targets = ['231', '52', '03', '244', '10'];
        Widget glyph(int k, Color c) => switch (k) {
              0 => Image.asset('assets/figma/img/2b51b5d6469cca917952ac344a2ddf9cc1440830.png', width: 30, height: 30, fit: BoxFit.contain),
              1 => Icon(Icons.chat_bubble_outline, size: 23, color: c),
              2 => Icon(Icons.home_rounded, size: 25, color: c),
              3 => Icon(Icons.groups_outlined, size: 25, color: c),
              _ => Icon(Icons.person_outline, size: 25, color: c),
            };
        for (var k = 0; k < 5; k++) {
          final on = k == active;
          extra.add(gP(
            slotsX[k] - 25,
            cy - 25,
            50,
            50,
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
              alignment: Alignment.center,
              decoration: on
                  ? BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const RadialGradient(colors: [Color(0xF22A2D36), Color(0xF20E0F14)]),
                      border: Border.all(color: const Color(0xB3E3E6EE), width: 1.6),
                      boxShadow: const [BoxShadow(color: Color(0x33FFFFFF), blurRadius: 6, spreadRadius: -1), BoxShadow(color: Color(0x29122640), offset: Offset(0, 4), blurRadius: 10)],
                    )
                  : const BoxDecoration(shape: BoxShape.circle),
              child: glyph(k, on ? Colors.white : const Color(0xFF111015)),
            ),
            tap: () => gTab(context, targets[k]),
          ));
        }
      }
    }
    final content = [for (var i = 0; i < children.length; i++) if (!band.contains(i) && !hidden.contains(i)) children[i]];
    final fixed = [for (var i = 0; i < children.length; i++) if (band.contains(i) && !swapped.contains(i)) children[i], ...extra];
    // barre latérale visible : le menu à cinq onglets du bas ferait double emploi (les barres d'actions restent)
    final sansMenu = swapped.isNotEmpty && (SidebarScope.of(context) || SharedMenuScope.of(context));
    final bandH = band.isEmpty || sansMenu ? 0.0 : (bandBottom - bandTop + 8) * s;
    // Barre d'actions pleine largeur (Continuer, Passer…) : les boutons reposent directement sur le fond de l'écran. Le contenu qui
    // défile derrière est masqué par le même fond, aligné sur le dégradé de l'écran entier (aucun aplat visible).
    Decoration? backing;
    double backingH = 0;
    // Aucun aplat derrière les boutons (Continuer, Passer…) : ils reposent directement sur le fond de la page.
    if (false && hasBar && band.isNotEmpty && !single) {
      backingH = (bandBottom - bandTop) * s + pad.bottom + 8;
      final g = bg;
      if (g != null && g.colors.length >= 2) {
        final viewH = c.maxHeight;
        final top = viewH - backingH;
        backing = BoxDecoration(gradient: LinearGradient(begin: Alignment(0, -2 * top / backingH - 1), end: Alignment(0, 2 * (viewH - top) / backingH - 1), colors: g.colors, stops: g.stops));
      } else {
        backing = BoxDecoration(color: color ?? const Color(0xFFFFFFFF));
      }
    }
    return DecoratedBox(
      decoration: BoxDecoration(gradient: bg, color: color ?? (bg == null ? const Color(0xFFFFFFFF) : null)),
      child: _PhoneBody(
        padding: EdgeInsets.only(top: pad.top, bottom: pad.bottom + bandH + keyboard),
        content: layer(content, contentFrom, contentTo, clip: single ? Clip.none : Clip.hardEdge),
        fixed: band.isEmpty || sansMenu ? null : (swapped.isEmpty ? layer(fixed, bandTop, bandBottom) : KeyedSubtree(key: gMenuKey, child: layer(fixed, bandTop, bandBottom))),
        bottom: pad.bottom,
        backing: backing,
        backingHeight: backingH,
        hideOnScroll: swapped.isNotEmpty,
      ),
    );
  }
}

/// Repère du menu du bas reconstruit (cinq onglets) dans l'arbre de widgets ; sert aux tests de parcours.
const gMenuKey = ValueKey<String>('menu-bas-reconstruit');

/// Corps d'un écran de téléphone : contenu défilant plein écran et menu du bas fixe. Un glissement vertical démarré sur le
/// menu fait défiler le contenu (le menu ne « mange » pas le geste), les appuis sur ses boutons restent des appuis.
class _PhoneBody extends StatefulWidget {
  const _PhoneBody({required this.padding, required this.content, required this.fixed, required this.bottom, this.backing, this.backingHeight = 0, this.hideOnScroll = false});

  /// Vrai quand [fixed] est le menu du bas : il se masque quand on fait défiler vers le bas et réapparaît dès qu'on remonte
  /// (comme Facebook). Les barres d'actions (Continuer, Payer…) restent toujours visibles.
  final bool hideOnScroll;
  final Decoration? backing;
  final double backingHeight;
  final EdgeInsets padding;
  final Widget content;
  final Widget? fixed;
  final double bottom;

  @override
  State<_PhoneBody> createState() => _PhoneBodyState();
}

class _PhoneBodyState extends State<_PhoneBody> {
  final _controller = ScrollController();
  bool _menuShown = true;

  bool _onScroll(ScrollNotification n) {
    if (!widget.hideOnScroll || n.depth != 0 || n is! ScrollUpdateNotification) return false;
    final d = n.scrollDelta ?? 0;
    // visible en haut de page, en remontant, et tout en bas (fin de page atteinte) ; masqué en descendant
    final shown = n.metrics.pixels <= 24 || d < -6 || n.metrics.extentAfter <= 2 ? true : (d > 6 ? false : _menuShown);
    if (shown != _menuShown) setState(() => _menuShown = shown);
    return false;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _drag(DragUpdateDetails d) {
    if (!_controller.hasClients) return;
    final p = _controller.position;
    _controller.jumpTo((p.pixels - d.delta.dy).clamp(p.minScrollExtent, p.maxScrollExtent));
  }

  @override
  Widget build(BuildContext context) {
    return Stack(children: [
      Positioned.fill(
        child: NotificationListener<ScrollNotification>(
          onNotification: _onScroll,
          child: SingleChildScrollView(controller: _controller, padding: widget.padding, child: Align(alignment: Alignment.topCenter, child: widget.content)),
        ),
      ),
      if (widget.backing != null) Positioned(left: 0, right: 0, bottom: 0, height: widget.backingHeight, child: IgnorePointer(child: DecoratedBox(decoration: widget.backing!))),
      if (widget.fixed != null)
        Positioned(
          left: 0,
          right: 0,
          bottom: widget.bottom,
          child: IgnorePointer(
            ignoring: widget.hideOnScroll && !_menuShown,
            child: AnimatedSlide(
              offset: widget.hideOnScroll && !_menuShown ? const Offset(0, 1.4) : Offset.zero,
              duration: GAnim.enabled ? const Duration(milliseconds: 220) : Duration.zero,
              curve: Curves.easeOut,
              child: Center(child: GestureDetector(onVerticalDragUpdate: _drag, child: widget.fixed)),
            ),
          ),
        ),
    ]);
  }
}

/// Positionne un élément (avec rotation, opacité, animation d'entrée, effet ambiant et retour tactile).
/// Boîtes pleines noires : ce sont les boutons d'action principale de la maquette.
final _pleins = Expando<bool>();

Widget gP(double x, double y, double w, double h, Widget child,
    {double rot = 0, double op = 1, VoidCallback? tap, String? fx, String sound = 'click', bool show = true}) {
  if (!show) return const Positioned(left: 0, top: 0, width: 0, height: 0, child: SizedBox.shrink());
  final kind = child is GToggle ? 'toggle' : child is GField ? 'field' : child is GCheck ? 'check' : child is GChoiceGroup ? 'chips' : null;
  if (child is GToggle && GScreen.a11y && child.padX == 0 && child.padY == 0 && (w < GScreen.minTarget || h < GScreen.minTarget)) {
    final px = math.max(0.0, (GScreen.minTarget - w) / 2), py = math.max(0.0, (GScreen.minTarget - h) / 2);
    return gP(x - px, y - py, w + 2 * px, h + 2 * py,
        GToggle(on: child.on, onColor: child.onColor, offColor: child.offColor, knob: child.knob, knobColor: child.knobColor, onChanged: child.onChanged, padX: px, padY: py),
        rot: rot, op: op, tap: tap, fx: fx, sound: sound);
  }
  if ((child is GHeart || child is GHeartLive) && GScreen.a11y && (w < GScreen.minTarget || h < GScreen.minTarget)) {
    final px = math.max(0.0, (GScreen.minTarget - w) / 2), py = math.max(0.0, (GScreen.minTarget - h) / 2);
    final pad = EdgeInsets.symmetric(horizontal: px, vertical: py);
    return gP(x - px, y - py, w + 2 * px, h + 2 * py, child is GHeart ? GHeart(pad: pad) : GHeartLive(title: (child as GHeartLive).title, pad: pad), rot: rot, op: op, tap: tap, fx: fx, sound: sound);
  }
  if (child is GCheck && GScreen.a11y && child.padX == 0 && child.padY == 0 && (w < GScreen.minTarget || h < GScreen.minTarget)) {
    final px = math.max(0.0, (GScreen.minTarget - w) / 2), py = math.max(0.0, (GScreen.minTarget - h) / 2);
    return gP(x - px, y - py, w + 2 * px, h + 2 * py,
        GCheck(on: child.on, onColor: child.onColor, offColor: child.offColor, radius: child.radius, border: child.border, padX: px, padY: py),
        rot: rot, op: op, tap: tap, fx: fx, sound: sound);
  }
  Widget c = SizedBox(width: w, height: h, child: child);
  if (fx != null && GAnim.enabled) c = GFx(kind: fx, seed: x * 7 + y, child: c);
  if (rot != 0) c = Transform.rotate(angle: rot, alignment: Alignment.topLeft, child: c);
  if (op < 1) c = Opacity(opacity: op, child: c);
  if (tap != null && _pleins[child] == true && w >= 120 && h >= 36 && h <= 64) c = GVie(child: c);
  if (tap != null) c = GPress(onTap: tap, sound: sound, child: c);
  if (GAnim.enabled && w * h < 140000) c = GEnter(delay: Duration(milliseconds: (y * 0.5).clamp(0, 520).round()), child: c);
  return GPos(x: x, y: y, gw: w, gh: h, tap: tap != null, onTap: tap, decor: _decors[child] == true, optionnel: child is CmsPageOverlay ? child : null, label: child is GTextBox ? child.label : (child is GField && child.hint.isNotEmpty ? child.hint : null), kind: kind, child: c);
}

Widget gTap(double x, double y, double w, double h, VoidCallback tap) =>
    GPos(x: x, y: y, gw: w, gh: h, tap: true, onTap: tap, child: GPress(onTap: tap, sound: 'whoosh', flash: true, child: SizedBox(width: w, height: h)));

/// Élément positionné de la maquette qui connaît son rectangle (pour l'adaptation plein écran des téléphones).
class GPos extends Positioned {
  const GPos({super.key, required double x, required double y, required this.gw, required this.gh, this.tap = false, this.onTap, this.label, this.kind, this.decor = false, this.optionnel, required super.child})
      : super(left: x, top: y);
  final double gw, gh;
  final bool tap;

  /// Décor de la maquette (rectangle, image) : il peut être écarté d'une mise en page ; un composant réel, jamais.
  final bool decor;

  /// Page éditoriale facultative : elle ne couvre l'écran que si l'administrateur l'a publiée.
  final CmsPageOverlay? optionnel;

  /// Composant interactif sans zone tactile générique (interrupteur, champ, case, pastilles) : libellé TalkBack ajouté par l'écran.
  final String? kind;

  /// Action de la zone cliquable et libellé du texte, pour reconstruire les menus latéraux (consoles web).
  final VoidCallback? onTap;
  final String? label;
  Rect get rect => Rect.fromLTWH(left!, top!, gw, gh);
}

BorderRadius _br(List<double>? r) => r == null
    ? BorderRadius.zero
    : BorderRadius.only(
        topLeft: Radius.circular(r[0]),
        topRight: Radius.circular(r[1]),
        bottomRight: Radius.circular(r[2]),
        bottomLeft: Radius.circular(r[3]),
      );

/// Rectangle / ellipse / carte, avec dégradé, image, ombres, flous.
/// Un fond « verre » (flou d'arrière-plan) est conservé par défaut (menu du bas, boutons, cartes validés) ; il est retiré uniquement
/// sur les écrans de [kSansVerre], où le texte et les icônes reposent directement sur le fond de la page.
Widget gBox({
  Color? color,
  Gradient? gradient,
  List<double>? radii,
  Color? border,
  double bw = 1,
  List<BoxShadow>? shadows,
  bool oval = false,
  String? image,
  BoxFit fit = BoxFit.cover,
  double layerBlur = 0,
  double backBlur = 0,
  bool decor = false,
}) {
  // logo Boutik-École des maquettes : masqué quand l'en-tête ou la barre latérale le montre déjà (jamais deux logos)
  if (image != null && image.endsWith('2e8548b8fa2eb7935169a49b6595e1aa760c7c62.png')) {
    return Builder(builder: (context) => SidebarScope.of(context) ? const SizedBox.shrink() : _gBoxBuild(color: color, gradient: gradient, radii: radii, border: border, bw: bw, shadows: shadows, oval: oval, image: image, fit: fit));
  }
  if (backBlur > 0 && image == null) {
    return _commeDecor(_GGlassBox(make: () => _gBoxBuild(color: color, gradient: gradient, radii: radii, border: border, bw: bw, shadows: shadows, oval: oval, image: image, fit: fit, layerBlur: layerBlur, backBlur: backBlur)));
  }
  final boite = _commeDecor(_gBoxBuild(color: color, gradient: gradient, radii: radii, border: border, bw: bw, shadows: shadows, oval: oval, image: image, fit: fit, layerBlur: layerBlur, backBlur: backBlur, decor: decor));
  if (color == const Color(0xFF111015) && image == null) _pleins[boite] = true;
  return boite;
}

final _decors = Expando<bool>();
Widget _commeDecor(Widget w) {
  _decors[w] = true;
  return w;
}

/// Rond en verre dépoli derrière la flèche de retour (même dessin que la flèche des pages « Mes projets »). Il garde toujours son verre,
/// y compris sur les écrans sans fond verre : seules les surfaces de contenu en sont privées.
class GGlassCircle extends StatelessWidget {
  const GGlassCircle({super.key});
  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: ClipOval(
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 13, sigmaY: 13),
            child: DecoratedBox(decoration: BoxDecoration(color: const Color(0x99FFFFFF), shape: BoxShape.circle, border: Border.all(color: const Color(0xFFFFFFFF), width: 1.5), boxShadow: const [BoxShadow(color: Color(0x24403366), offset: Offset(0, 3), blurRadius: 8)])),
          ),
        ),
      );
}

/// Écrans (maquette) sans fond verre : pages ouvertes depuis le profil étudiant et les espaces réseau, communauté, talents,
/// ateliers, alertes, départements, accueils et intégrations. Le menu du bas (pastille 330–360 × 54–74) garde toujours son verre.
const kSansVerre = <String>{
  '01', '02', '10', '13', '18b', '18c', '19', '72', '73', '74', '77', '100', '101', '103', '104', '105', '106', '107', '148-1', '148-2', '149', '150-1',
  '151', '152', '153', '155', '156', '157', '158', '159', '160', '161', '162', '163', '164', '165', '166', '167', '175', '176', '177', '178', '179',
  '203', '204', '205', '214', '215', '216', '217', '218', '219', '220', '221', '222', '223', '224', '225', '226', '227', '228', '229', '236', '240',
  '241', '242', '243', '244', '244b', '245', '246', '247', '248', '249', '250', '250b', '251', '252', '253', '253b', '254', '271', '272', '273', '274',
  '280', 'P1', 'P2', 'P3', 'P4', 'P5', 'V1', 'L1',
};

/// Politique « verre » de l'écran affiché, fournie par [GScreen].
class _GlassPolicy extends InheritedWidget {
  const _GlassPolicy({required this.off, required super.child});
  final bool off;
  @override
  bool updateShouldNotify(_GlassPolicy old) => off != old.off;
}

class _GGlassBox extends StatelessWidget {
  const _GGlassBox({required this.make});
  final Widget Function() make;
  @override
  Widget build(BuildContext context) {
    final off = context.dependOnInheritedWidgetOfExactType<_GlassPolicy>()?.off ?? false;
    if (!off) return make();
    return LayoutBuilder(builder: (context, c) {
      final menu = c.maxWidth >= 330 && c.maxWidth <= 360 && c.maxHeight >= 54 && c.maxHeight <= 74;
      // Les ronds de bouton (retour, recherche, trois points, cloche…) gardent toujours leur verre : seules les grandes surfaces en sont privées.
      final bouton = c.maxWidth <= 64 && c.maxHeight <= 64;
      return menu || bouton ? make() : const SizedBox.expand();
    });
  }
}

Widget _gBoxBuild({
  Color? color,
  Gradient? gradient,
  List<double>? radii,
  Color? border,
  double bw = 1,
  List<BoxShadow>? shadows,
  bool oval = false,
  String? image,
  BoxFit fit = BoxFit.cover,
  double layerBlur = 0,
  double backBlur = 0,
  bool decor = false,
}) {
  if (image != null) image = _selfPhoto(image);
  if (image != null && !decor && gIsMockPhoto(image)) image = 'placeholder';
  final deco = BoxDecoration(
    color: color ?? (image == 'placeholder' ? const Color(0xFFEDE9F6) : null),
    gradient: gradient,
    shape: oval ? BoxShape.circle : BoxShape.rectangle,
    borderRadius: oval ? null : _br(radii),
    border: border == null ? null : Border.all(color: border, width: bw),
    boxShadow: shadows,
    image: image == null || image == 'placeholder' ? null : DecorationImage(image: image.startsWith('http') ? NetworkImage(image) as ImageProvider : AssetImage(image), fit: fit, filterQuality: FilterQuality.high, onError: (_, _) {}),
  );
  Widget w = DecoratedBox(decoration: deco, child: const SizedBox.expand());
  if (backBlur > 0) {
    w = Stack(fit: StackFit.expand, children: [
      ClipPath(
        clipper: _ShapeClipper(oval, radii),
        child: BackdropFilter(filter: ui.ImageFilter.blur(sigmaX: backBlur / 2, sigmaY: backBlur / 2), child: const SizedBox.expand()),
      ),
      w,
    ]);
  }
  if (layerBlur > 0) w = ImageFiltered(imageFilter: ui.ImageFilter.blur(sigmaX: layerBlur / 2, sigmaY: layerBlur / 2), child: w);
  return w;
}

class _ShapeClipper extends CustomClipper<Path> {
  _ShapeClipper(this.oval, this.radii);
  final bool oval;
  final List<double>? radii;
  @override
  Path getClip(Size s) {
    final r = Offset.zero & s;
    return oval ? (Path()..addOval(r)) : (Path()..addRRect(_br(radii).toRRect(r)));
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> old) => false;
}

/// Contraste (WCAG 2.2 AA, 4,5:1) des petits textes : même teinte que la maquette, un cran plus foncée quand la taille est petite
/// (gris secondaire 57545F -> 4A4854 ; rouge d'état E5484D -> B42318). Les grands textes et les couleurs de marque ne bougent pas.
Color _legible(Color c, double size) {
  if (size > 14) return c;
  if (c.toARGB32() == 0xFF57545F) return const Color(0xFF4A4854);
  if (c.toARGB32() == 0xFFE5484D) return const Color(0xFFB42318);
  return c;
}

TextStyle _ts(double size, Color color, int weight, bool inter, double? lh, double? ls, [TextDecoration? deco]) => TextStyle(
      inherit: false,
      textBaseline: TextBaseline.alphabetic,
      fontFamily: inter ? _inter : _jakarta,
      fontSize: size,
      fontWeight: FontWeight.values[((weight ~/ 100).clamp(1, 9)) - 1],
      color: _legible(color, size),
      height: lh == null ? null : lh / size,
      letterSpacing: ls,
      decoration: deco ?? TextDecoration.none,
      leadingDistribution: TextLeadingDistribution.even,
    );

/// Texte d'un seul style. [wrap] = boîte de largeur fixe (retour à la ligne) ; sinon une ligne.
Widget gText(String s, double size, Color color,
    {int weight = 400, bool inter = false, double? lh, double? ls, TextAlign align = TextAlign.left, bool wrap = false, TextDecoration? deco, int? maxLines}) {
  final t = Builder(builder: (ctx) => Text(s,
      style: _ts(size, (MediaQuery.maybeHighContrastOf(ctx) ?? false) ? GAccess.contrast(color) : color, weight, inter, lh, ls, deco),
      textAlign: align,
      softWrap: wrap,
      maxLines: maxLines,
      overflow: maxLines != null ? TextOverflow.ellipsis : TextOverflow.visible,
      textHeightBehavior: const TextHeightBehavior(leadingDistribution: TextLeadingDistribution.even)));
  if (wrap) return GTextBox(label: s, child: t);
  // le texte garde sa largeur naturelle ; il reste centré (ou à droite) dans sa case quand la maquette le demande
  final place = switch (align) { TextAlign.center => Alignment.topCenter, TextAlign.right || TextAlign.end => Alignment.topRight, _ => Alignment.topLeft };
  return GTextBox(label: s, child: OverflowBox(alignment: place, minWidth: 0, maxWidth: double.infinity, child: t));
}

/// Texte de la maquette : garde son libellé pour reconstruire les menus latéraux des consoles web en tiroir.
class GTextBox extends IgnorePointer {
  const GTextBox({super.key, required this.label, required super.child});
  final String label;
}

/// Texte à plusieurs styles : chaque run = (texte, taille, poids, couleur).
Widget gRich(List<(String, double, int, Color)> runs,
    {bool inter = false, double? lh, double? ls, TextAlign align = TextAlign.left, bool wrap = false}) {
  final t = Text.rich(
    TextSpan(children: [for (final r in runs) TextSpan(text: r.$1, style: _ts(r.$2, r.$4, r.$3, inter, lh, ls))]),
    textAlign: align,
    softWrap: wrap,
    overflow: TextOverflow.visible,
    textHeightBehavior: const TextHeightBehavior(leadingDistribution: TextLeadingDistribution.even),
  );
  if (wrap) return IgnorePointer(child: t);
  return IgnorePointer(child: OverflowBox(alignment: Alignment.topLeft, minWidth: 0, maxWidth: double.infinity, child: t));
}

/// Vrai sur ordinateur (largeur de la fenêtre d'au moins 900) : les pages d'accès y sont au premier niveau, sans flèche de retour.
bool gEcranLarge(BuildContext c) {
  final v = View.of(c);
  return v.physicalSize.width / v.devicePixelRatio >= 900;
}

/// Affiche l'élément seulement sur téléphone et tablette.
Widget gSurPetit(Widget child) => Builder(builder: (c) => gEcranLarge(c) ? const SizedBox.shrink() : child);

Widget gImg(String raw, {BoxFit fit = BoxFit.fill}) => _commeDecor(_gImg(_selfPhoto(raw), fit));

/// Pictogramme vectoriel recoloré (ex. coches blanches sur un bandeau sombre).
Widget gImgTint(String asset, Color color, {BoxFit fit = BoxFit.fill}) => IgnorePointer(child: SvgPicture.asset(asset, fit: fit, colorFilter: ColorFilter.mode(color, BlendMode.srcIn)));

Widget _gImg(String asset, BoxFit fit) => gIsMockPhoto(asset) ? const IgnorePointer(child: ColoredBox(color: Color(0xFFEDE9F6))) : IgnorePointer(
      child: asset.endsWith('.svg')
          ? SvgPicture.asset(asset, fit: fit)
          : (asset.startsWith('http')
              ? gNetImage(asset, fit: fit, filterQuality: FilterQuality.high, gaplessPlayback: true, errorBuilder: (_, _, _) => const ColoredBox(color: Color(0xFFEDE9F6)))
              : Image.asset(asset, fit: fit, filterQuality: FilterQuality.high, gaplessPlayback: true)),
    );

/// Cadre qui rogne son contenu (photos qui débordent). Les enfants sont en coordonnées locales.
Widget gClip(double x, double y, double w, double h, List<double>? radii, List<Widget> children) => Positioned(
      left: x,
      top: y,
      child: SizedBox(
        width: w,
        height: h,
        child: ClipRRect(borderRadius: _br(radii), child: Stack(clipBehavior: Clip.hardEdge, children: children)),
      ),
    );

// ---------------------------------------------------------------- couche dynamique

/// Message bref pour les actions simulées (démonstration).
OverlayEntry? _toastEntry;

/// Dans une fenêtre, un volet ou un dialogue (ou quand un écran s'est ouvert par-dessus), le bandeau classique se cachait DERRIÈRE : le
/// message n'était jamais vu et le bouton semblait inerte. Le message s'affiche alors dans la couche racine, au-dessus de tout.
void _gToastOnTop(BuildContext context, String message) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  _toastEntry?.remove();
  late final OverlayEntry entry;
  entry = OverlayEntry(builder: (c) => _GToastView(message: message, onDone: () {
        if (_toastEntry == entry) _toastEntry = null;
        entry.remove();
      }));
  _toastEntry = entry;
  overlay.insert(entry);
}

class _GToastView extends StatefulWidget {
  const _GToastView({required this.message, required this.onDone});
  final String message;
  final VoidCallback onDone;
  @override
  State<_GToastView> createState() => _GToastViewState();
}

class _GToastViewState extends State<_GToastView> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2800))
    ..forward().whenComplete(() {
      if (mounted) widget.onDone();
    });

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final w = math.min(340.0, mq.size.width - 32);
    return Positioned(
      left: (mq.size.width - w) / 2,
      width: w,
      bottom: math.max(mq.viewInsets.bottom, mq.padding.bottom) + 40,
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, child) {
            final t = _c.value;
            final o = t < 0.1 ? t / 0.1 : (t > 0.88 ? (1 - t) / 0.12 : 1.0);
            return Opacity(opacity: o.clamp(0.0, 1.0), child: child);
          },
          child: Material(
            color: Colors.transparent,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
              decoration: BoxDecoration(color: const Color(0xFF111015), borderRadius: BorderRadius.circular(18), boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 12, offset: Offset(0, 4))]),
              child: Row(mainAxisSize: MainAxisSize.min, children: [const GSuccessBadge(), const SizedBox(width: 10), Flexible(child: Text(widget.message, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontFamily: _jakarta, fontSize: 13.5, fontWeight: FontWeight.w600, color: Colors.white, decoration: TextDecoration.none)))]),
            ),
          ),
        ),
      ),
    );
  }
}

/// Pictogramme de réussite en volume (icône 3D fournie pour le projet), sur une pastille claire.
class GSuccessBadge extends StatelessWidget {
  const GSuccessBadge({super.key});
  @override
  Widget build(BuildContext context) => Container(
        width: 30,
        height: 30,
        decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
        child: Image.asset('assets/images/icone3d_cible.png', cacheWidth: 120, errorBuilder: (_, _, _) => const Icon(Icons.check_circle_rounded, size: 20, color: Color(0xFF1B8A5A))),
      );
}

void gToast(BuildContext context, String message) {
  final m = ScaffoldMessenger.maybeOf(context);
  GSound.play('success');
  GAccess.speak(I18n.tr(message));
  final route = ModalRoute.of(context);
  if (route != null && (route is! PageRoute || !route.isCurrent)) {
    _gToastOnTop(context, message);
    return;
  }
  final w = math.min(520.0, MediaQuery.sizeOf(context).width - 32);
  m?.hideCurrentSnackBar();
  m?.showSnackBar(SnackBar(
    // une seule ligne : pictogramme de réussite puis le message
    content: Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
      const GSuccessBadge(),
      const SizedBox(width: 10),
      Flexible(child: Text(message, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontFamily: _jakarta, fontSize: 13.5, fontWeight: FontWeight.w600, color: Colors.white))),
    ]),
    duration: const Duration(milliseconds: 1800),
    behavior: SnackBarBehavior.floating,
    backgroundColor: const Color(0xFF111015),
    // Au-dessus de la barre d'actions du bas : le message ne doit jamais recouvrir (et bloquer) un bouton.
    margin: EdgeInsets.fromLTRB((MediaQuery.sizeOf(context).width - w) / 2, 0, (MediaQuery.sizeOf(context).width - w) / 2, 112),
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    elevation: 6,
  ));
}

/// Fenêtre de dialogue contenue : largeur limitée, voile léger (jamais plein écran noir).
Future<T?> gDialog<T>({required BuildContext context, required WidgetBuilder builder}) => showDialog<T>(
      context: context,
      barrierColor: const Color(0x40111015),
      builder: (ctx) => Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 380), child: builder(ctx))),
    );

/// Fenêtre d'information (titre, message, un bouton) : pour les erreurs importantes qui ne doivent pas se réduire à une ligne de texte.
Future<void> gAlert(BuildContext context, String title, String message, {String button = 'Compris'}) {
  GAccess.speak('${I18n.tr(title)}. ${I18n.tr(message)}');
  const st = TextStyle(inherit: false, fontFamily: 'PlusJakartaSans', fontSize: 14, height: 1.45, color: Color(0xFF4A4854), textBaseline: TextBaseline.alphabetic);
  return gDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: Text(title, style: st.copyWith(fontSize: 17, fontWeight: FontWeight.w700, color: const Color(0xFF111015))),
      content: Text(message, style: st),
      actions: [TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(button, style: st.copyWith(fontWeight: FontWeight.w700, color: const Color(0xFF111015))))],
    ),
  );
}

/// Confirmation d'un « Enregistrer » ou d'un « Envoyer » réussi : elle reste ouverte jusqu'au bouton « Fermer »
/// (ni disparition automatique, ni fermeture en touchant à côté).
Future<void> gSaved(BuildContext context, String message, {String title = 'C’est fait'}) {
  GSound.play('success');
  GAccess.speak('${I18n.tr(title)}. ${I18n.tr(message)}');
  const st = TextStyle(inherit: false, fontFamily: _jakarta, fontSize: 14, height: 1.45, color: Color(0xFF4A4854), textBaseline: TextBaseline.alphabetic);
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierColor: const Color(0x40111015),
    builder: (ctx) => Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: AlertDialog(
          key: const ValueKey('fenetre-succes'),
          scrollable: true,
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.4, end: 1),
              duration: const Duration(milliseconds: 420),
              curve: Curves.easeOutBack,
              builder: (_, v, child) => Transform.scale(scale: v, child: child),
              child: const CircleAvatar(radius: 30, backgroundColor: Color(0xFFE3F4EC), child: Icon(Icons.check_rounded, size: 34, color: Color(0xFF0F7A52))),
            ),
            const SizedBox(height: 14),
            Text(title, textAlign: TextAlign.center, style: st.copyWith(fontSize: 17, fontWeight: FontWeight.w700, color: const Color(0xFF111015))),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center, style: st),
          ]),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: const Color(0xFF111015), foregroundColor: Colors.white, minimumSize: const Size(160, 48)),
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text('Fermer', style: st.copyWith(fontWeight: FontWeight.w700, color: Colors.white)),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Fenêtre de confirmation à deux boutons ; vrai si l'utilisateur confirme.
Future<bool> gConfirm(BuildContext context, String title, String message, {String yes = 'Continuer', String no = 'Annuler'}) async {
  GAccess.speak('${I18n.tr(title)}. ${I18n.tr(message)}');
  const st = TextStyle(inherit: false, fontFamily: 'PlusJakartaSans', fontSize: 14, height: 1.45, color: Color(0xFF4A4854), textBaseline: TextBaseline.alphabetic);
  final r = await gDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: Text(title, style: st.copyWith(fontSize: 17, fontWeight: FontWeight.w700, color: const Color(0xFF111015))),
      content: Text(message, style: st),
      actions: [
        TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: Text(no, style: st.copyWith(fontWeight: FontWeight.w600))),
        TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: Text(yes, style: st.copyWith(fontWeight: FontWeight.w700, color: const Color(0xFF111015)))),
      ],
    ),
  );
  return r == true;
}

/// Interrupteur animé (cliquable).
class GToggle extends StatefulWidget {
  const GToggle({super.key, required this.on, required this.onColor, required this.offColor, required this.knob, this.knobColor = Colors.white, this.onChanged, this.padX = 0, this.padY = 0});
  final bool on;
  /// Marge de toucher invisible autour de l'interrupteur (zone de 48 dp minimum) : l'interrupteur dessiné ne bouge pas.
  final double padX, padY;
  final Color onColor, offColor, knobColor;
  final double knob;
  final ValueChanged<bool>? onChanged;
  @override
  State<GToggle> createState() => _GToggleState();
}

class _GToggleState extends State<GToggle> {
  late bool on = widget.on;
  @override
  void didUpdateWidget(GToggle old) {
    super.didUpdateWidget(old);
    if (old.on != widget.on) on = widget.on;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
        final bh = c.maxHeight - 2 * widget.padY;
        final pad = (bh - widget.knob) / 2;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            GSound.play('pop');
            setState(() => on = !on);
            widget.onChanged?.call(on);
          },
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: widget.padX, vertical: widget.padY),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              decoration: BoxDecoration(color: on ? widget.onColor : widget.offColor, borderRadius: BorderRadius.circular(bh / 2)),
              child: AnimatedAlign(
                duration: const Duration(milliseconds: 180),
                alignment: on ? Alignment.centerRight : Alignment.centerLeft,
                child: Padding(
                  padding: EdgeInsets.all(pad),
                  child: Container(width: widget.knob, height: widget.knob, decoration: BoxDecoration(color: widget.knobColor, shape: BoxShape.circle)),
                ),
              ),
            ),
          ),
        );
      });
}

/// Champ de saisie posé exactement sur le rectangle de la maquette.
class GField extends StatefulWidget {
  const GField({
    super.key,
    required this.hint,
    required this.size,
    required this.hintColor,
    this.initial = '',
    this.textColor = const Color(0xFF111015),
    this.weight = 400,
    this.padL = 16,
    this.inter = false,
    this.obscure = false,
    this.multiline = false,
    this.onChanged,
    this.onSubmitted,
    this.numeric = false,
    this.maxLength,
    this.padT = 0,
    this.dateMask = false,
    this.autoLocate = false,
  });
  final double padT;
  /// Date « JJ/MM/AAAA » : les barres « / » sont ajoutées automatiquement pendant la frappe.
  final bool dateMask;
  /// Ville détectée automatiquement (position du navigateur, avec autorisation) si le champ est vide ; reste modifiable.
  final bool autoLocate;
  final bool numeric;
  final int? maxLength;
  final ValueChanged<String>? onChanged, onSubmitted;
  final String hint, initial;
  final double size, padL;
  final Color hintColor, textColor;
  final int weight;
  final bool inter, obscure, multiline;
  @override
  State<GField> createState() => _GFieldState();
}

class _GFieldState extends State<GField> {
  late final TextEditingController c = TextEditingController(text: widget.initial);

  /// Champ de mot de passe : masqué par défaut, l'œil de la maquette (à droite) l'affiche ou le masque.
  late bool hide = widget.obscure;
  final FocusNode f = FocusNode();
  @override
  void initState() {
    super.initState();
    if (widget.autoLocate && Backend.ready && widget.initial.trim().isEmpty) {
      geo.detectCity().then((v) {
        if (!mounted || v == null || c.text.trim().isNotEmpty) return;
        c.text = v;
        widget.onChanged?.call(v);
      });
    }
  }

  Future<void> _openCalendar() async {
    if (await pickDateInto(context, c, slash: true)) widget.onChanged?.call(c.text);
  }

  @override
  void dispose() {
    c.dispose();
    f.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final st = TextStyle(
      inherit: false,
      textBaseline: TextBaseline.alphabetic,
      fontFamily: widget.inter ? _inter : _jakarta,
      fontSize: widget.size,
      fontWeight: FontWeight.values[((widget.weight ~/ 100).clamp(1, 9)) - 1],
      color: widget.textColor,
    );
    final field = GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true, // le TextField porte déjà l'action et le libellé : pas de nœud tactile vide en plus
      onTap: f.requestFocus,
      child: Padding(
        padding: EdgeInsets.only(left: widget.padL, right: widget.obscure || (widget.dateMask && Backend.ready) ? 56 : 14, top: widget.multiline ? widget.padT : 0),
        // Le champ occupe toute la hauteur du cadre (≥ 48 dp) : la zone tactile annoncée à TalkBack est celle du cadre entier.
        child: Align(
          alignment: Alignment.center,
          child: TextField(
            controller: c,
            focusNode: f,
            onTap: widget.dateMask && Backend.ready ? _openCalendar : null,
            style: st,
            obscureText: hide,
            keyboardType: widget.numeric || widget.dateMask ? TextInputType.number : null,
            inputFormatters: [
              if (widget.dateMask) const _DateSlashFormatter(),
              if (widget.numeric) FilteringTextInputFormatter.digitsOnly,
              if (widget.maxLength != null) LengthLimitingTextInputFormatter(widget.maxLength),
            ],
            onChanged: widget.onChanged,
            onSubmitted: widget.onSubmitted,
            expands: !widget.obscure,
            minLines: widget.obscure ? 1 : null,
            maxLines: widget.obscure ? 1 : null,
            textAlignVertical: widget.multiline ? TextAlignVertical.top : TextAlignVertical.center,
            cursorColor: const Color(0xFF6A4DFF),
            decoration: InputDecoration(
              isCollapsed: true,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              disabledBorder: InputBorder.none,
              filled: false,
              hintText: widget.hint,
              hintStyle: st.copyWith(color: widget.hintColor),
              // Champ masqué : une seule ligne obligatoire ; le remplissage vertical donne une zone tactile de 48 dp.
              contentPadding: widget.obscure ? const EdgeInsets.symmetric(vertical: 16) : EdgeInsets.zero,
            ),
          ),
        ),
      ),
    );
    if (widget.dateMask && Backend.ready) {
      return Stack(children: [
        Positioned.fill(child: field),
        Positioned(right: 4, top: 0, bottom: 0, width: 48, child: IconButton(tooltip: 'Ouvrir le calendrier', icon: const Icon(Icons.calendar_month_rounded, size: 20, color: Color(0xFF6D4AFF)), onPressed: _openCalendar)),
      ]);
    }
    if (!widget.obscure) return field;
    return Stack(children: [
      Positioned.fill(child: field),
      Positioned(
        right: 0,
        top: 0,
        bottom: 0,
        width: 56,
        child: Semantics(
          button: true,
          label: hide ? 'Afficher le mot de passe' : 'Masquer le mot de passe',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => hide = !hide),
            child: Align(
              alignment: Alignment.centerRight,
              child: Padding(padding: const EdgeInsets.only(right: 14), child: hide ? const SizedBox(width: 26, height: 26) : CustomPaint(size: const Size(26, 26), painter: _EyeSlash())),
            ),
          ),
        ),
      ),
    ]);
  }
}

/// Barre oblique sur l'œil de la maquette : le mot de passe est affiché.
class _EyeSlash extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xFF111015)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(size.width * .18, size.height * .84), Offset(size.width * .82, size.height * .16), p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

/// Une pastille d'un groupe à choix unique.
class GChip {
  const GChip(this.x, this.y, this.w, this.h, this.label, this.size, this.weight);
  final double x, y, w, h, size;
  final String label;
  final int weight;
}

/// Groupe de pastilles / onglets : un seul choix actif à la fois.
class GChoiceGroup extends StatefulWidget {
  const GChoiceGroup({
    super.key,
    required this.chips,
    required this.selected,
    required this.selFill,
    required this.unselFill,
    required this.selText,
    required this.unselText,
    required this.radius,
    this.border,
    this.inter = false,
    this.onChanged,
    this.sticky = false,
  });
  /// Boutons d'action : le toucher n'en change pas l'apparence (pas de sélection).
  final bool sticky;
  final ValueChanged<int>? onChanged;
  final List<GChip> chips;
  final int selected;
  final Color selFill, unselFill, selText, unselText;
  final double radius;
  final Color? border;
  final bool inter;
  @override
  State<GChoiceGroup> createState() => _GChoiceGroupState();
}

class _GChoiceGroupState extends State<GChoiceGroup> {
  late int sel = widget.selected;

  List<Widget> _chips(double dy) => [
        for (var i = 0; i < widget.chips.length; i++)
          Positioned(
            left: widget.chips[i].x - _padX(widget.chips[i]),
            top: widget.chips[i].y - dy - _padY(widget.chips[i]),
            width: widget.chips[i].w + 2 * _padX(widget.chips[i]),
            height: widget.chips[i].h + 2 * _padY(widget.chips[i]),
            child: Semantics(
              button: true,
              selected: i == sel,
              label: widget.chips[i].label,
              excludeSemantics: true,
              onTap: () {
                GSound.play('tick');
                if (!widget.sticky) setState(() => sel = i);
                widget.onChanged?.call(i);
              },
              child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                GSound.play('tick');
                if (!widget.sticky) setState(() => sel = i);
                widget.onChanged?.call(i);
              },
              child: Padding(padding: EdgeInsets.symmetric(vertical: _padY(widget.chips[i]), horizontal: _padX(widget.chips[i])), child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: i == sel ? widget.selFill : widget.unselFill,
                  borderRadius: BorderRadius.circular(widget.radius),
                  border: widget.border == null || i == sel ? null : Border.all(color: widget.border!),
                ),
                child: OverflowBox(
                  maxWidth: double.infinity,
                  child: Text(widget.chips[i].label,
                      softWrap: false,
                      style: _ts(widget.chips[i].size, i == sel ? widget.selText : widget.unselText, widget.chips[i].weight, widget.inter, null, null)),
                ),
              )),
            )),
          ),
      ];

  /// Marge de toucher verticale invisible : la pastille reste dessinée à l'identique, sa zone de toucher fait au moins 48 dp de haut.
  double _padY(GChip c) => GScreen.a11y ? math.max(0.0, (GScreen.minTarget - c.h) / 2) : 0.0;

  /// Marge de toucher horizontale invisible pour les pastilles plus étroites que 48 dp.
  double _padX(GChip c) => GScreen.a11y ? math.max(0.0, (GScreen.minTarget - c.w) / 2) : 0.0;

  /// Les pastilles qui dépassent la largeur de l'écran défilent horizontalement (la dernière est atteignable).
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        if (widget.chips.isEmpty) return const SizedBox.shrink();
        final maxX = widget.chips.map((c) => c.x + c.w + _padX(c)).reduce(math.max);
        if (!box.hasBoundedWidth || maxX <= box.maxWidth + 0.5) return Stack(clipBehavior: Clip.none, children: _chips(0));
        final minY = widget.chips.map((c) => c.y - _padY(c)).reduce(math.min);
        final maxY = widget.chips.map((c) => c.y + c.h + _padY(c)).reduce(math.max);
        return Stack(children: [
          Positioned(
            left: 0,
            right: 0,
            top: minY,
            height: maxY - minY,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(width: maxX + 24, height: maxY - minY, child: Stack(clipBehavior: Clip.none, children: _chips(minY))),
            ),
          ),
        ]);
      });
}

/// Case à cocher.
class GCheck extends StatefulWidget {
  const GCheck({super.key, required this.on, required this.onColor, required this.offColor, required this.radius, this.border, this.padX = 0, this.padY = 0});
  final double padX, padY;
  final bool on;
  final Color onColor, offColor;
  final Color? border;
  final double radius;
  @override
  State<GCheck> createState() => _GCheckState();
}

class _GCheckState extends State<GCheck> {
  late bool on = widget.on;
  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          GSound.play('pop');
          setState(() => on = !on);
        },
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: widget.padX, vertical: widget.padY),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            decoration: BoxDecoration(
              color: on ? widget.onColor : widget.offColor,
              borderRadius: BorderRadius.circular(widget.radius),
              border: widget.border == null || on ? null : Border.all(color: widget.border!, width: 1.5),
            ),
            child: on ? Padding(padding: const EdgeInsets.all(1), child: FittedBox(child: SizedBox(width: 14.667, height: 11.958, child: gImg('assets/figma/v/w_check.svg')))) : null,
          ),
        ),
      );
}


/// Barre de chargement du démarrage : se remplit puis ouvre l'écran suivant (désactivée dans les tests).
class GSplashBar extends StatefulWidget {
  const GSplashBar({super.key, required this.onDone});
  final VoidCallback onDone;

  /// L'application est déjà chargée quand cet écran s'affiche : la barre ne doit pas ajouter d'attente.
  static const duree = Duration(milliseconds: 1600);
  @override
  State<GSplashBar> createState() => _GSplashBarState();
}

class _GSplashBarState extends State<GSplashBar> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: GSplashBar.duree);
  @override
  void initState() {
    super.initState();
    if (GAnim.enabled) {
      c.forward().whenComplete(() {
        if (mounted) widget.onDone();
      });
    }
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: c,
        builder: (_, _) => Align(
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: Curves.easeInOut.transform(c.value),
            child: DecoratedBox(decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(2)), child: const SizedBox.expand()),
          ),
        ),
      );
}


/// Saisie d'une date : n'accepte que des chiffres (8 au plus) et insère les barres « / » après le jour et le mois.
class _DateSlashFormatter extends TextInputFormatter {
  const _DateSlashFormatter();
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final d = newValue.text.replaceAll(RegExp(r'\D'), '');
    final t = d.length > 8 ? d.substring(0, 8) : d;
    final b = StringBuffer();
    for (var i = 0; i < t.length; i++) {
      if (i == 2 || i == 4) b.write('/');
      b.write(t[i]);
    }
    final out = b.toString();
    return TextEditingValue(text: out, selection: TextSelection.collapsed(offset: out.length));
  }
}

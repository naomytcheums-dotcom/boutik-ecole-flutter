import 'dart:async';

import 'package:flutter/material.dart' hide Text;
import '../i18n.dart' show Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/router/paths.dart';

/// Visite guidée interactive (Guide d'utilisation › « Lancer la visite ») : un pointeur (main) indique chaque élément réel de l'accueil et du menu,
/// une fenêtre l'explique, et l'on avance, recule ou quitte. Les éléments sont repérés par des clés ([TourAnchor]) posées sur les vrais widgets ;
/// une étape dont l'élément n'est pas à l'écran (autre profil, autre taille d'écran) est sautée, jamais inventée.

/// Une étape : [ids] sont les repères possibles de l'élément (le premier présent à l'écran est utilisé : version mobile, puis version ordinateur).
class TourStep {
  const TourStep(this.ids, this.title, this.text);
  final List<String> ids;
  final String title, text;
}

const tourSteps = <TourStep>[
  TourStep(['home.search'], 'Rechercher', 'Touchez la barre pour chercher un produit, un service ou un talent. Sur téléphone, l’icône de filtre à droite affine la recherche.'),
  TourStep(['home.categories'], 'Parcourir par catégorie', 'Tous, Produits, Services, Talents, Projets : touchez une catégorie pour ouvrir sa liste.'),
  TourStep(['home.hero'], 'À la une', 'Les mises en avant du moment. Touchez le bouton de la bannière pour l’ouvrir ; elle change toute seule.'),
  TourStep(['nav.discover', 'side.19'], 'Découvrir', 'Le menu du bas ou la barre latérale : explorez les offres et les contenus de la plateforme.'),
  TourStep(['nav.messages', 'side.52'], 'Messages', 'Vos conversations avec les vendeurs, les étudiants et les organisations, y compris celles liées à une commande.'),
  TourStep(['nav.kela', 'side.231'], 'Kéla', 'Votre assistante : posez-lui une question ou demandez de l’aide pour trouver un écran.'),
  TourStep(['nav.profile', 'side.10'], 'Profil et menu', 'Votre profil, vos informations et le menu ⋯ qui donne accès à tous les sous-menus : commandes, aide, sécurité, guide d’utilisation.'),
];

/// Repères des éléments réels : chaque [TourAnchor] porte sa propre clé globale et s'inscrit ici tant qu'il est à l'écran.
class TourRegistry {
  static final Map<String, List<GlobalKey>> _keys = {};

  static void register(String id, GlobalKey key) => (_keys[id] ??= []).add(key);

  static void unregister(String id, GlobalKey key) {
    _keys[id]?.remove(key);
    if (_keys[id]?.isEmpty ?? false) _keys.remove(id);
  }

  /// Clé de l'élément [id] actuellement à l'écran (le dernier monté), ou null.
  static GlobalKey? keyOf(String id) {
    for (final k in (_keys[id] ?? const <GlobalKey>[]).reversed) {
      if (k.currentContext?.findRenderObject() is RenderBox) return k;
    }
    return null;
  }

  /// Rectangle de l'élément à l'écran (dans le repère de la fenêtre), ou null s'il n'est pas affiché.
  static Rect? rectOf(String id) {
    final box = keyOf(id)?.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return null;
    final topLeft = box.localToGlobal(Offset.zero);
    final bottomRight = box.localToGlobal(box.size.bottomRight(Offset.zero));
    return Rect.fromPoints(topLeft, bottomRight);
  }
}

/// Marque un élément réel de l'écran comme repérable par la visite guidée.
class TourAnchor extends StatefulWidget {
  const TourAnchor({super.key, required this.id, required this.child});
  final String id;
  final Widget child;
  @override
  State<TourAnchor> createState() => _TourAnchorState();
}

class _TourAnchorState extends State<TourAnchor> {
  final GlobalKey _key = GlobalKey();

  @override
  void initState() {
    super.initState();
    TourRegistry.register(widget.id, _key);
  }

  @override
  void dispose() {
    TourRegistry.unregister(widget.id, _key);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => KeyedSubtree(key: _key, child: widget.child);
}

/// Étapes à jouer : celles dont l'élément est à l'écran.
List<(TourStep, String)> tourAvailableSteps([List<TourStep> steps = tourSteps]) {
  final out = <(TourStep, String)>[];
  for (final s in steps) {
    final id = s.ids.where((i) => TourRegistry.rectOf(i) != null).firstOrNull;
    if (id != null) out.add((s, id));
  }
  return out;
}

class GuidedTour {
  static const prefsKey = 'tour_seen_v1';
  static OverlayEntry? _entry;

  static bool get active => _entry != null;

  /// La visite a-t-elle déjà été terminée sur cet appareil ?
  static Future<bool> seen() async {
    try {
      return (await SharedPreferences.getInstance()).getBool(prefsKey) ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> setSeen(bool v) async {
    try {
      await (await SharedPreferences.getInstance()).setBool(prefsKey, v);
    } catch (_) {}
  }

  static void close() {
    _entry?.remove();
    _entry = null;
  }

  /// Ouvre l'accueil puis lance la visite sur ses éléments réels. [goHome] faux : la visite démarre sur l'écran courant (tests).
  static Future<void> start(BuildContext context, {bool goHome = true, Duration wait = const Duration(seconds: 3)}) async {
    if (_entry != null) return;
    final overlay = Overlay.of(context, rootOverlay: true);
    if (goHome) GoRouter.of(context).go(screenPath('03'));
    final end = DateTime.now().add(wait);
    while (tourAvailableSteps().isEmpty && DateTime.now().isBefore(end)) {
      await Future<void>.delayed(const Duration(milliseconds: 120));
    }
    if (!overlay.mounted || _entry != null) return;
    final steps = tourAvailableSteps();
    late final OverlayEntry entry;
    entry = OverlayEntry(builder: (_) => TourOverlay(steps: [for (final s in steps) s.$1], onClose: close, onFinished: () => setSeen(true)));
    _entry = entry;
    overlay.insert(entry);
  }
}

/// Lance la visite guidée depuis le guide (mobile ou ordinateur).
Future<void> startGuidedTour(BuildContext context) => GuidedTour.start(context);

final tourSeenProvider = FutureProvider.autoDispose<bool>((ref) => GuidedTour.seen());

class TourOverlay extends StatefulWidget {
  const TourOverlay({super.key, required this.steps, required this.onClose, this.onFinished});
  final List<TourStep> steps;
  final VoidCallback onClose;
  final VoidCallback? onFinished;
  @override
  State<TourOverlay> createState() => _TourOverlayState();
}

class _TourOverlayState extends State<TourOverlay> with SingleTickerProviderStateMixin {
  int _i = 0;
  late final AnimationController _anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat(reverse: true);

  @override
  void initState() {
    super.initState();
    _reveal();
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  TourStep get _step => widget.steps[_i];

  String? get _id => _step.ids.where((i) => TourRegistry.rectOf(i) != null).firstOrNull;

  /// Fait défiler la page pour que l'élément pointé soit entièrement visible.
  void _reveal() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final id = _id;
      final ctx = id == null ? null : TourRegistry.keyOf(id)?.currentContext;
      if (ctx != null && ctx.mounted && Scrollable.maybeOf(ctx) != null) Scrollable.ensureVisible(ctx, duration: const Duration(milliseconds: 250), alignment: 0.35);
    });
  }

  void _go(int to) {
    setState(() => _i = to);
    _reveal();
  }

  void _finish() {
    widget.onFinished?.call();
    widget.onClose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.steps.isEmpty) return _Empty(onClose: widget.onClose);
    final size = MediaQuery.of(context).size;
    return Material(
      type: MaterialType.transparency,
      child: AnimatedBuilder(
        animation: _anim,
        builder: (context, _) {
          final id = _id;
          final target = id == null ? null : TourRegistry.rectOf(id);
          final hole = target?.inflate(6);
          final below = hole == null || hole.bottom < size.height * 0.55;
          final bob = 8 * Curves.easeInOut.transform(_anim.value);
          return Stack(children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {},
                child: CustomPaint(painter: _ScrimPainter(hole, _anim.value)),
              ),
            ),
            if (hole != null)
              Positioned(
                left: (hole.center.dx - 22).clamp(8.0, size.width - 52),
                top: below ? hole.bottom + 2 + bob : null,
                bottom: below ? null : size.height - hole.top + 2 + bob,
                child: IgnorePointer(
                  child: Transform.rotate(
                    angle: below ? 0 : 3.14159265,
                    child: const Icon(Icons.pan_tool_alt_rounded, key: ValueKey('visite-main'), size: 46, color: Colors.white, shadows: [Shadow(color: Color(0xAA000000), blurRadius: 8)]),
                  ),
                ),
              ),
            Positioned(
              left: 16,
              right: 16,
              top: hole == null ? size.height * 0.28 : (below ? hole.bottom + 52 : null),
              bottom: hole == null || below ? null : size.height - hole.top + 52,
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 360), child: _Card(step: _step, index: _i, total: widget.steps.length, onPrev: _i > 0 ? () => _go(_i - 1) : null, onNext: _i < widget.steps.length - 1 ? () => _go(_i + 1) : _finish, onQuit: widget.onClose)),
              ),
            ),
          ]);
        },
      ),
    );
  }
}

class _ScrimPainter extends CustomPainter {
  _ScrimPainter(this.hole, this.t);
  final Rect? hole;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final full = Path()..addRect(Offset.zero & size);
    if (hole == null) {
      canvas.drawPath(full, Paint()..color = const Color(0xB3111015));
      return;
    }
    final r = RRect.fromRectAndRadius(hole!, const Radius.circular(18));
    canvas.drawPath(Path.combine(PathOperation.difference, full, Path()..addRRect(r)), Paint()..color = const Color(0xB3111015));
    canvas.drawRRect(r.inflate(2 + 3 * t), Paint()..style = PaintingStyle.stroke..strokeWidth = 2..color = Colors.white.withValues(alpha: .9 - .4 * t));
  }

  @override
  bool shouldRepaint(_ScrimPainter old) => old.hole != hole || old.t != t;
}

class _Card extends StatelessWidget {
  const _Card({required this.step, required this.index, required this.total, required this.onPrev, required this.onNext, required this.onQuit});
  final TourStep step;
  final int index, total;
  final VoidCallback? onPrev;
  final VoidCallback onNext;
  final VoidCallback onQuit;

  static const ink = Color(0xFF111015);

  @override
  Widget build(BuildContext context) {
    TextStyle st(double s, FontWeight w, Color c) => TextStyle(inherit: false, fontFamily: 'PlusJakartaSans', fontSize: s, fontWeight: w, color: c, height: 1.4, textBaseline: TextBaseline.alphabetic);
    final last = index == total - 1;
    return Container(
      key: const ValueKey('visite-fenetre'),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 24, offset: Offset(0, 8))]),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Étape ${index + 1} sur $total', style: st(11.5, FontWeight.w600, const Color(0xFF5A3FE0))),
        const SizedBox(height: 4),
        Text(step.title, style: st(17, FontWeight.w800, ink)),
        const SizedBox(height: 6),
        Text(step.text, style: st(13, FontWeight.w500, const Color(0xFF57545F))),
        const SizedBox(height: 12),
        Row(children: [
          TextButton(key: const ValueKey('visite-quitter'), onPressed: onQuit, child: Text('Quitter', style: st(13, FontWeight.w600, const Color(0xFF57545F)))),
          const Spacer(),
          if (onPrev != null) TextButton(key: const ValueKey('visite-precedent'), onPressed: onPrev, child: Text('Précédent', style: st(13, FontWeight.w700, ink))),
          const SizedBox(width: 6),
          FilledButton(key: const ValueKey('visite-suivant'), style: FilledButton.styleFrom(backgroundColor: ink, shape: const StadiumBorder()), onPressed: onNext, child: Text(last ? 'Terminer' : 'Suivant', style: st(13, FontWeight.w700, Colors.white))),
        ]),
      ]),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.onClose});
  final VoidCallback onClose;
  @override
  Widget build(BuildContext context) => Material(
        color: const Color(0xB3111015),
        child: Center(
          child: Container(
            key: const ValueKey('visite-fenetre'),
            margin: const EdgeInsets.all(24),
            padding: const EdgeInsets.all(20),
            constraints: const BoxConstraints(maxWidth: 360),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22)),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text('La visite pointe les éléments de l’accueil, qui ne sont pas affichés pour le moment. Ouvrez l’accueil puis relancez la visite depuis le Guide d’utilisation.', style: const TextStyle(inherit: false, fontFamily: 'PlusJakartaSans', fontSize: 13.5, height: 1.45, color: Color(0xFF111015))),
              const SizedBox(height: 12),
              FilledButton(key: const ValueKey('visite-quitter'), style: FilledButton.styleFrom(backgroundColor: const Color(0xFF111015), shape: const StadiumBorder()), onPressed: onClose, child: Text('Fermer')),
            ]),
          ),
        ),
      );
}

import 'backend.dart' show Backend;
import 'package:flutter/material.dart' hide Text;

import '../i18n.dart' show Text;
import '../nav.dart';

/// Écran 02 en mode réel : trois colonnes de portraits en capsules, pastilles, étincelles, titre centré et bouton « Commencer ».
/// Le texte est celui de l'écran précédent ; la mise en page s'adapte à la hauteur et à la largeur disponibles.
class WelcomeCapsules extends StatelessWidget {
  const WelcomeCapsules({super.key});

  static const _ink = Color(0xFF281203);
  static const _bg = Color(0xFFF6F5F7);

  static TextStyle _st(double size, {FontWeight w = FontWeight.w500, Color c = _ink, double? h, double? ls}) =>
      TextStyle(inherit: false, fontFamily: 'PlusJakartaSans', fontSize: size, fontWeight: w, color: c, height: h, letterSpacing: ls, textBaseline: TextBaseline.alphabetic);

  static String _img(String id) => 'assets/figma/img/$id';

  Widget _capsule(double x, double y, double w, double h, String id, {Alignment align = Alignment.topCenter}) => Positioned(
        left: x,
        top: y,
        width: w,
        height: h,
        child: ClipRRect(borderRadius: BorderRadius.circular(w / 2), child: Image.asset(_img(id), fit: BoxFit.cover, alignment: align, excludeFromSemantics: true)),
      );

  Widget _badge(double cx, double cy, IconData icon, [String? label]) => Positioned(
        left: cx - 52,
        top: cy - 21,
        width: 104,
        height: 42,
        // pastille de l'illustration (dessin à taille fixe, mis à l'échelle en bloc) : la taille de texte du système n'y est pas ajoutée
        child: MediaQuery.withNoTextScaling(
          child: Center(
            child: Container(
              height: 40,
              padding: EdgeInsets.symmetric(horizontal: label == null ? 22 : 12),
              decoration: BoxDecoration(color: _ink, borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFFFFC9A0), width: 1.2), boxShadow: const [BoxShadow(color: Color(0x66FF9D57), blurRadius: 18)]),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(icon, size: 17, color: Colors.white),
                if (label != null) ...[const SizedBox(width: 6), Text(label, style: _st(11.5, w: FontWeight.w700, c: Colors.white))],
              ]),
            ),
          ),
        ),
      );

  Widget _spark(double x, double y, double size, Color color) => Positioned(left: x, top: y, width: size * .8, height: size, child: CustomPaint(painter: _Spark(color)));

  /// Composition des portraits, dessinée sur 350 × 380 puis mise à l'échelle.
  Widget _portraits() => FittedBox(
        child: SizedBox(
          width: 350,
          height: 410,
          child: ShaderMask(
            // les colonnes se fondent dans le fond en bas, comme sur le modèle
            shaderCallback: (r) => const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.white, Colors.white, Color(0x00FFFFFF)], stops: [0, .86, 1]).createShader(r),
            blendMode: BlendMode.dstIn,
            child: Stack(clipBehavior: Clip.none, children: [
              _capsule(34, 14, 86, 196, '46d80b349804afa588f99bc3738b28175881dec1.png'),
              _capsule(34, 226, 86, 168, 'd902a4aabb7fd7d1d301a3bebd0f8ff54ecefb47.png', align: Alignment.topCenter),
              _capsule(132, -8, 86, 148, '8d2db59994dcfe0c5b9851845e0b9f6aec49d36d.png'),
              _capsule(132, 158, 86, 204, 'c15478a4e0a5cc1be462d8179ed1a24390853242.png'),
              _capsule(230, 34, 86, 196, '2bbb6fbaae9e6d864765beabd4e677ca34d5a95e.png'),
              _capsule(230, 246, 86, 160, 'ebf23a969ca7b1083d1dcab994c4899c0b4db38b.png'),
              _badge(77, 218, Icons.storefront_rounded, 'Talents'),
              _badge(175, 149, Icons.design_services_rounded, 'Services'),
              _badge(273, 238, Icons.lightbulb_rounded),
              _spark(2, 96, 24, const Color(0xFFFFBF91)),
              _spark(222, 4, 16, const Color(0xFFC9C7CE)),
              _spark(318, 268, 28, const Color(0xFF9DBDB6)),
              _spark(122, 358, 15, const Color(0xFFFFBF91)),
            ]),
          ),
        ),
      );

  /// Retour seul : premier écran de présentation, aucune barre de progression.
  Widget _back(BuildContext context) => Align(
        alignment: Alignment.centerLeft,
        child: Semantics(
          button: true,
          label: 'Retour',
          child: GestureDetector(
            onTap: () => gBack(context),
            child: Container(width: 44, height: 44, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle), child: const Icon(Icons.chevron_left_rounded, color: _ink)),
          ),
        ),
      );

  Widget _texts() => Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Column(children: [
          Text('BIENVENUE SUR', textAlign: TextAlign.center, style: _st(11, c: const Color(0xFF6B5E55), ls: 2.2)),
          const SizedBox(height: 4),
          Image.asset(_img('2e8548b8fa2eb7935169a49b6595e1aa760c7c62.png'), width: 44, height: 36, fit: BoxFit.contain, semanticLabel: 'Boutik-École'),
          const SizedBox(height: 10),
          Text('Des talents étudiants,\ndes créations uniques,\nun même espace.', textAlign: TextAlign.center, style: _st(25, w: FontWeight.w800, c: Colors.black, h: 1.2)),
          const SizedBox(height: 12),
          Text('Découvrez, achetez et soutenez les produits,\nservices, compétences, projets et innovations\ndes étudiants de l’IUT de Douala.', textAlign: TextAlign.center, style: _st(13.5, c: const Color(0xFF2E2B31), h: 1.5)),
        ]),
      );

  /// Textes agrandis sur grand écran, en plus du réglage de taille de la personne.
  Widget _agrandir(BuildContext context, double facteur, Widget enfant) =>
      MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(MediaQuery.textScalerOf(context).scale(1) * facteur)), child: enfant);

  Widget _start(BuildContext context) => Semantics(
        button: true,
        label: 'Commencer',
        child: GestureDetector(
          onTap: () => Backend.ready && Backend.currentUserId != null ? gTab(context, '03') : gVisiteStart(context),
          child: Container(
            constraints: const BoxConstraints(minWidth: 240, minHeight: 56),
            padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 14),
            decoration: BoxDecoration(color: _ink, borderRadius: BorderRadius.circular(28), border: Border.all(color: const Color(0xFFFFC9A0)), boxShadow: const [BoxShadow(color: Color(0x4DFF9D57), blurRadius: 16, offset: Offset(0, 4))]),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text('Commencer', style: _st(15, w: FontWeight.w700, c: Colors.white)),
              const SizedBox(width: 8),
              const Icon(Icons.arrow_forward_rounded, size: 18, color: Colors.white),
            ]),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: _bg,
        body: SafeArea(
          child: LayoutBuilder(builder: (context, c) {
            // ordinateur : portraits à gauche, texte et bouton à droite
            // tablette couchée et ordinateur : portraits à gauche sur toute la hauteur, texte et bouton à droite, à la taille de l'écran
            if (c.maxWidth >= 900 || (c.maxWidth >= 700 && c.maxWidth > c.maxHeight)) {
              final height = (c.maxHeight - 48).clamp(360.0, 860.0);
              final agrandi = (c.maxWidth / 1000).clamp(1.0, 1.35);
              return Stack(children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1360),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                      child: Row(children: [
                        Expanded(child: SizedBox(height: height, child: _portraits())),
                        const SizedBox(width: 32),
                        Expanded(
                          child: SingleChildScrollView(
                            child: _agrandir(context, agrandi, Column(mainAxisSize: MainAxisSize.min, children: [_texts(), SizedBox(height: 16 * agrandi), _start(context)])),
                          ),
                        ),
                      ]),
                    ),
                  ),
                ),
                Positioned(left: 20, top: 16, child: _back(context)),
              ]);
            }
            // tablette debout : même composition que sur téléphone, plus large et aux textes plus grands
            final tablette = c.maxWidth >= 700;
            return Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: tablette ? 660 : 480),
                child: LayoutBuilder(
                  builder: (context, c) => SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: c.maxHeight),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
                        child: Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                          Column(children: [
                            _back(context),
                            const SizedBox(height: 18),
                            SizedBox(height: (c.maxHeight * (tablette ? .54 : .47)).clamp(230.0, tablette ? 640.0 : 430.0), width: double.infinity, child: _portraits()),
                          ]),
                          tablette ? _agrandir(context, 1.25, _texts()) : _texts(),
                          _start(context),
                        ]),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      );
}

/// Étincelle à quatre branches.
class _Spark extends CustomPainter {
  const _Spark(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    canvas.drawPath(
      Path()
        ..moveTo(w / 2, 0)
        ..quadraticBezierTo(w * .6, h * .4, w, h / 2)
        ..quadraticBezierTo(w * .6, h * .6, w / 2, h)
        ..quadraticBezierTo(w * .4, h * .6, 0, h / 2)
        ..quadraticBezierTo(w * .4, h * .4, w / 2, 0),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_Spark old) => old.color != color;
}

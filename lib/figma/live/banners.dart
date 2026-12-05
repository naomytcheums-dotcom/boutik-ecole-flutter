import 'package:flutter/material.dart';

import 'responsive.dart' show desktopFrom, largeFrom, tabletFrom;

/// Hauteur commune des bannières (couvertures, grande bannière de l'accueil) sur tablette et ordinateur : la même sur toutes les
/// pages. Sur téléphone, chaque bannière garde sa hauteur d'origine ([mobile]).
double bannerHeight(BuildContext context, {required double mobile}) {
  final width = MediaQuery.of(context).size.width;
  if (width >= largeFrom) return 280;
  if (width >= desktopFrom) return 250;
  if (width >= tabletFrom) return 220;
  return mobile;
}

import 'package:boutik_ecole/core/router/app_router.dart';
import 'package:boutik_ecole/figma/gen.dart' show GSplashBar;
import 'package:flutter_test/flutter_test.dart';

/// Retour R27 : une fois l'application chargée, les écrans d'ouverture ne retiennent pas le visiteur.
void main() {
  test('les deux écrans d’ouverture durent au plus deux secondes à eux deux', () {
    expect(SplashAdvance.delay + GSplashBar.duree, lessThanOrEqualTo(const Duration(seconds: 2)));
  });
}

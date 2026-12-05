import '../gen.dart' show gSelfAvatarUrl;
import 'auth.dart' show gSelfInstitution;
import 'backend.dart';
import 'hackathons.dart' show contestTeamsReadable;
import 'media_access.dart' show MediaAccess;
import 'seller.dart' show Listing;
import 'store.dart' as store;
import 'test_accounts.dart' show clearAdminReturnToken;

/// Remet à zéro les états qui vivent HORS de l'arbre de providers (statiques et globaux) et qui, sans cela, survivraient à la déconnexion :
/// code promo et packs du panier du compte précédent, annonces vendeur en mémoire, seuil de stock du vendeur précédent, état du profil.
/// Les providers eux-mêmes sont jetés avec le `ProviderScope` (AppRoot.appReset) ; les brouillons et la session sont effacés par `AuthNotifier.logout`.
void resetAccountScopedState({bool keepAdminReturn = false}) {
  Backend.promoCode = '';
  Backend.packLines.clear();
  Backend.profileMissing = false;
  store.extraProducts = const [];
  store.platformProducts = store.liveCatalog;
  Listing.lowStock = 30;
  MediaAccess.reset();
  contestTeamsReadable = true;
  gSelfAvatarUrl = '';
  gSelfInstitution = '';
  if (!keepAdminReturn) clearAdminReturnToken();
}

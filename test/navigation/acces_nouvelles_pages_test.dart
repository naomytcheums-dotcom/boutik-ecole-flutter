import 'package:boutik_ecole/app.dart';
import 'package:boutik_ecole/core/router/paths.dart' show screenPath;
import 'package:boutik_ecole/figma/gen.dart';
import 'package:boutik_ecole/figma/live/access.dart';
import 'package:boutik_ecole/figma/live/account_menu.dart';
import 'package:boutik_ecole/figma/live/auth.dart';
import 'package:boutik_ecole/figma/live/concours_screens.dart';
import 'package:boutik_ecole/figma/live/diplomes.dart';
import 'package:boutik_ecole/figma/live/diplomes_admin.dart';
import 'package:boutik_ecole/figma/live/etablissements.dart';
import 'package:boutik_ecole/figma/live/coorganisation.dart';
import 'package:boutik_ecole/figma/live/interests.dart';
import 'package:boutik_ecole/figma/live/investors.dart';
import 'package:boutik_ecole/figma/live/org_contests.dart';
import 'package:boutik_ecole/figma/live/paiement_messagerie.dart';
import 'package:boutik_ecole/figma/live/teachers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/render.dart';

/// Les pages récentes s'ouvrent réellement depuis le menu de chaque acteur : on ouvre le menu, on touche la ligne,
/// et la page attendue s'affiche (pas seulement une route déclarée).
void main() {
  setUpAll(loadAppFonts);
  final comptes = <String, Account>{
    for (final a in seedAccounts)
      if (!a.suspended) roleKey(a): a,
    'client': const Account(name: 'Client Essai', phone: '677000099', email: 'client@example.test', password: 'Boutik2026', role: 0),
  };
  // comme un vrai compte connecté, chaque compte d'essai a un identifiant (le passeport d'activité s'ouvre dessus)
  Account identifie(Account a) => Account(name: a.name, phone: a.phone, email: a.email, password: a.password, role: a.role, staff: a.staff, serverId: 'essai-${a.role}');

  const pages = <(String, List<String>, Type)>[
    ('Suggestions pour moi', ['client', 'student', 'company'], SuggestionsScreen),
    ('Établissements', ['client', 'student', 'company', 'dept', 'admin'], InstitutionsScreen),
    ('Mon passeport d’activité', ['client', 'company', 'dept', 'direction'], ActorRecordScreen),
    ('Mes paiements (historique)', ['client', 'student', 'company'], MyPaymentsScreen),
    ('Mes diplômes', ['client', 'student'], DiplomasPage),
    ('Contrôle des diplômes', ['admin'], AdminDiplomasPage),
    ('Espace enseignant', ['client', 'dept'], TeacherSpaceScreen),
    ('Valider les enseignants', ['dept', 'direction', 'admin'], TeacherReviewScreen),
    ('Concours, bourses et hackathons', ['client', 'student', 'company'], ContestAnnouncementsScreen),
    ('Mes concours', ['company', 'admin'], MyAnnouncementsScreen),
    ('Enseignants', ['student', 'client'], TeacherDirectoryScreen),
    ('Mes encadrements', ['student'], SupervisionsScreen),
    ('Espace investisseur', ['client', 'company'], InvestorSpaceScreen),
    ('Suivis de projets (intérêts et soutiens)', ['client', 'student', 'company'], DealsScreen),
    ('Valider les investisseurs', ['admin'], InvestorReviewScreen),
    ('Co-organisations (invitations)', ['company'], CoorgListScreen),
    ('Concours notés (équipes et jury)', ['company'], OrgContestsScreen),
    ('Valider les concours d’entreprise', ['admin'], ContestReviewScreen),
    ('Mes centres d’intérêt', ['client', 'student', 'company', 'dept'], InterestsScreen),
  ];

  for (final (libelle, roles, page) in pages) {
    for (final role in roles) {
      testWidgets('$role : « $libelle » s’ouvre depuis le menu', (t) async {
        expect(comptes[role], isNotNull, reason: 'compte d’essai manquant : $role');
        expect(roleKey(comptes[role]), role, reason: 'le compte d’essai doit avoir le rôle annoncé');
        expect(accountMenuLabels(role), contains(libelle));
        GAnim.enabled = false;
        t.view.physicalSize = const Size(420, 900);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        await t.pumpWidget(ProviderScope(
          overrides: [initialAccountProvider.overrideWithValue(identifie(comptes[role]!))],
          child: BoutikEcoleApp(initialLocation: screenPath('49')),
        ));
        await t.pump(const Duration(seconds: 1));
        // un élément « consommateur » de la page ouverte sert à la fois de contexte et de référence, comme le bouton réel
        final etat = t.stateList(find.byWidgetPredicate((w) => w is ConsumerStatefulWidget)).whereType<ConsumerState>().lastWhere((s) => Navigator.maybeOf(s.context) != null);
        accountMenu(etat.context, etat.ref);
        await t.pumpAndSettle(const Duration(milliseconds: 200));
        final ligne = find.widgetWithText(ListTile, libelle);
        await t.scrollUntilVisible(ligne, 220, scrollable: find.descendant(of: find.byType(BottomSheet), matching: find.byType(Scrollable)).first);
        await t.ensureVisible(ligne);
        await t.pumpAndSettle(const Duration(milliseconds: 200));
        await t.tap(ligne);
        for (var i = 0; i < 6; i++) {
          await t.pump(const Duration(milliseconds: 400));
        }
        expect(find.byType(page), findsOneWidget);
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
        await t.pump(const Duration(seconds: 30));
      });
    }
  }
}

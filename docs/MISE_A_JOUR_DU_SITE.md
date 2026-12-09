# Mettre à jour le site existant (à faire seulement avec votre accord explicite)

Aucun nouveau projet, site ou serveur : même base Supabase, même site `boutik-ecole.vercel.app`.
**Exécutée le 09/12/2026 avec l'accord du propriétaire** : sauvegarde (hors dépôt, `%USERPROFILE%outik_backupsvant_maj_20261209`),
13 migrations, fonctions `pay` (v25) et `tara-webhook` (v10), puis site. Voir le compte rendu de fin de session.

## Avant
1. Faire une sauvegarde de la base (et conserver la sauvegarde existante).
2. Choisir un moment calme : les étapes 1 et 2 se font à la suite, car deux règles nouvelles (image obligatoire d'une
   annonce et d'un besoin) refuseraient les envois de l'ancienne application.

## Étape 1 : la base, dans cet ordre
Chaque fichier de `supabase/migrations/` une seule fois, dans l'ordre des noms ; arrêter au premier message d'erreur.

1. `20261208010000_besoin_suppression.sql`
2. `20261208020000_photos_a_cote_des_noms.sql`
3. `20261208030000_annonce_media_obligatoire.sql`
4. `20261209000000_correctif_annonce_departement.sql` (correctif de sécurité : peut être appliqué seul, avant tout le reste)
5. `20261209010000_lot2_interets_diffusion.sql`
6. `20261209020000_lot3_enseignants.sql`
7. `20261209030000_lot4_investisseurs.sql`
8. `20261209040000_lot5_coorganisation.sql`
9. `20261209050000_lot6_assistance_badges.sql`
10. `20261209060000_lot5_concours_entreprise.sql`
11. `20261209070000_annonces_types_corrections.sql`
12. `20261209080000_etablissements_passeport_suggestions.sql`
13. `20261209090000_besoin_media_obligatoire.sql`

Les fichiers `20261207…` sont déjà appliqués : ne pas les rejouer.

## Étape 2 : le site
1. `flutter build web --release --pwa-strategy=none`
2. Dans `build/web` : `npx vercel link --yes --project boutik-ecole`, supprimer `.env.local` et `.gitignore` créés par
   le lien, `npx vercel deploy --prod --yes`.
3. Comparer le SHA-256 de `main.dart.js` local et servi.

Deux fonctions serveur (Edge Functions) ont été modifiées et sont à redéployer après les migrations : `pay` et `tara-webhook`
(`supabase functions deploy pay --no-verify-jwt` ; `supabase functions deploy tara-webhook --no-verify-jwt` : les deux sont déployées sans
vérification JWT en production, ce réglage doit être conservé).

## Étape 3 : essais sur le vrai service, avec vos comptes
Dans l'ordre : visiteur (boutique, établissements) ; organisation (publier un besoin avec image, une annonce) ;
administration (valider, demander des corrections) ; étudiant (candidature, assistance avec pièce jointe) ;
enseignant et investisseur (demande, validation, encadrement, suivi) ; téléphone, tablette, ordinateur.

## Revenir en arrière
- Site : « Promote » le déploiement précédent dans Vercel (ou `npx vercel rollback`).
- Base : les ajouts sont additifs ; les deux règles « image obligatoire » se retirent avec la ligne « Retour arrière »
  écrite en tête de leur fichier. L'ancienne application continue de fonctionner une fois ces deux règles retirées.

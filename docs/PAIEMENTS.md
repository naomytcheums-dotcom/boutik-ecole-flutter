# Paiements : ce qui fonctionne et ce qui attend un réglage (08/12/2026)

Aucun paiement réel n'a été effectué. Les fonctions serveur ont été exécutées telles quelles, avec un prestataire **simulé**
(26 tests : `supabase/functions/_contract/contract.test.mjs`).

## Les parcours

| Parcours | Sert à | Confirmation | État |
|---|---|---|---|
| Paiement à la livraison | commandes de la boutique | à la remise | Fonctionne sans prestataire |
| Paiement déclaré puis vérifié par l'administration | paiements avec référence et fil de discussion | un administrateur confirme ou refuse | Fonctionne sans prestataire |
| Notch Pay (`pay`, `notchpay-webhook`) | commandes de la boutique | relecture chez Notch Pay : statut, montant, devise, référence | **Réglage externe** : à essayer en réel ; la signature du webhook était refusée au dernier essai connu (30/10, voir WEBHOOK_NOTCHPAY.md). Sans webhook, le suivi par `pay` confirme avec les mêmes contrôles. |
| Tara Money (`tara-pay`, `tara-webhook`) | forfait d'organisation, récompense de concours, événement payant | rappel Tara avec secret, montant vérifié | **Réglage externe** : trois secrets présents au dernier relevé, jamais validé en réel ; Tara ne documente pas de signature. |
| MTN MoMo, envoi (`momo`, `momo-callback`) | virements par la finance | relecture chez MTN | **Indisponible** tant qu'il n'y a ni contrat marchand ni clés (et SMS pour vérifier les numéros) |
| Orange Money, envoi automatique | — | — | **Indisponible** : contrat marchand Orange nécessaire |

## Ce que les tests prouvent

- **Lancement** : rien n'est marqué payé ; le montant vient de la base ; un second appui ne débite pas deux fois.
- **Refus ou panne du prestataire** : message clair, transaction en échec ou commande non payée, nouvel essai possible.
- **Confirmation** : seulement avec signature ou secret valide, montant suffisant, et une seule fois (rejeu sans effet).
- **Écart de montant** : jamais confirmé ; la personne est invitée à ne pas payer deux fois.
- **Commande annulée puis payée** : non confirmée, l'administration est prévenue pour rembourser.

## Ce qui reste à faire par le ou la propriétaire (hors code)

1. Un paiement d'essai (mode test) avec Notch Pay ; vérifier le Hash Key du webhook.
2. Un paiement d'essai Tara ; confirmer l'adresse de l'API et le format du rappel.
3. MTN / Orange : contrats marchands, seulement si les virements automatiques sont voulus.

Les corrections de `pay` (prestataire injoignable) et `tara-webhook` (message d'échec en double) ne prennent effet
qu'après redéploiement de ces deux fonctions.

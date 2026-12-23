# WO-06 — Livraison du modèle d’échéances PME

## Contrat livré

Le modèle `businesses/{businessId}/payables` et `receivables` est distinct des factures personnelles `users/{uid}/invoices`. Une échéance persiste le nom copié du fournisseur/client, une référence facultative, le montant initial XOF, le solde ouvert, une date d’échéance facultative et les dates de création/modification. Le statut ouvert/réglé est dérivé du solde. Les paiements partiels sont persistés dans la sous-collection `settlements`; ils sont ajoutés de façon immuable et mettent à jour le solde dans une transaction. La création et le règlement sont idempotents avec une clé fournie.

L’API ajoute la création, la liste avec tranches d’échéance, la lecture du document avec ses règlements et l’ajout d’un règlement. Les membres actifs peuvent lire. Owner, admin et manager ont `obligations:manage` pour créer et régler; les membres autorisés uniquement à écrire au journal ne peuvent pas modifier les obligations. Les règles Firestore gardent toutes les écritures côté serveur.

## Décision comptable à garder ouverte

Le journal PME existant accepte uniquement les mouvements de caisse `income`, `expense` et `transfer`. Il ne définit pas les comptes de contrepartie ou le lien d’un règlement à une dette/créance. Le modèle ne génère donc aucune écriture de journal; le choix du traitement comptable reste requis avant rapprochement ou mise en production.

Hypothèses explicites : XOF uniquement, montants en entiers sûrs, date au format civil `YYYY-MM-DD`, tiers stocké comme nom copié sans référentiel partagé, aucune taxe, remise, frais, devise étrangère ou correction rétroactive. Le montant initial et l’historique des règlements n’ont pas de route de modification/suppression.

## Vérifications réalisées

- `node --test backend/src/domain/businessAging.test.cjs backend/src/services/business-obligations.service.test.cjs` : 5 tests passés.
- `node --check` sur le service, le contrôleur, les routes et le test de règles : passé.
- `git diff --check` : passé.
- Le test des règles Firestore avec émulateur n’a pas été exécuté; dépendances et émulateur absents dans ce worktree.

## Limites

La liste charge toutes les échéances des deux collections concernées en mémoire. Une pagination sera nécessaire si les volumes réels l’exigent. Les règlements restent sans lien comptable jusqu’à validation du référent comptable.

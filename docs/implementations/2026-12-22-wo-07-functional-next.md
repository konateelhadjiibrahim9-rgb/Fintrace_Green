# WO-07 — Suivi fonctionnel

## Livraison

Ajout de `GET /api/businesses/:businessId/cashflow-comparison` avec les paramètres `kind`, `currentPeriod` et `previousPeriod`. Le service lit les caisses et l’ensemble des écritures `journalEntries` de l’entreprise, reconstruit la base d’ouverture au lendemain de la création de la dernière caisse, puis réutilise le calcul déterministe du prototype. Il renvoie les deux rapports, leurs écarts et l’indicateur de couverture. Les périodes incomplètes ne renvoient pas de totaux comparatifs.

L’accès passe par l’authentification déjà appliquée aux routes entreprises et par l’autorisation de lecture entreprise dans le service. Les requêtes de période invalides sont rejetées. Une caisse sans date de création ou une écriture sans date empêche de fournir un rapport trompeur.

## Vérifications

Les 8 tests Node du prototype et de la comparaison, ainsi que les 2 tests directs Node du service WO-07 ont réussi. Les 6 tests Node du modèle WO-06 ont réussi. Les contrôles `node --check` ont réussi sur les sources modifiées et `git diff --check` a réussi dans les deux worktrees.

Le test Jest du service de journal, y compris le nouveau test d’intégration au service, n’a pas pu démarrer parce que `jest` n’est pas installé dans `backend/node_modules` (`jest` non reconnu). Le test direct de l’adaptateur Firestore et le test HTTP de la route restent à exécuter dans un environnement doté des dépendances.

## Suite

Raccorder le client Flutter à la route et valider la volumétrie du chargement complet du journal sur une base de test. Le résultat comptable, le bilan actif/passif, les clôtures et les conventions réglementaires restent hors périmètre jusqu’à validation des sources persistantes et des décisions métier.

# WO-28 — Rapport de proposition de couverture CI

## Base et périmètre

Analyse documentaire et statique réalisée depuis `origin/main` au SHA `1e272a90113b7c525a30049520380d55fd48b6d5`. Aucun workflow ni code applicatif n’a été modifié.

## Gaps relevés

Le workflow Flutter PR (`.github/workflows/flutter.yml`) ne couvre pas l’admin-panel ni les tests backend. Le workflow principal (`ci_cd.yml`) analyse et teste Flutter, puis construit l’APK debug, sans build admin ni tests backend. `admin-panel/package.json` n’a pas de script `test`, bien qu’un build Vite existe. Le backend possède Jest et `@firebase/rules-unit-testing`, et le workflow de staging manuel exécute le test backend dans Docker.

Le workflow staging utilise des secrets d’un environnement protégé sur un dispatch depuis `main`. Il ne doit pas être réutilisé tel quel en contexte PR. Les tests de règles ne sont à proposer en PR qu’après vérification de leur configuration et de leur usage exclusif des Firebase Emulators.

## Proposition

Ajouter aux contrôles PR un build admin `npm ci` puis `npm run build`, et les tests backend `npm ci` puis `npm test -- --runInBand --coverage=false`. Étudier séparément une exécution des tests Firestore/Auth/Storage Rules avec émulateurs et données synthétiques. N’exposer aucun secret aux jobs PR. Garder l’E2E staging dans son workflow manuel protégé.

## Critères

Les jobs admin et backend doivent publier des statuts distincts sur les PR vers `main`. Le build admin et les tests backend doivent bloquer en cas d’échec. Toute suite de règles incluse doit prouver qu’elle vise uniquement les émulateurs. Les limites de couverture et suites non exécutées doivent être annoncées clairement.

## Limites et décisions

L’admin ne contient pas de script de test unitaire. La proposition ne crée pas de tests d’interface. La couverture exacte des règles Firestore/Auth/Storage, leurs fixtures, leur commande et leur statut bloquant restent à décider après audit des tests existants. Aucun test n’a été exécuté pour ce cadrage.

## Vérifications effectuées

- Lecture de `ci_cd.yml`, `flutter.yml` et `staging-e2e.yml`.
- Lecture des scripts admin/backend dans leurs `package.json` et de `firebase.json`.
- Vérification de la base et du statut Git du worktree.

# WO-28 — Rapport d’implémentation de couverture CI

## Base et périmètre

Travail réalisé sur `codex/wo-28-ci-admin-backend-coverage`, depuis `main` au SHA `1e272a90113b7c525a30049520380d55fd48b6d5`. Aucun code applicatif n’a été modifié. Le commit local est `7f4d113`; il n’a pas été poussé.

## Gaps relevés

Le workflow Flutter PR (`.github/workflows/flutter.yml`) ne couvre pas l’admin-panel ni les tests backend. Le workflow principal (`ci_cd.yml`) analyse et teste Flutter, puis construit l’APK debug, sans build admin ni tests backend. `admin-panel/package.json` n’a pas de script `test`, bien qu’un build Vite existe. Le backend possède Jest et `@firebase/rules-unit-testing`, et le workflow de staging manuel exécute le test backend dans Docker.

Le workflow staging utilise des secrets d’un environnement protégé sur un dispatch depuis `main`. Il ne doit pas être réutilisé tel quel en contexte PR. Les tests de règles ne sont à proposer en PR qu’après vérification de leur configuration et de leur usage exclusif des Firebase Emulators.

## Implémentation

Le workflow Flutter PR contient maintenant un job build admin (`npm ci --no-audit --no-fund`, `npm run build`) et un job backend (`npm ci --no-audit --no-fund`, `npm test -- --runInBand --coverage=false --forceExit`). Aucun secret n’est injecté. L’E2E staging reste séparé et inchangé.

## Critères

Les jobs admin et backend doivent publier des statuts distincts sur les PR vers `main`. Le build admin et les tests backend doivent bloquer en cas d’échec. Toute suite de règles incluse doit prouver qu’elle vise uniquement les émulateurs. Les limites de couverture et suites non exécutées doivent être annoncées clairement.

## Limites et décisions

L’admin ne contient pas de script de test unitaire. La proposition ne crée pas de tests d’interface. La couverture exacte des règles Firestore/Auth/Storage, leurs fixtures, leur commande et leur statut bloquant restent à décider après audit des tests existants. Aucun test n’a été exécuté pour ce cadrage.

## Vérifications effectuées

- Lecture de `ci_cd.yml`, `flutter.yml` et `staging-e2e.yml`.
- Lecture des scripts admin/backend dans leurs `package.json` et de `firebase.json`.
- Vérification de la base, du statut Git et de `git diff --check`.
- Build admin `npm run build` : passé.
- Backend Jest : 35 suites passées, 3 ignorées; 171 tests passés, 39 ignorés.
- Les trois suites entièrement ignorées sont `tests/business-firestore-rules.test.js` (garde `FIRESTORE_EMULATOR_HOST`), `tests/firestore-rules-lock.test.js` (groupes Emulator; un test de contrat source reste actif) et `tests/storage-rules.test.js` (garde `FIREBASE_STORAGE_EMULATOR_HOST`). Le décompte Jest global est 39 tests ignorés; sa ventilation exacte par fichier n’a pas été établie ici.
- `tests/firestore-rules.test.js` contient en plus un test d’intégration manuel explicitement ignoré dont la consigne peut écrire dans le projet Firebase configuré; le développeur WO-28 recommande de l’exclure d’un job CI par défaut, même si un job Emulator est ajouté.
- Le workflow emploie `--forceExit`: les assertions échouées restent en échec, mais Jest peut terminer malgré un handle ouvert. À surveiller comme dette de fermeture de ressources.
- Le job dédié Emulator est une proposition uniquement : runner sans secrets Firebase, CLI Firebase épinglée, projet `demo-fintrace-*`, émulateurs Auth/Firestore/Storage selon `firebase.json`, variables hôte explicites et assertion que le nombre de skips baisse comme prévu. Risques relevés : Java/CLI, durée de démarrage, disponibilité des ports et flakiness. Aucun changement n’a été implémenté sur ce point.
- Parse YAML via `js-yaml` : valide; les jobs `admin-build` et `backend-tests` existent.

## État Git et suite

Le code workflow est au commit local `7f4d113`, avec un commit local d’avance sur la branche distante. Les deux fiches WO-28 de ce rapport sont modifiées localement et non commitées; elles doivent rester visibles pour revue. Aucun push ou PR n’a été créé. La couverture des tests de règles nécessite un travail distinct sur environnement Emulator et des données synthétiques. L’admin ne possède toujours pas de suite de tests unitaires; seul son build est contrôlé ici.

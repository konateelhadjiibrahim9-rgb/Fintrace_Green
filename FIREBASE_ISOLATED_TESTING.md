# Tests Firebase isolés de FinTrace

Les tests d’intégration Flutter utilisent exclusivement Firebase Local Emulator
Suite. Ils ne doivent jamais cibler `fintrace-green-pro`.

## Architecture et garde-fous

- Projet d’émulateur explicite : `fintrace-green-emulator`.
- Auth, Firestore et Storage utilisent les ports locaux `9099`, `8080` et
  `9199`.
- `lib/core/config/firebase_environment.dart` refuse tout test qui n’utilise
  pas `FINTRACE_ENV=test`, `FINTRACE_USE_EMULATORS=true` et le projet
  `fintrace-green-emulator`.
- `main()` échoue explicitement en mode test si Firebase ne peut pas être
  initialisé ou si sa cible est la production.
- Le backend refuse également un environnement `test` sans
  `FIREBASE_PROJECT_ID` dédié ou avec `fintrace-green-pro`.
- Les credentials Admin locaux restent dans des fichiers ignorés (`backend/.env`,
  `backend/serviceAccountKey.json` ou `backend/firebase-service-account.json`)
  et ne sont jamais nécessaires au test Flutter Emulator Suite.
- Les paiements, Premium, Mobile Money et CinetPay ne sont pas appelés par le
  test. Le compte Mobile Money créé est un document métier local sans paiement
  ni transaction automatique.

## Prérequis

1. Installer Firebase CLI et Java (requis par les émulateurs Firestore et
   Storage).
2. Depuis la racine du dépôt, exécuter :

```powershell
.\scripts\run-isolated-flutter-integration.ps1
```

Le script lance `firebase emulators:exec` avec
`firebase.emulators.json`, force le projet `fintrace-green-emulator`, exécute
`integration_test/app_test.dart -d windows` avec les trois variables Dart de
test, puis arrête les émulateurs. L’absence du CLI ou de Flutter provoque un
échec explicite.

Pour un autre device, préciser son identifiant :

```powershell
.\scripts\run-isolated-flutter-integration.ps1 -Device windows
```

Ne remplacez pas le projet passé par `--project` et ne lancez pas ce test avec
les options Firebase générées pour la production.

## Données de test

Chaque exécution crée un utilisateur et des identifiants uniques dans
l’émulateur, vérifie l’absence de transaction lors de la création d’un compte
Mobile Money à solde nul, crée un revenu, une dépense, un budget et rejoue une
transaction hors ligne avec le même identifiant stable. Le test contrôle le
solde matérialisé, le solde total et l’idempotence de la synchronisation, puis
supprime ses documents et son utilisateur. `emulators:exec` fournit en plus une
isolation de processus et détruit l’état en mémoire à la fin.

Les suites Jest manuelles qui écrivent Firestore restent `test.skip` dans
`backend/tests`; elles ne sont pas incluses dans cette procédure et ne doivent
être exécutées qu’avec une cible explicitement isolée.

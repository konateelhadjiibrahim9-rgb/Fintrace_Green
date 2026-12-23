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

1. Installer Firebase CLI, Java 21 ou supérieur (requis par Firebase CLI
   15.27.0 et les émulateurs Firestore
   Storage) et CMake/Visual Studio (requis par le device Windows).
2. Depuis la racine du dépôt, exécuter :

```powershell
.\scripts\run-isolated-flutter-integration.ps1
```

Le script isole également `XDG_CONFIG_HOME` et `FIREBASE_EMULATORS_PATH` dans les
répertoires temporaires `fintrace-firebase-cli-emulator` et
`fintrace-firebase-cli-emulator-cache`; il ne lit ni ne modifie la
configuration Firebase utilisateur existante et ne copie aucun credential.

Le script lance `firebase emulators:exec` avec
`firebase.emulators.json`, force le projet `fintrace-green-emulator`, exécute
`integration_test/app_test.dart -d windows` avec les trois variables Dart de
test, puis arrête les émulateurs. L’absence du CLI ou de Flutter provoque un
échec explicite.

Pour un autre device, préciser son identifiant :

```powershell
.\scripts\run-isolated-flutter-integration.ps1 -Device windows
```

Pour un AVD Android, utilisez son identifiant Flutter/ADB. Le runner sélectionne
alors automatiquement `10.0.2.2`, qui est l’adresse de la machine Windows vue
depuis Android Emulator :

```powershell
adb devices
.\scripts\run-isolated-flutter-integration.ps1 -Device emulator-5554
```

Windows utilise `127.0.0.1`; Android Emulator utilise `10.0.2.2`. Aucun hôte
arbitraire n’est accepté par le runner.

Dans l’environnement validé, le SDK Firebase C++ `11.10.0` fourni par
`firebase_core 2.32.0` contient encore `cmake_minimum_required(VERSION 3.1)`.
CMake `4.3.1` le refuse. Si cette erreur apparaît après la génération du
cache, le contournement reproductible et temporaire est :

```powershell
$cmakeFile = '.\build\windows\x64\extracted\firebase_cpp_sdk_windows\CMakeLists.txt'
(Get-Content -Raw -LiteralPath $cmakeFile).Replace(
  'cmake_minimum_required(VERSION 3.1)',
  'cmake_minimum_required(VERSION 3.5)'
) | Set-Content -NoNewline -LiteralPath $cmakeFile
```

Ce fichier est généré, ignoré par Git et doit être restauré à `3.1` après la
validation. Les erreurs C++ ultérieures des plugins historiques
`firebase_auth 4.20.0` ou `local_auth_windows 1.0.11` avec un Visual Studio
Insiders récent relèvent de la compatibilité du toolchain Windows ; elles ne
doivent pas être contournées par une modification permanente du cache ou du
code métier.

`integration_test` ne prend actuellement pas en charge les devices Web dans
la version Flutter utilisée. `-Device chrome` démarre bien les émulateurs
locaux puis échoue explicitement avant le test ; Chrome ne constitue donc pas
une validation de remplacement.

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

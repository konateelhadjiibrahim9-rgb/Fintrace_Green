# Architecture actuelle de FinTrace Green

**Référence factuelle au 2026-12-09.** Cette page décrit le code et les configurations observés dans le dépôt sur la branche `codex/admin-api-url-alignment`. Les rapports historiques ne sont pas utilisés comme source de vérité.

## Architecture générale

### Application Flutter — `lib/`

- Organisation en couches : `core/`, `data/models/`, `data/repositories/`, `data/services/` et `presentation/` (providers, écrans et widgets).
- Gestion d’état principalement avec Riverpod, avec Provider également présent dans `pubspec.yaml`.
- Navigation avec GoRouter dans `lib/presentation/router/app_router.dart`.
- Firebase Client : Core, Auth, Firestore, Messaging, Analytics et Storage. L’application prend en charge production, staging et un environnement de test explicitement dirigé vers Firebase Local Emulator Suite.
- Le code inclut des parcours de transactions, comptes, budgets, épargne, notifications, analytics et ESG.

### Backend — `backend/src/`

- API Node.js / Express organisée en routes, contrôleurs, services, middleware et configuration.
- Les routes sont montées sous `/api` dans `backend/src/index.js`. Les groupes incluent auth, utilisateurs, transactions, budgets, objectifs d’épargne, abonnements, analytics, ESG, paiements, vérification et IA.
- Firebase Admin initialise Firestore, Auth, Storage et Messaging. L’authentification des clients vérifie les Firebase ID tokens ; les contrôleurs dérivent l’UID utilisateur du token.
- Les erreurs Express sont renvoyées sous la forme `{ success: false, error: { code, message } }`.
- Les environnements backend distinguent production (`fintrace-green-pro`), staging (`fintrace-green-staging`) et test avec projet dédié et émulateurs obligatoires.

### Panneau admin — `admin-panel/src/`

- React 18, Vite, React Router, Axios, Recharts et Tailwind CSS.
- Les pages couvrent le tableau de bord, utilisateurs, transactions, abonnements, comptes admin, audit, analytics, diagnostic et paramètres.
- La connexion utilise Firebase Auth, puis le panneau charge le profil via `GET /auth/me`.

### Firestore

- Les règles et index sont à la racine dans `firestore.rules` et `firestore.indexes.json`.
- Le projet de production déclaré dans le code est `fintrace-green-pro`.
- Les documents de profil et certaines préférences peuvent être modifiés par leur propriétaire dans les limites des champs autorisés.
- Les écritures financières client directes sont refusées ; transactions, comptes, budgets, épargne et abonnements sont modifiés via le backend. Les lectures propriétaires prévues sont autorisées par les règles.
- Les écritures du backend passent par Firebase Admin et ne sont pas soumises aux règles de sécurité Firestore côté client.

### Docker

- `docker-compose.yml` définit le backend, le panneau admin, Redis et Nginx. Le backend expose `3000:3000`, l’admin `5174:80`, et Nginx les ports `80` et `443`. Redis n’a pas de port hôte publié dans ce fichier.
- `docker-compose.override.yml` ajoute `3002:3000` au backend et `8081:80` à Nginx.
- La configuration de déploiement attend un `FIREBASE_PROJECT_ID`, des identifiants Firebase Admin et un `JWT_SECRET` pour le backend de production. Le panneau reçoit sa configuration Firebase Web et son URL API au build.

## Corrections présentes sur la branche

- **Base API admin** — `admin-panel/src/lib/api.js` ajoute `/api` à `VITE_API_URL` si nécessaire, conserve les bases déjà suffixées par `/api`, et utilise `/api` relatif en mode Vite développement. La route de santé backend est `/api/health` ; le client utilise `/health` relativement à sa base normalisée.
- **Création admin** — `usersApi.create` appelle `POST /users`, route backend qui crée un utilisateur Firebase Auth et son document. `CreateAdminPage` utilise ce helper. Le helper `authApi.login` est conservé pour compatibilité et commenté comme obsolète ; le backend renvoie `410 AUTH_FLOW_RETIRED` sur `/api/auth/admin/login`.
- **Repository règles de transaction** — l’ancien `lib/data/repositories/transaction_rule_repository.dart`, qui lisait la collection globale désactivée `transaction_rules`, a été supprimé car aucun code ne l’utilisait. Le code actif utilise `firebase_transaction_rule_repository.dart` et `users/{uid}/transactionRules`.
- **Erreurs de transaction** — `FirebaseTransactionRepository` extrait désormais `error.message` en priorité, puis accepte les formats top-level `message` et `data.message`, avant le fallback `Erreur transaction backend`. Un test ciblé se trouve dans `test/firebase_transaction_repository_error_test.dart`.

## Zones sensibles et état réel

### Mobile Money

- `PaymentIntegrations.mobileMoney` reste `pendingIntegration` dans `lib/data/services/payment_integration_status.dart`; le catalogue backend déclare également le moyen de paiement désactivé.
- Le service backend `mobileMoneyService.js` contient une ébauche d’adaptateurs HTTP et des variables d’environnement pour Orange Money, MTN Money et Moov Money. Aucun consommateur de ce service n’a été trouvé dans les routes/controllers du backend inspectés ; les opérateurs ne sont donc pas intégrés au flux de paiement actif.
- Wave est accepté comme valeur de fournisseur dans le contrôleur de vérification OTP et apparaît dans des données de test, mais aucun adaptateur de paiement Wave n’a été trouvé côté backend.
- `POST /api/mobile-money-verification/verify-otp` marque la session de vérification comme validée et renvoie `accountData`, le numéro et le fournisseur. Il ne crée pas le compte dans une collection `mobileMoneyAccounts`.
- Le provider Flutter de vérification Mobile Money n’obtient pas lui-même le Firebase ID token : il l’accepte comme argument facultatif. Le verrou `pendingIntegration` empêche actuellement ce provider d’envoyer ses requêtes.

### Parcours OTP distincts

- **Connexion par téléphone** : `phone_auth_screen.dart` utilise Firebase Auth `verifyPhoneNumber`, reçoit le SMS Firebase et connecte l’utilisateur avec le credential Firebase.
- **Vérification de compte** : `otp_verification_screen.dart` appelle `/api/verification/send-otp`, `/verify-otp` et `/resend-otp`. Le backend gère les sessions `otpSessions`, l’envoi SMS/email et les statuts de vérification du profil.
- **Vérification Mobile Money** : routes séparées sous `/api/mobile-money-verification`; les sessions sont conservées dans `mobileMoneyVerificationSessions`. Ce parcours reste verrouillé dans l’app tant que l’intégration est `pendingIntegration`.

### Flux transaction actif

- Flutter appelle `POST /api/transactions` à travers `ApiClient` et envoie un Firebase ID token ainsi qu’une clé d’idempotence.
- Le contrôleur prend l’UID depuis le token authentifié. Le service valide l’idempotence, le montant, le type et les comptes, puis écrit la transaction et actualise les soldes dans une transaction Firestore.
- Le client ne réalise pas ces écritures financières directement ; les règles Firestore refusent les écritures client sur ces documents.
- Les erreurs backend utilisent `error.message`; le repository Flutter extrait maintenant ce champ et conserve des fallbacks pour les autres formats.

## Tests vérifiés

- `flutter test --no-pub` : **112 tests passés**.
- Backend `npm test -- --runInBand` : **23 suites passées, 2 ignorées ; 115 tests passés, 34 ignorés**.
- `git diff --check` : propre après les modifications de la branche.
- Les tests d’intégration dans `integration_test/` n’ont pas été exécutés lors de la dernière vérification : Firebase CLI, Java et CMake étaient absents du `PATH`, et les ports locaux des émulateurs Firebase (9099, 8080, 9199) n’étaient pas en écoute.
- Le lanceur `scripts/run-isolated-flutter-integration.ps1` appelle actuellement seulement `integration_test/app_test.dart`; `integration_test/savings_goal_option_a_test.dart` n’est pas inclus dans ce lanceur.

# Profils de build FinTrace Green

Ce document décrit les cibles FinTrace sans y placer de secret. Les clés de
compte de service, JWT, mots de passe de signature et fichiers `.env` restent
hors Git et sont injectés par un gestionnaire de secrets ou par GitHub Actions.

## Environnements Firebase

| Profil | Commande / paramètres | Projet Firebase | Usage autorisé |
| --- | --- | --- | --- |
| Test local | `--dart-define=FINTRACE_ENV=test --dart-define=FINTRACE_USE_EMULATORS=true` | `fintrace-green-emulator` | Tests unitaires et intégration isolée uniquement. |
| Staging Flutter | `--dart-define=FINTRACE_ENV=staging --dart-define=FINTRACE_STAGING_API_KEY=…` | `fintrace-green-staging` | Validation manuelle ou E2E contrôlée. |
| Production Flutter | aucun define d’environnement Firebase ou `--dart-define=FINTRACE_ENV=production` | `fintrace-green-pro` | Build release signé uniquement. |

Le mode `test` refuse toute cible autre que l’Emulator Suite. Le backend et le
workflow staging refusent explicitement le projet production.

## CI staging

Le workflow [staging-e2e.yml](../.github/workflows/staging-e2e.yml) est
déclenché manuellement. Il utilise le GitHub Environment protégé `staging`, ce
qui évite qu’une pull request ou un push ordinaire puisse créer des données de
test dans Firebase staging.

Secrets requis dans cet Environment :

- `FINTRACE_STAGING_SERVICE_ACCOUNT_JSON` ;
- `FINTRACE_STAGING_JWT_SECRET` ;
- `FINTRACE_STAGING_FIREBASE_API_KEY` ;
- `FINTRACE_STAGING_FIREBASE_AUTH_DOMAIN` ;
- `FINTRACE_STAGING_FIREBASE_STORAGE_BUCKET` ;
- `FINTRACE_STAGING_FIREBASE_MESSAGING_SENDER_ID` ;
- `FINTRACE_STAGING_FIREBASE_APP_ID` ;
- `FINTRACE_STAGING_FIREBASE_MEASUREMENT_ID` si Analytics est configuré.

Le workflow crée le credential Admin dans le répertoire temporaire du runner,
valide son `project_id`, démarre `docker-compose.staging.yml`, exécute l’E2E
et supprime ensuite le credential et les conteneurs. Il ne reçoit ni ne lit les
secrets de production.

## Production Android

Le build release cible le package Android `ci.fintrace.green` et la
configuration Firebase production déjà fournie par
`android/app/google-services.json`. Les secrets de signature ne doivent être
fournis que temporairement par la CI ou le poste de release :

- `ANDROID_KEYSTORE_BASE64` ;
- `ANDROID_KEY_ALIAS` ;
- `ANDROID_KEY_PASSWORD` ;
- `ANDROID_STORE_PASSWORD`.

La CI de release active `FINTRACE_REQUIRE_RELEASE_SIGNING=true`. Les fichiers
`upload-keystore.jks` et `android/key.properties` restent ignorés et ne doivent
jamais être ajoutés à l’index Git.

## Checklist avant promotion vers production

1. Validation Flutter, backend et E2E staging vertes.
2. Revue humaine des modifications et des secrets GitHub Environment.
3. Vérification de la version `versionName` / `versionCode` dans
   `android/app/build.gradle.kts`.
4. Build AAB signé en CI, sans déploiement automatique.
5. Validation explicite avant toute opération Render, Firebase production ou
   Play Store.

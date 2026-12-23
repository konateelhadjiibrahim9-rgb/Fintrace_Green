---
name: testing-fintrace
description: Safe local validation commands for the FinTrace Green backend, admin panel, and Flutter app
---

# Testing FinTrace Green

## Safety boundary

- Use synthetic accounts and the Firebase Local Emulator Suite for authentication, Firestore, and Storage checks.
- Never place real email addresses, passwords, tokens, service-account JSON, private keys, or live project configuration in this guide, fixtures, logs, or command history.
- Do not run local admin-seeding or account-reset scripts against a live Firebase project. The root Compose stack requires explicit Firebase credentials and configures the admin panel for production; it is not a safe default local test stack.

## Fast checks

From the repository root:

```bash
npm --prefix backend ci
npm --prefix backend test -- --runInBand
npm --prefix admin-panel ci
npm --prefix admin-panel run build
flutter analyze --no-fatal-infos
flutter test
```

The admin panel package has a build script but no test script. These commands check the backend tests, admin-panel compilation, Flutter analysis, and Flutter tests without signing or deploying an app.

## Firebase emulator checks

`firebase.json` configures local Auth, Firestore, and Storage emulators. Start them from the repository root with Firebase CLI installed:

```bash
firebase emulators:start --only auth,firestore,storage --project demo-fintrace-local
```

Run the backend in a separate PowerShell terminal with test-only settings. No service-account file or credential is needed for the emulator path:

```powershell
$env:NODE_ENV = 'test'
$env:FINTRACE_ENV = 'test'
$env:FIREBASE_PROJECT_ID = 'demo-fintrace-local'
$env:FIRESTORE_EMULATOR_HOST = '127.0.0.1:8080'
$env:FIREBASE_AUTH_EMULATOR_HOST = '127.0.0.1:9099'
npm --prefix backend start
```

If a test uses Storage, also set `FIREBASE_STORAGE_EMULATOR_HOST` to `127.0.0.1:9199`. Keep test and emulator settings scoped to that terminal; do not substitute a live Firebase project.

When the isolated backend is running, a health smoke check is:

```bash
curl --fail http://127.0.0.1:3000/api/health
```

## Admin authentication flow

The admin panel signs in through the Firebase client SDK, then requests the profile from `GET /api/auth/me` using the Firebase ID token. The legacy `POST /api/auth/admin/login` route returns HTTP 410 and must not be used for verification.

The current admin-panel Firebase client does not connect to the Auth emulator. Until that client is explicitly configured for the local emulator, limit local admin-panel validation to `npm --prefix admin-panel run build`; do not perform a UI sign-in against a live project. Any future login UI check must use a synthetic emulator user and emulator-only Firestore data.

## Reporting results

List the exact commands run and their outcomes. State clearly when UI login, emulator, or integration checks were not run. Do not describe credentials or account state as “known good” in shared documentation.

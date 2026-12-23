# Android staging build

The staging Android variant uses the registered Firebase Android app for
`ci.fintrace.green` and initializes Firebase from `StagingFirebaseOptions`.
The staging API key is public Firebase application configuration and must be
provided at build time; no service-account credential belongs in the mobile
app or this repository.

The Android Google Services Gradle task is disabled for the staging variant so
it cannot reuse the production `android/app/google-services.json`. Production
continues to use that file through the `production` flavor.

PowerShell example (supply the staging Web API key through your local secret
manager or shell session; do not paste it into source files):

```powershell
$env:FINTRACE_STAGING_API_KEY = '<staging Firebase Web API key>'
flutter build apk --flavor staging --dart-define=FINTRACE_ENV=staging --dart-define="FINTRACE_STAGING_API_KEY=$env:FINTRACE_STAGING_API_KEY"
```

Production builds use the production flavor and existing signing setup:

```powershell
flutter build appbundle --flavor production --release --dart-define=FINTRACE_ENV=production
```

Both flavors intentionally retain the Firebase-registered package ID
`ci.fintrace.green`. Installing one flavor replaces the other on the same
device; use separate devices or uninstall before switching environments.

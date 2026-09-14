[CmdletBinding()]
param(
  [string]$Device = 'windows'
)

$ErrorActionPreference = 'Stop'
$productionProjectId = 'fintrace-green-pro'
$emulatorProjectId = 'fintrace-green-emulator'

if ($emulatorProjectId -eq $productionProjectId) {
  throw 'Configuration de test invalide: le projet émulateur ne peut pas être la production.'
}

$firebase = Get-Command firebase -ErrorAction SilentlyContinue
if (-not $firebase) {
  throw 'Firebase CLI introuvable. Installez Firebase CLI et Java avant de lancer ce script.'
}

$flutter = Get-Command flutter -ErrorAction SilentlyContinue
if (-not $flutter) {
  throw 'Flutter CLI introuvable.'
}

$testCommand = @(
  'flutter test integration_test/app_test.dart',
  "-d $Device",
  '--no-pub',
  '--dart-define=FINTRACE_ENV=test',
  '--dart-define=FINTRACE_USE_EMULATORS=true',
  '--dart-define=FIREBASE_EMULATOR_HOST=127.0.0.1'
) -join ' '

Write-Host "Cible Firebase: $emulatorProjectId (Emulator Suite local uniquement)"
Write-Host "Projet de production explicitement interdit: $productionProjectId"

& $firebase.Source emulators:exec `
  --config firebase.emulators.json `
  --project $emulatorProjectId `
  --only auth,firestore,storage `
  $testCommand

exit $LASTEXITCODE

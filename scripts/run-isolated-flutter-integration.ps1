[CmdletBinding()]
param(
  [string]$Device = 'windows'
)

$ErrorActionPreference = 'Stop'
$productionProjectId = 'fintrace-green-pro'
$emulatorProjectId = 'fintrace-green-emulator'
$emulatorHost = if ($Device -match '^emulator-\d+$') {
  '10.0.2.2'
} elseif ($Device -in @('windows', 'chrome', 'edge')) {
  '127.0.0.1'
} else {
  throw 'Device non supporté pour les tests Firebase isolés. Utilisez windows ou un AVD emulator-<port>.'
}

if ($emulatorProjectId -eq $productionProjectId) {
  throw 'Configuration de test invalide: le projet émulateur ne peut pas être la production.'
}

$firebaseCommand = Get-Command firebase.cmd -ErrorAction SilentlyContinue
$firebasePath = if ($firebaseCommand) {
  $firebaseCommand.Source
} else {
  Join-Path $env:APPDATA 'npm\firebase.cmd'
}
if (-not (Test-Path -LiteralPath $firebasePath)) {
  throw 'Firebase CLI introuvable. Installez Firebase CLI et Java avant de lancer ce script.'
}

$flutterCommand = Get-Command flutter.bat -ErrorAction SilentlyContinue
$flutterPath = if ($flutterCommand) {
  $flutterCommand.Source
} else {
  'C:\src\flutter\bin\flutter.bat'
}
if (-not (Test-Path -LiteralPath $flutterPath)) {
  throw 'Flutter CLI introuvable.'
}

$javaCommand = Get-Command java.exe -ErrorAction SilentlyContinue
$javaCandidates = @()
if ($env:JAVA_HOME) {
  $javaCandidates += Join-Path $env:JAVA_HOME 'bin\java.exe'
}
if ($javaCommand) {
  $javaCandidates += $javaCommand.Source
}
$javaCandidates += Get-ChildItem (Join-Path $env:LOCALAPPDATA 'Fintrace\jdk21\*\bin\java.exe') -File -ErrorAction SilentlyContinue | Select-Object -ExpandProperty FullName
$javaCandidates += Get-ChildItem 'C:\Program Files\Eclipse Adoptium\*\bin\java.exe' -File -ErrorAction SilentlyContinue | Select-Object -ExpandProperty FullName
$javaCandidates += Get-ChildItem 'C:\Program Files\Java\jdk-21*\bin\java.exe' -File -ErrorAction SilentlyContinue | Select-Object -ExpandProperty FullName
$javaPath = $null
foreach ($candidate in ($javaCandidates | Where-Object { $_ } | Select-Object -Unique)) {
  if (Test-Path -LiteralPath $candidate) {
    $javaVersion = (& $candidate -version 2>&1 | Out-String)
    if ($javaVersion -match 'version "21\.') {
      $javaPath = $candidate
      break
    }
  }
}
if (-not $javaPath) {
  throw 'Java 21+ introuvable. Firebase CLI 15.27.0 ne prend plus en charge Java 17 pour les émulateurs.'
}
$javaHome = Split-Path -Parent (Split-Path -Parent $javaPath)
$env:JAVA_HOME = $javaHome

$cmakeCommand = Get-Command cmake.exe -ErrorAction SilentlyContinue
$cmakeCandidates = @(
  if ($cmakeCommand) { $cmakeCommand.Source },
  (Join-Path $env:ProgramFiles 'CMake\bin\cmake.exe'),
  (Join-Path $env:ProgramFiles 'Microsoft Visual Studio\18\Insiders\Common7\IDE\CommonExtensions\Microsoft\CMake\CMake\bin\cmake.exe')
)
$cmakePath = $cmakeCandidates | Where-Object { $_ -and (Test-Path -LiteralPath $_) } | Select-Object -First 1
if (-not $cmakePath) {
  throw 'CMake introuvable. CMake est requis pour le device Windows.'
}

# Firebase CLI must not read or write the user's existing configuration. This
# directory contains only emulator-session metadata and never production auth.
$isolatedCliConfig = Join-Path $env:TEMP 'fintrace-firebase-cli-emulator'
$isolatedCliCache = Join-Path $env:TEMP 'fintrace-firebase-cli-emulator-cache'
$env:XDG_CONFIG_HOME = $isolatedCliConfig
$env:FIREBASE_EMULATORS_PATH = $isolatedCliCache
$env:PATH = "$javaHome\bin;$(Split-Path -Parent $firebasePath);$(Split-Path -Parent $flutterPath);$(Split-Path -Parent $cmakePath);$env:PATH"

$testCommand = @(
  'flutter test integration_test/app_test.dart',
  "-d $Device",
  '--no-pub',
  '--dart-define=FINTRACE_ENV=test',
  '--dart-define=FINTRACE_USE_EMULATORS=true',
  "--dart-define=FIREBASE_EMULATOR_HOST=$emulatorHost"
) -join ' '

Write-Host "Cible Firebase: $emulatorProjectId (Emulator Suite local uniquement)"
Write-Host "Projet de production explicitement interdit: $productionProjectId"
Write-Host "Hôte Firebase Emulator utilisé par l'application: $emulatorHost"
Write-Host "Configuration Firebase CLI isolée: $isolatedCliConfig"
Write-Host "Cache Firebase CLI isolé: $isolatedCliCache"

& $firebasePath emulators:exec `
  --config firebase.emulators.json `
  --project $emulatorProjectId `
  --only auth,firestore,storage `
  $testCommand

exit $LASTEXITCODE

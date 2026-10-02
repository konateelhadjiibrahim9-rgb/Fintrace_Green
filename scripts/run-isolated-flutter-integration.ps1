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

function Get-JavaVersionOutput {
  param([Parameter(Mandatory = $true)][string]$JavaExecutable)

  $processInfo = [System.Diagnostics.ProcessStartInfo]::new()
  $processInfo.FileName = $JavaExecutable
  $processInfo.Arguments = '-version'
  $processInfo.UseShellExecute = $false
  $processInfo.CreateNoWindow = $true
  $processInfo.RedirectStandardOutput = $true
  $processInfo.RedirectStandardError = $true
  $process = [System.Diagnostics.Process]::new()
  try {
    $process.StartInfo = $processInfo
    [void]$process.Start()
    $stdout = $process.StandardOutput.ReadToEnd()
    $stderr = $process.StandardError.ReadToEnd()
    $process.WaitForExit()
    return "$stdout`n$stderr"
  } finally {
    $process.Dispose()
  }
}

$javaCommand = Get-Command java.exe -ErrorAction SilentlyContinue
$javaCandidates = @()
if ($env:JAVA_HOME) {
  $javaCandidates += Join-Path $env:JAVA_HOME 'bin\java.exe'
}
if ($javaCommand) {
  $javaCandidates += $javaCommand.Source
}
$javaCandidates += Get-ChildItem (Join-Path $env:LOCALAPPDATA 'Fintrace\jdk17\*\bin\java.exe') -File -ErrorAction SilentlyContinue | Select-Object -ExpandProperty FullName
$javaCandidates += Get-ChildItem 'C:\Program Files\Java\jdk-17*\bin\java.exe' -File -ErrorAction SilentlyContinue | Select-Object -ExpandProperty FullName
$javaPath = $null
foreach ($candidate in ($javaCandidates | Where-Object { $_ } | Select-Object -Unique)) {
  if (Test-Path -LiteralPath $candidate) {
    $javaVersion = Get-JavaVersionOutput -JavaExecutable $candidate
    if ($javaVersion -match 'version "17\.') {
      $javaPath = $candidate
      break
    }
  }
}
if (-not $javaPath) {
  throw 'Java 17 introuvable. Java 17 est requis pour Flutter/Gradle et les tests isolés FinTrace.'
}
$javaHome = Split-Path -Parent (Split-Path -Parent $javaPath)

$firebaseJavaCandidates = @(
  (Join-Path $env:ProgramFiles 'Java\jdk-21*\bin\java.exe'),
  (Join-Path $env:ProgramFiles 'Eclipse Adoptium\*\bin\java.exe'),
  (Join-Path $env:ProgramFiles 'Android\Android Studio\jbr\bin\java.exe')
)
$firebaseJavaCandidates += Get-ChildItem (Join-Path $env:LOCALAPPDATA 'Fintrace\jdk21\*\bin\java.exe') -File -ErrorAction SilentlyContinue | Select-Object -ExpandProperty FullName
$firebaseJavaCandidates += Get-ChildItem 'C:\Program Files\Java\jdk-21*\bin\java.exe' -File -ErrorAction SilentlyContinue | Select-Object -ExpandProperty FullName
$firebaseJavaCandidates += Get-ChildItem 'C:\Program Files\Eclipse Adoptium\*\bin\java.exe' -File -ErrorAction SilentlyContinue | Select-Object -ExpandProperty FullName
$firebaseJavaPath = $null
$firebaseJavaMajor = 0
foreach ($candidate in ($firebaseJavaCandidates | Where-Object { $_ } | Select-Object -Unique)) {
  $resolvedCandidate = if (Test-Path -LiteralPath $candidate) {
    $candidate
  } else {
    Get-ChildItem -Path $candidate -File -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty FullName
  }
  if ($resolvedCandidate -and (Test-Path -LiteralPath $resolvedCandidate)) {
    $javaVersion = Get-JavaVersionOutput -JavaExecutable $resolvedCandidate
    $major = 0
    if ($javaVersion -match 'version "(?<major>\d+)\.') {
      $major = [int]$Matches.major
    }
    if ($major -ge 21) {
      $firebaseJavaPath = $resolvedCandidate
      $firebaseJavaMajor = $major
      break
    }
  }
}
if (-not $firebaseJavaPath) {
  throw 'JDK 21 ou supérieur introuvable pour Firebase CLI. Chemins vérifiés: C:\Program Files\Java\jdk-21*, C:\Program Files\Eclipse Adoptium\* et C:\Program Files\Android\Android Studio\jbr.'
}
$firebaseJavaHome = Split-Path -Parent (Split-Path -Parent $firebaseJavaPath)
$originalPath = $env:PATH
$originalAndroidSdkHome = $env:ANDROID_SDK_HOME
$originalAndroidUserHome = $env:ANDROID_USER_HOME
$androidUserHome = if ($env:ANDROID_USER_HOME) {
  $env:ANDROID_USER_HOME
} else {
  Join-Path $env:USERPROFILE '.android'
}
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
$flutterPathEnvironment = "$javaHome\bin;$(Split-Path -Parent $flutterPath);$(Split-Path -Parent $cmakePath);$originalPath"
$firebasePathEnvironment = "$firebaseJavaHome\bin;$(Split-Path -Parent $firebasePath);$(Split-Path -Parent $flutterPath);$(Split-Path -Parent $cmakePath);$originalPath"

$nodeCommand = Get-Command node.exe -ErrorAction SilentlyContinue
if (-not $nodeCommand) {
  throw 'Node.js est requis pour démarrer le backend local isolé.'
}
$backendPath = Join-Path $PSScriptRoot '..\backend'
$backendEntryPoint = Join-Path $backendPath 'src\index.js'
if (-not (Test-Path -LiteralPath $backendEntryPoint)) {
  throw "Point d’entrée backend introuvable pour les tests isolés."
}
if (Get-NetTCPConnection -LocalPort 3000 -State Listen -ErrorAction SilentlyContinue) {
  throw "Le port 3000 est déjà utilisé. Arrêtez le backend existant avant les tests isolés afin d’éviter toute cible externe."
}

$backendLog = Join-Path $env:TEMP 'fintrace-isolated-backend.log'
$backendErrorLog = Join-Path $env:TEMP 'fintrace-isolated-backend-error.log'
$backendStartInfo = New-Object System.Diagnostics.ProcessStartInfo
$backendStartInfo.FileName = $nodeCommand.Source
$backendStartInfo.Arguments = 'src/index.js'
$backendStartInfo.WorkingDirectory = (Resolve-Path $backendPath).Path
$backendStartInfo.UseShellExecute = $false
$backendStartInfo.CreateNoWindow = $true
$backendStartInfo.RedirectStandardOutput = $true
$backendStartInfo.RedirectStandardError = $true
$backendStartInfo.EnvironmentVariables['NODE_ENV'] = 'test'
$backendStartInfo.EnvironmentVariables['FINTRACE_ENV'] = 'test'
$backendStartInfo.EnvironmentVariables['FIREBASE_PROJECT_ID'] = $emulatorProjectId
$backendStartInfo.EnvironmentVariables['FIRESTORE_EMULATOR_HOST'] = '127.0.0.1:8080'
$backendStartInfo.EnvironmentVariables['FIREBASE_AUTH_EMULATOR_HOST'] = '127.0.0.1:9099'
$backendStartInfo.EnvironmentVariables['STORAGE_EMULATOR_HOST'] = '127.0.0.1:9199'
$backendStartInfo.EnvironmentVariables['PORT'] = '3000'
$backendStartInfo.EnvironmentVariables['CORS_ORIGIN'] = 'http://localhost:3000'
$backendProcess = New-Object System.Diagnostics.Process
$backendProcess.StartInfo = $backendStartInfo
$backendProcess.Start() | Out-Null
$backendProcess.BeginOutputReadLine()
$backendProcess.BeginErrorReadLine()

$flutterTestWrapper = Join-Path $env:TEMP ("fintrace-isolated-flutter-test-{0}.cmd" -f ([guid]::NewGuid().ToString('N')))
$flutterTestCommand = @(
  'test integration_test/app_test.dart',
  "-d $Device",
  '--no-pub',
  '--dart-define=FINTRACE_ENV=test',
  '--dart-define=FINTRACE_USE_EMULATORS=true',
  "--dart-define=FIREBASE_EMULATOR_HOST=$emulatorHost",
  "--dart-define=FINTRACE_API_BASE_URL=http://$emulatorHost`:3000/api"
) -join ' '
$flutterWrapperContent = @"
@echo off
set "JAVA_HOME=$javaHome"
set "ANDROID_USER_HOME=$androidUserHome"
set "ANDROID_SDK_HOME="
set "PATH=$javaHome\bin;$(Split-Path -Parent $flutterPath);$(Split-Path -Parent $cmakePath);$originalPath"
"$flutterPath" $flutterTestCommand
exit /b %ERRORLEVEL%
"@
[System.IO.File]::WriteAllText($flutterTestWrapper, $flutterWrapperContent, [System.Text.UTF8Encoding]::new($false))

Write-Host "Cible Firebase: $emulatorProjectId (Emulator Suite local uniquement)"
Write-Host "Projet de production explicitement interdit: $productionProjectId"
Write-Host "Hôte Firebase Emulator utilisé par l'application: $emulatorHost"
Write-Host "Configuration Firebase CLI isolée: $isolatedCliConfig"
Write-Host "Cache Firebase CLI isolé: $isolatedCliCache"
Write-Host "JDK Firebase CLI local: $firebaseJavaHome (Java $firebaseJavaMajor)"

$exitCode = 1
try {
  $env:JAVA_HOME = $firebaseJavaHome
  $env:PATH = $firebasePathEnvironment
  & $firebasePath emulators:exec `
    --config firebase.emulators.json `
    --project $emulatorProjectId `
    --only auth,firestore,storage `
    ('"' + $flutterTestWrapper + '"')
  $exitCode = $LASTEXITCODE
} finally {
  if ($backendProcess -and -not $backendProcess.HasExited) {
    $backendProcess.Kill()
    $backendProcess.WaitForExit(5000)
  }
  $env:JAVA_HOME = $javaHome
  $env:PATH = $flutterPathEnvironment
  if ($null -eq $originalAndroidSdkHome) {
    Remove-Item Env:ANDROID_SDK_HOME -ErrorAction SilentlyContinue
  } else {
    $env:ANDROID_SDK_HOME = $originalAndroidSdkHome
  }
  if ($null -eq $originalAndroidUserHome) {
    Remove-Item Env:ANDROID_USER_HOME -ErrorAction SilentlyContinue
  } else {
    $env:ANDROID_USER_HOME = $originalAndroidUserHome
  }
  if (Test-Path -LiteralPath $flutterTestWrapper) {
    Remove-Item -LiteralPath $flutterTestWrapper -Force -ErrorAction SilentlyContinue
  }
}

exit $exitCode

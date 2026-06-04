# Script PowerShell pour créer le keystore Android pour le Play Store
# Usage: .\scripts\create_keystore.ps1

$ErrorActionPreference = "Stop"

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  Création du Keystore FinTrace Green   " -ForegroundColor Cyan
Write-Host "  Pour publication Google Play Store     " -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Vérifier que keytool est disponible
$javaHome = $env:JAVA_HOME
if (-not $javaHome) {
    Write-Error "JAVA_HOME n'est pas défini. Assurez-vous que Java JDK est installé."
    exit 1
}

$keytool = Join-Path $javaHome "bin\keytool.exe"
if (-not (Test-Path $keytool)) {
    Write-Error "keytool.exe introuvable dans $javaHome\bin"
    exit 1
}

Write-Host "✓ Java trouvé: $javaHome" -ForegroundColor Green

# Définir les chemins
$projectRoot = Split-Path -Parent $PSScriptRoot
$keystorePath = Join-Path $projectRoot "android\app\fintrace-release-key.jks"
$keyPropertiesPath = Join-Path $projectRoot "android\key.properties"

Write-Host ""
Write-Host "Le keystore sera créé dans: $keystorePath" -ForegroundColor Yellow
Write-Host ""

# Vérifier si le keystore existe déjà
if (Test-Path $keystorePath) {
    Write-Host "⚠️  Un keystore existe déjà à cette location." -ForegroundColor Yellow
    $overwrite = Read-Host "Voulez-vous l'écraser? (oui/non)"
    if ($overwrite -ne "oui") {
        Write-Host "Annulé." -ForegroundColor Red
        exit 0
    }
    Remove-Item $keystorePath -Force
}

# Collecter les informations
Write-Host ""
Write-Host "=== Configuration du Keystore ===" -ForegroundColor Cyan
Write-Host ""

$storePassword = Read-Host "Mot de passe du keystore (gardez-le précieusement!)" -AsSecureString
$keyPassword = Read-Host "Mot de passe de la clé (peut être identique)" -AsSecureString

Write-Host ""
Write-Host "=== Informations du Certificat ===" -ForegroundColor Cyan
Write-Host ""

$alias = "fintrace"
$validity = 10000
$commonName = Read-Host "Nom (ex: FinTrace)"
$orgUnit = Read-Host "Unité organisationnelle (ex: Mobile App)"
$org = Read-Host "Organisation (ex: FinTrace CI)"
$city = Read-Host "Ville (ex: Abidjan)"
$state = Read-Host "Région/État (ex: Abidjan)"
$country = Read-Host "Code pays (ex: CI)"

# Convertir les SecureString en texte
$storePasswordText = [Runtime.InteropServices.Marshal]::PtrToStringAuto([Runtime.InteropServices.Marshal]::SecureStringToBSTR($storePassword))
$keyPasswordText = [Runtime.InteropServices.Marshal]::PtrToStringAuto([Runtime.InteropServices.Marshal]::SecureStringToBSTR($keyPassword))

# Créer le keystore
Write-Host ""
Write-Host "Création du keystore..." -ForegroundColor Yellow
Write-Host ""

$dname = "CN=$commonName, OU=$orgUnit, O=$org, L=$city, ST=$state, C=$country"

& $keytool -genkey -v `
    -keystore $keystorePath `
    -alias $alias `
    -keyalg RSA `
    -keysize 2048 `
    -validity $validity `
    -storepass $storePasswordText `
    -keypass $keyPasswordText `
    -dname $dname

if ($LASTEXITCODE -ne 0) {
    Write-Error "Échec de la création du keystore"
    exit 1
}

Write-Host ""
Write-Host "✓ Keystore créé avec succès!" -ForegroundColor Green
Write-Host ""

# Créer le fichier key.properties
Write-Host "Création du fichier key.properties..." -ForegroundColor Yellow

$keyPropertiesContent = @"
storePassword=$storePasswordText
keyPassword=$keyPasswordText
keyAlias=$alias
storeFile=app/fintrace-release-key.jks
"@

$keyPropertiesContent | Out-File -FilePath $keyPropertiesPath -Encoding UTF8 -NoNewline

Write-Host "✓ Fichier key.properties créé!" -ForegroundColor Green
Write-Host ""

# Vérifier
Write-Host "=== Vérification ===" -ForegroundColor Cyan
Write-Host ""
Write-Host "Keystore: $keystorePath" -ForegroundColor Gray
Write-Host "Properties: $keyPropertiesPath" -ForegroundColor Gray
Write-Host ""

# Afficher les détails du keystore
Write-Host "Détails du keystore:" -ForegroundColor Cyan
& $keytool -list -v -keystore $keystorePath -storepass $storePasswordText | Select-String -Pattern "Alias|Créé|Valide jusqu'"

Write-Host ""
Write-Host "========================================" -ForegroundColor Green
Write-Host "  Keystore prêt pour le Play Store!     " -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
Write-Host ""
Write-Host "⚠️  IMPORTANT: Sauvegardez ces fichiers précieusement:" -ForegroundColor Yellow -BackgroundColor Black
Write-Host "   1. $keystorePath" -ForegroundColor Yellow
Write-Host "   2. $keyPropertiesPath" -ForegroundColor Yellow
Write-Host ""
Write-Host "   Sans le keystore, vous ne pourrez plus mettre à jour l'app!" -ForegroundColor Red
Write-Host ""
Write-Host "Prochaines étapes:" -ForegroundColor Cyan
Write-Host "   1. flutter build appbundle --release" -ForegroundColor White
Write-Host "   2. Upload build/app/outputs/bundle/release/app-release.aab sur Play Console" -ForegroundColor White
Write-Host ""

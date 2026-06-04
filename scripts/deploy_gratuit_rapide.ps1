#!/usr/bin/env pwsh
# Script de deploiement 100% gratuit - FinTrace Green
# Usage: .\scripts\deploy_gratuit_rapide.ps1

$ErrorActionPreference = "Stop"

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  DEPLOIEMENT GRATUIT - FinTrace Green " -ForegroundColor Cyan
Write-Host "  0 FCFA - Methode rapide               " -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Verifier qu'on est dans le bon dossier
if (-not (Test-Path "pubspec.yaml")) {
    Write-Error "Executez ce script depuis la racine du projet Flutter"
    exit 1
}

# Etape 1: Nettoyer
Write-Host "[1/5] Nettoyage..." -ForegroundColor Yellow
flutter clean | Out-Null
Write-Host "✓ Projet nettoye" -ForegroundColor Green

# Etape 2: Dependencies
Write-Host ""
Write-Host "[2/5] Installation dependances..." -ForegroundColor Yellow
flutter pub get | Out-Null
Write-Host "✓ Dependencies OK" -ForegroundColor Green

# Etape 3: Build APK
Write-Host ""
Write-Host "[3/5] Build APK Release..." -ForegroundColor Yellow
Write-Host "Cette etape prend 3-5 minutes..." -ForegroundColor Gray

flutter build apk --release

if ($LASTEXITCODE -ne 0) {
    Write-Error "Build APK a echoue"
    exit 1
}

$apkPath = "build\app\outputs\flutter-apk\app-release.apk"
if (-not (Test-Path $apkPath)) {
    Write-Error "APK introuvable: $apkPath"
    exit 1
}

$fileInfo = Get-Item $apkPath
$fileSizeMB = [math]::Round($fileInfo.Length / 1MB, 2)

Write-Host "✓ APK genere: $fileSizeMB Mo" -ForegroundColor Green

# Etape 4: Preparation distribution
Write-Host ""
Write-Host "[4/5] Preparation distribution gratuite..." -ForegroundColor Yellow

# Creer dossier dist
$distPath = "dist\gratuit"
if (-not (Test-Path $distPath)) {
    New-Item -ItemType Directory -Path $distPath -Force | Out-Null
}

# Copier APK avec nom versionne
$version = "1.0.0"
$apkName = "fintrace-green-v$version.apk"
Copy-Item $apkPath "$distPath\$apkName" -Force

Write-Host "✓ APK copie dans: $distPath\$apkName" -ForegroundColor Green

# Generer QR code URL (placeholder)
Write-Host ""
Write-Host "[5/5] Options de distribution..." -ForegroundColor Yellow

Write-Host ""
Write-Host "========================================" -ForegroundColor Green
Write-Host "  APK PRET POUR DISTRIBUTION !         " -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
Write-Host ""
Write-Host "Fichier APK:" -ForegroundColor Cyan
Write-Host "  Local: $distPath\$apkName" -ForegroundColor White
Write-Host "  Taille: $fileSizeMB Mo" -ForegroundColor White
Write-Host ""
Write-Host "METHODES DE DISTRIBUTION GRATUITES:" -ForegroundColor Cyan
Write-Host ""
Write-Host "1. FIREBASE APP DISTRIBUTION (Recommande)" -ForegroundColor Yellow
Write-Host "   - Gratuit jusqu'a 200 testeurs" -ForegroundColor Gray
Write-Host "   - Mise a jour automatique" -ForegroundColor Gray
Write-Host "   - URL: https://console.firebase.google.com/project/fintracegreen-e803a/appdistribution" -ForegroundColor White
Write-Host ""
Write-Host "2. WHATSAPP / TELEGRAM" -ForegroundColor Yellow
Write-Host "   - Envoyez l'APK directement" -ForegroundColor Gray
Write-Host "   - immediat, simple" -ForegroundColor Gray
Write-Host ""
Write-Host "3. GOOGLE DRIVE" -ForegroundColor Yellow
Write-Host "   - Uploadez l'APK sur Drive" -ForegroundColor Gray
Write-Host "   - Partagez lien public" -ForegroundColor Gray
Write-Host ""
Write-Host "4. GITHUB RELEASES" -ForegroundColor Yellow
Write-Host "   - Creez une release sur GitHub" -ForegroundColor Gray
Write-Host "   - Attachez l'APK" -ForegroundColor Gray
Write-Host ""
Write-Host "5. F-DROID (Avance)" -ForegroundColor Yellow
Write-Host "   - Store alternatif 100% gratuit" -ForegroundColor Gray
Write-Host "   - Processus plus long" -ForegroundColor Gray
Write-Host "   - Guide: https://f-droid.org/docs/Submitting_to_F-Droid_Quick_Start_Guide/" -ForegroundColor White
Write-Host ""
Write-Host "========================================" -ForegroundColor Green
Write-Host "  PROCHAINES ETAPES:                   " -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Green
Write-Host ""
Write-Host "1. Uploadez l'APK sur Firebase App Distribution" -ForegroundColor White
Write-Host "2. Invitez vos 10 premiers testeurs" -ForegroundColor White
Write-Host "3. Collectez feedback" -ForegroundColor White
Write-Host "4. Corrigez bugs si necessaire" -ForegroundColor White
Write-Host "5. Passez a l'echelle (Play Store si +200 users)" -ForegroundColor White
Write-Host ""
Write-Host "Documentation complete: DEPLOIEMENT_100_POURCENT_GRATUIT.md" -ForegroundColor Gray
Write-Host ""

# Option ouvrir dossier
$response = Read-Host "Ouvrir le dossier dist ? (o/n)"
if ($response -eq "o" -or $response -eq "oui") {
    Start-Process "explorer.exe" -ArgumentList (Resolve-Path $distPath)
}

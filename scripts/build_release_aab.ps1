# Script PowerShell pour build l'Android App Bundle (AAB) pour Play Store
# Usage: .\scripts\build_release_aab.ps1

$ErrorActionPreference = "Stop"

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  Build Release AAB - FinTrace Green   " -ForegroundColor Cyan
Write-Host "  Pour publication Google Play Store     " -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Vérifier que nous sommes dans le bon dossier
if (-not (Test-Path "pubspec.yaml")) {
    Write-Error "Ce script doit être exécuté depuis la racine du projet Flutter"
    exit 1
}

# Étape 1 : Clean
Write-Host "[1/6] Nettoyage du projet..." -ForegroundColor Yellow
flutter clean
if ($LASTEXITCODE -ne 0) {
    Write-Error "flutter clean a échoué"
    exit 1
}
Write-Host "✓ Clean terminé" -ForegroundColor Green
Write-Host ""

# Étape 2 : Get dependencies
Write-Host "[2/6] Installation des dépendances..." -ForegroundColor Yellow
flutter pub get
if ($LASTEXITCODE -ne 0) {
    Write-Error "flutter pub get a échoué"
    exit 1
}
Write-Host "✓ Dépendances installées" -ForegroundColor Green
Write-Host ""

# Étape 3 : Analyze
Write-Host "[3/6] Analyse du code..." -ForegroundColor Yellow
flutter analyze
if ($LASTEXITCODE -ne 0) {
    Write-Warning "flutter analyze a détecté des problèmes (non bloquant)"
}
Write-Host "✓ Analyse terminée" -ForegroundColor Green
Write-Host ""

# Étape 4 : Tests (optionnel)
Write-Host "[4/6] Exécution des tests..." -ForegroundColor Yellow
flutter test
if ($LASTEXITCODE -ne 0) {
    Write-Warning "Certains tests ont échoué (non bloquant pour le build)"
}
Write-Host "✓ Tests terminés" -ForegroundColor Green
Write-Host ""

# Étape 5 : Build AAB
Write-Host "[5/6] Build App Bundle Release..." -ForegroundColor Yellow
Write-Host "Cette étape peut prendre 2-5 minutes..." -ForegroundColor Gray

flutter build appbundle --flavor production --release

if ($LASTEXITCODE -ne 0) {
    Write-Error "Build AAB échoué"
    exit 1
}
Write-Host "✓ Build AAB réussi" -ForegroundColor Green
Write-Host ""

# Étape 6 : Vérification
Write-Host "[6/6] Vérification du fichier généré..." -ForegroundColor Yellow

$buildPath = "build\app\outputs\bundle\release\app-release.aab"
if (-not (Test-Path $buildPath)) {
    Write-Error "Fichier AAB introuvable : $buildPath"
    exit 1
}

$fileInfo = Get-Item $buildPath
$fileSizeMB = [math]::Round($fileInfo.Length / 1MB, 2)

Write-Host "✓ Fichier AAB trouvé" -ForegroundColor Green
Write-Host "  Chemin : $buildPath" -ForegroundColor Gray
Write-Host "  Taille : $fileSizeMB Mo" -ForegroundColor Gray
Write-Host ""

# Vérification taille (limite Play Store : 150 Mo)
if ($fileSizeMB -gt 150) {
    Write-Warning "⚠️  Taille supérieure à 150 Mo ! Risque de rejet Play Store."
    Write-Host "   Conseil : Optimiser les assets dans pubspec.yaml" -ForegroundColor Yellow
} else {
    Write-Host "✓ Taille dans la limite Play Store (< 150 Mo)" -ForegroundColor Green
}

Write-Host ""
Write-Host "========================================" -ForegroundColor Green
Write-Host "  BUILD TERMINÉ AVEC SUCCÈS !          " -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
Write-Host ""
Write-Host "Prochaines étapes :" -ForegroundColor Cyan
Write-Host "   1. Tester sur appareil physique :" -ForegroundColor White
Write-Host "      flutter install" -ForegroundColor Gray
Write-Host ""
Write-Host "   2. Upload sur Play Console :" -ForegroundColor White
Write-Host "      $buildPath" -ForegroundColor Gray
Write-Host ""
Write-Host "   3. Guide complet : PLAY_STORE_PUBLISHING_GUIDE.md" -ForegroundColor White
Write-Host ""

# Option : Ouvrir le dossier
$response = Read-Host "Ouvrir le dossier (o/n) ?"
if ($response -eq "o" -or $response -eq "oui") {
    $folderPath = Split-Path -Parent (Resolve-Path $buildPath)
    Start-Process "explorer.exe" -ArgumentList $folderPath
}

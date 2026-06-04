# Script pour déployer la politique de confidentialité sur Firebase Hosting
# Usage: .\scripts\deploy_privacy_policy.ps1

$ErrorActionPreference = "Stop"

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  Deploy Privacy Policy to Firebase    " -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Vérifier que firebase CLI est installé
Write-Host "[1/4] Vérification Firebase CLI..." -ForegroundColor Yellow
try {
    $firebaseVersion = firebase --version 2>&1
    Write-Host "✓ Firebase CLI trouvé : $firebaseVersion" -ForegroundColor Green
} catch {
    Write-Error "Firebase CLI non trouvé. Installez-le avec : npm install -g firebase-tools"
    exit 1
}

# Vérifier que l'utilisateur est connecté
Write-Host ""
Write-Host "[2/4] Vérification connexion Firebase..." -ForegroundColor Yellow
$loginStatus = firebase login:list 2>&1
if ($loginStatus -match "No authorized accounts") {
    Write-Host "⚠️  Non connecté. Connexion en cours..." -ForegroundColor Yellow
    firebase login
} else {
    Write-Host "✓ Connecté à Firebase" -ForegroundColor Green
}

# Préparer le build web si nécessaire
Write-Host ""
Write-Host "[3/4] Préparation des fichiers..." -ForegroundColor Yellow

# Créer build/web s'il n'existe pas
if (-not (Test-Path "build\web")) {
    New-Item -ItemType Directory -Path "build\web" -Force | Out-Null
}

# Copier les fichiers web essentiels
Write-Host "  → Copie index.html..." -ForegroundColor Gray
Copy-Item "web\index.html" "build\web\index.html" -Force -ErrorAction SilentlyContinue

Write-Host "  → Copie privacy.html..." -ForegroundColor Gray  
Copy-Item "web\privacy.html" "build\web\privacy.html" -Force

Write-Host "  → Copie favicon.png..." -ForegroundColor Gray
Copy-Item "web\favicon.png" "build\web\favicon.png" -Force -ErrorAction SilentlyContinue

# Copier le dossier icons si existe
if (Test-Path "web\icons") {
    Write-Host "  → Copie dossier icons..." -ForegroundColor Gray
    if (-not (Test-Path "build\web\icons")) {
        New-Item -ItemType Directory -Path "build\web\icons" -Force | Out-Null
    }
    Copy-Item "web\icons\*" "build\web\icons\" -Force -Recurse -ErrorAction SilentlyContinue
}

Write-Host "✓ Fichiers prêts" -ForegroundColor Green

# Déployer
Write-Host ""
Write-Host "[4/4] Déploiement sur Firebase Hosting..." -ForegroundColor Yellow
Write-Host "Cette étape va publier votre politique de confidentialité..." -ForegroundColor Gray
firebase deploy --only hosting 2>&1

if ($LASTEXITCODE -eq 0) {
    Write-Host ""
    Write-Host "========================================" -ForegroundColor Green
    Write-Host "  DÉPLOIEMENT RÉUSSI !                " -ForegroundColor Green
    Write-Host "========================================" -ForegroundColor Green
    Write-Host ""
    Write-Host "URLs de votre politique :" -ForegroundColor Cyan
    Write-Host "  → https://fintracegreen-e803a.web.app/privacy" -ForegroundColor White
    Write-Host "  → https://fintracegreen-e803a.web.app/privacy.html" -ForegroundColor White
    Write-Host ""
    Write-Host "À indiquer dans le Play Console :" -ForegroundColor Yellow
    Write-Host "  https://fintracegreen-e803a.web.app/privacy" -ForegroundColor White
    Write-Host ""
} else {
    Write-Error "Le déploiement a échoué. Vérifiez les erreurs ci-dessus."
    exit 1
}

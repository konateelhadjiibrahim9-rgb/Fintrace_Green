# Script PowerShell pour démarrer le backend FinTrace
# et résoudre les problèmes de connexion

Write-Host "==============================================" -ForegroundColor Cyan
Write-Host "  DEMARRAGE DU BACKEND FINTRACE" -ForegroundColor Cyan
Write-Host "==============================================" -ForegroundColor Cyan
Write-Host ""

# 1. Aller dans le dossier backend
$backendPath = "C:\Users\EL_HADJI_IBRAHIM\Desktop\FINTRACE_GREEN\backend"
if (!(Test-Path $backendPath)) {
    Write-Host "❌ Dossier backend non trouvé: $backendPath" -ForegroundColor Red
    exit 1
}

Set-Location $backendPath
Write-Host "📁 Dossier backend: $backendPath" -ForegroundColor Gray

# 2. Vérifier si le backend est déjà en cours d'exécution
$existingNode = Get-Process node -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$backendPath*" }
if ($existingNode) {
    Write-Host "⚠️  Un processus Node.js existe déjà (PID: $($existingNode.Id))" -ForegroundColor Yellow
    Write-Host "    Arrêt du processus existant..." -ForegroundColor Yellow
    Stop-Process -Id $existingNode.Id -Force
    Start-Sleep -Seconds 2
}

# 3. Vérifier .env
Write-Host ""
Write-Host "🔍 Vérification de la configuration..." -ForegroundColor Cyan
if (Test-Path ".env") {
    $envContent = Get-Content ".env" -Raw
    
    # Vérifier ADMIN_DEFAULT_PASSWORD
    if ($envContent -match "ADMIN_DEFAULT_PASSWORD=(.+)") {
        $password = $matches[1]
        Write-Host "✅ ADMIN_DEFAULT_PASSWORD configuré: $($password.Substring(0, [Math]::Min(10, $password.Length)))..." -ForegroundColor Green
    } else {
        Write-Host "⚠️  ADMIN_DEFAULT_PASSWORD non trouvé dans .env" -ForegroundColor Yellow
    }
    
    # Vérifier JWT_SECRET
    if ($envContent -match "JWT_SECRET=(.+)") {
        Write-Host "✅ JWT_SECRET configuré" -ForegroundColor Green
    } else {
        Write-Host "⚠️  JWT_SECRET non trouvé dans .env" -ForegroundColor Yellow
    }
    
    # Vérifier Firebase config
    if ($envContent -match "FIREBASE") {
        Write-Host "✅ Configuration Firebase présente" -ForegroundColor Green
    }
} else {
    Write-Host "❌ Fichier .env non trouvé!" -ForegroundColor Red
    Write-Host "   Créez le fichier .env avec les variables requises." -ForegroundColor Yellow
    exit 1
}

# 4. Démarrer le backend
Write-Host ""
Write-Host "🚀 Démarrage du backend..." -ForegroundColor Cyan
Write-Host "   Commande: npm run dev" -ForegroundColor Gray
Write-Host ""
Write-Host "   Le serveur démarrera sur http://localhost:3000" -ForegroundColor Gray
Write-Host "   Appuyez sur Ctrl+C pour arrêter" -ForegroundColor Gray
Write-Host ""
Write-Host "==============================================" -ForegroundColor Cyan

# Démarrer npm run dev
npm run dev

Write-Host ""
Write-Host "Backend arrêté." -ForegroundColor Yellow

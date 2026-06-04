# FinTrace Green - Script de Test E2E Automatisé
# Ce script démarre les services et exécute les tests Puppeteer

param(
    [switch]$Headless = $false,
    [switch]$SkipBuild = $false,
    [int]$Timeout = 300
)

$ErrorActionPreference = "Stop"

# Couleurs
$Green = "`e[32m"
$Red = "`e[31m"
$Yellow = "`e[33m"
$Blue = "`e[34m"
$Reset = "`e[0m"

function Write-Status($message, $color = $Blue) {
    Write-Host "${color}[$(Get-Date -Format 'HH:mm:ss')]${Reset} $message"
}

function Test-Port($port) {
    $result = netstat -ano | findstr ":$port"
    return $null -ne $result
}

function Wait-ForService($url, $maxAttempts = 30) {
    $attempt = 0
    while ($attempt -lt $maxAttempts) {
        try {
            $response = Invoke-WebRequest -Uri $url -TimeoutSec 2 -ErrorAction SilentlyContinue
            if ($response.StatusCode -eq 200) {
                return $true
            }
        } catch {}
        
        $attempt++
        Write-Status "Attente de $url... ($attempt/$maxAttempts)" $Yellow
        Start-Sleep -Seconds 2
    }
    return $false
}

# ============================================
# 1. VÉRIFICATION DES PRÉREQUIS
# ============================================
Write-Status "🧪 FINTRACE GREEN - TESTS E2E" $Green
Write-Status "================================" $Green

# Vérifier Node.js
if (-not (Get-Command node -ErrorAction SilentlyContinue)) {
    Write-Status "❌ Node.js non trouvé. Veuillez l'installer." $Red
    exit 1
}

# Vérifier si puppeteer est installé
if (-not (Test-Path "./node_modules/puppeteer")) {
    Write-Status "📦 Installation de Puppeteer..." $Blue
    npm install puppeteer --save-dev
}

# ============================================
# 2. DÉMARRAGE DU BACKEND
# ============================================
Write-Status "`n🚀 Démarrage du Backend..." $Blue

$backendRunning = Test-Port 3000
if (-not $backendRunning) {
    Set-Location ..\backend
    Start-Process powershell -ArgumentList "-Command", "npm run dev" -WindowStyle Hidden
    Set-Location ..
    
    if (-not (Wait-ForService "http://localhost:3000/api/health" 30)) {
        Write-Status "❌ Backend non démarré" $Red
        exit 1
    }
    Write-Status "✅ Backend démarré sur http://localhost:3000" $Green
} else {
    Write-Status "✅ Backend déjà en cours d'exécution" $Green
}

# ============================================
# 3. DÉMARRAGE DE L'ADMIN PANEL
# ============================================
Write-Status "`n🚀 Démarrage de l'Admin Panel..." $Blue

$adminRunning = Test-Port 5174
if (-not $adminRunning) {
    Set-Location ..\admin-panel
    Start-Process powershell -ArgumentList "-Command", "npm run dev" -WindowStyle Hidden
    Set-Location ..
    
    if (-not (Wait-ForService "http://localhost:5174" 30)) {
        Write-Status "❌ Admin Panel non démarré" $Red
        exit 1
    }
    Write-Status "✅ Admin Panel démarré sur http://localhost:5174" $Green
} else {
    Write-Status "✅ Admin Panel déjà en cours d'exécution" $Green
}

# ============================================
# 4. ATTENTE INITIALISATION
# ============================================
Write-Status "`n⏳ Attente d'initialisation (5s)..." $Yellow
Start-Sleep -Seconds 5

# ============================================
# 5. EXÉCUTION DES TESTS PUPPETEER
# ============================================
Write-Status "`n🎭 Lancement des tests Puppeteer..." $Blue
Write-Status "================================" $Green

try {
    Set-Location ..\tests\e2e
    
    if ($Headless) {
        node puppeteer-test.js --headless
    } else {
        node puppeteer-test.js
    }
    
    $exitCode = $LASTEXITCODE
    
    if ($exitCode -eq 0) {
        Write-Status "`n✅ TOUS LES TESTS RÉUSSIS !" $Green
    } else {
        Write-Status "`n❌ CERTAINS TESTS ONT ÉCHOUÉ" $Red
    }
    
    Set-Location ..\..
} catch {
    Write-Status "`n💥 Erreur lors des tests: $_" $Red
    exit 1
}

# ============================================
# 6. RÉSULTATS
# ============================================
Write-Status "`n📊 Résultats des tests:" $Blue

if (Test-Path "..\test-results\test-report.json") {
    $report = Get-Content "..\test-results\test-report.json" | ConvertFrom-Json
    Write-Status "Tests passés: $($report.passed)" $Green
    Write-Status "Tests échoués: $($report.failed)" $(if ($report.failed -gt 0) { $Red } else { $Green })
}

Write-Status "`n📸 Screenshots disponibles dans: test-results/" $Blue
Get-ChildItem "..\test-results\*.png" -ErrorAction SilentlyContinue | ForEach-Object {
    Write-Status "  - $($_.Name)" $Blue
}

Write-Status "`n✨ Tests terminés !" $Green

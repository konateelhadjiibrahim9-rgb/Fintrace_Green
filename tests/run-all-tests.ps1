# ============================================================
# FinTrace Green - Script de Test Complet
# Lance tous les tests: API, Puppeteer, Intégration
# ============================================================

param(
    [switch]$Headless = $false,
    [switch]$SkipServices = $false,
    [switch]$ApiOnly = $false,
    [int]$Timeout = 300
)

$ErrorActionPreference = "Stop"

# Couleurs
$Green = "`e[32m"
$Red = "`e[31m"
$Yellow = "`e[33m"
$Blue = "`e[34m"
$Cyan = "`e[36m"
$Reset = "`e[0m"

function Write-Header($message) {
    Write-Host "`n$Cyan================================$Reset"
    Write-Host "$Cyan$message$Reset"
    Write-Host "$Cyan================================$Reset"
}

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

function Start-Services() {
    Write-Header "DÉMARRAGE DES SERVICES"
    
    # Vérifier/Démarrer Backend
    $backendRunning = Test-Port 3000
    if (-not $backendRunning) {
        Write-Status "🚀 Démarrage du Backend..." $Blue
        Set-Location ..\backend
        Start-Process powershell -ArgumentList "-Command", "npm run dev" -WindowStyle Hidden
        Set-Location ..\tests
        
        if (-not (Wait-ForService "http://localhost:3000/api/health" 30)) {
            Write-Status "❌ Backend non démarré" $Red
            exit 1
        }
        Write-Status "✅ Backend: http://localhost:3000" $Green
    } else {
        Write-Status "✅ Backend déjà actif" $Green
    }
    
    # Vérifier/Démarrer Admin Panel
    $adminRunning = Test-Port 5174
    if (-not $adminRunning) {
        Write-Status "🚀 Démarrage de l'Admin Panel..." $Blue
        Set-Location ..\admin-panel
        Start-Process powershell -ArgumentList "-Command", "npm run dev" -WindowStyle Hidden
        Set-Location ..\tests
        
        if (-not (Wait-ForService "http://localhost:5174" 30)) {
            Write-Status "❌ Admin Panel non démarré" $Red
            exit 1
        }
        Write-Status "✅ Admin Panel: http://localhost:5174" $Green
    } else {
        Write-Status "✅ Admin Panel déjà actif" $Green
    }
    
    # Attente stabilisation
    Write-Status "⏳ Stabilisation (3s)..." $Yellow
    Start-Sleep -Seconds 3
}

# ============================================================
# MAIN
# ============================================================

Write-Header "🧪 FINTRACE GREEN - TESTS COMPLETS"

# Déterminer le répertoire de travail
$scriptPath = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $scriptPath

# 1. Démarrer les services si nécessaire
if (-not $SkipServices) {
    Start-Services
}

# 2. Installation des dépendances de test
Write-Header "INSTALLATION DÉPENDANCES"

if (-not (Test-Path "./node_modules/puppeteer")) {
    Write-Status "📦 Installation Puppeteer..." $Blue
    npm install puppeteer --save-dev
}

# 3. Exécution des tests
$allResults = @{}

# === TESTS API ===
Write-Header "TESTS API - VALIDATION SOLDES"
Set-Location $scriptPath

Write-Status "🧪 Lancement des tests API..." $Blue
node api\balance-validation.test.js
$allResults['API'] = $LASTEXITCODE

# === TESTS PUPPETEER (sauf si ApiOnly) ===
if (-not $ApiOnly) {
    Write-Header "TESTS E2E - PUPPETEER"
    
    Write-Status "🎭 Lancement des tests Puppeteer..." $Blue
    if ($Headless) {
        node e2e\puppeteer-test.js --headless
    } else {
        node e2e\puppeteer-test.js
    }
    $allResults['Puppeteer'] = $LASTEXITCODE
}

# === TESTS DART/FLUTTER (si dart disponible) ===
if (Get-Command dart -ErrorAction SilentlyContinue) {
    Write-Header "TESTS INTEGRATION FLUTTER"
    
    Write-Status "🎯 Lancement des tests Flutter API..." $Blue
    dart integration\flutter-api-test.dart
    $allResults['Flutter'] = $LASTEXITCODE
} else {
    Write-Status "⚠️ Dart non disponible - Tests Flutter ignorés" $Yellow
    $allResults['Flutter'] = 0
}

# ============================================================
# RAPPORT FINAL
# ============================================================
Write-Header "📊 RAPPORT FINAL"

Write-Status "Résultats par catégorie:" $Blue
foreach ($category in $allResults.Keys) {
    $status = if ($allResults[$category] -eq 0) { "$Green✅ PASS$Reset" } else { "$Red❌ FAIL$Reset" }
    Write-Status "   $category : $status" 
}

$totalFailed = ($allResults.Values | Measure-Object -Sum).Sum

if ($totalFailed -eq 0) {
    Write-Status "`n🎉 TOUS LES TESTS RÉUSSIS !" $Green
} else {
    Write-Status "`n⚠️ $totalFailed catégorie(s) avec échecs" $Yellow
}

# Afficher les rapports générés
Write-Header "📁 FICHIERS GÉNÉRÉS"

$reports = @(
    "..\test-results\test-report.json",
    "..\test-results\balance-validation-report.json"
)

foreach ($report in $reports) {
    if (Test-Path $report) {
        $size = (Get-Item $report).Length
        Write-Status "   ✅ $(Split-Path $report -Leaf) ($size bytes)" $Green
    }
}

$screenshots = Get-ChildItem "..\test-results\*.png" -ErrorAction SilentlyContinue
if ($screenshots) {
    Write-Status "`n📸 Screenshots:" $Blue
    foreach ($ss in $screenshots) {
        Write-Status "   - $($ss.Name)" $Blue
    }
}

Write-Header "✨ TESTS TERMINÉS"

exit $totalFailed

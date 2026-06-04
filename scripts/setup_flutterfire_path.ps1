# Script pour ajouter FlutterFire au PATH Windows
# Exécuter en tant qu'administrateur

Write-Host "🔧 Configuration du PATH pour FlutterFire CLI" -ForegroundColor Green
Write-Host "============================================================"

# Chemin du répertoire Pub Cache bin
$pubCacheBin = "$env:LOCALAPPDATA\Pub\Cache\bin"

# Vérifier si le chemin existe déjà dans le PATH
$currentPath = [Environment]::GetEnvironmentVariable("PATH", "User")

if ($currentPath -like "*$pubCacheBin*") {
    Write-Host "✅ FlutterFire est déjà dans le PATH utilisateur" -ForegroundColor Green
} else {
    Write-Host "📝 Ajout de FlutterFire au PATH utilisateur..." -ForegroundColor Yellow
    
    # Ajouter au PATH utilisateur
    $newPath = $currentPath + ";" + $pubCacheBin
    [Environment]::SetEnvironmentVariable("PATH", $newPath, "User")
    
    Write-Host "✅ FlutterFire ajouté au PATH utilisateur" -ForegroundColor Green
    Write-Host "🔄 Redémarrez PowerShell pour que les changements prennent effet" -ForegroundColor Yellow
}

# Vérifier si flutterfire.bat existe
$flutterfirePath = Join-Path $pubCacheBin "flutterfire.bat"

if (Test-Path $flutterfirePath) {
    Write-Host "✅ Fichier flutterfire.bat trouvé à: $flutterfirePath" -ForegroundColor Green
    
    # Tester la commande
    Write-Host "🧪 Test de la commande flutterfire..." -ForegroundColor Yellow
    try {
        $version = & $flutterfirePath --version 2>$null
        Write-Host "✅ FlutterFire CLI version: $version" -ForegroundColor Green
    } catch {
        Write-Host "⚠️ Impossible d'obtenir la version, mais le fichier existe" -ForegroundColor Yellow
    }
} else {
    Write-Host "❌ Fichier flutterfire.bat non trouvé à: $flutterfirePath" -ForegroundColor Red
    Write-Host "💡 Exécutez: dart pub global activate flutterfire_cli" -ForegroundColor Cyan
}

Write-Host "============================================================"
Write-Host "🎯 Configuration terminée!" -ForegroundColor Green
Write-Host "💡 Prochaines étapes:" -ForegroundColor Cyan
Write-Host "   1. Redémarrez PowerShell" -ForegroundColor White
Write-Host "   2. Testez: flutterfire --version" -ForegroundColor White
Write-Host "   3. Configurez: flutterfire configure" -ForegroundColor White

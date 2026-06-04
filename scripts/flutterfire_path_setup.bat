@echo off
REM Script pour ajouter FlutterFire au PATH Windows
REM Exécuter en tant qu'administrateur

echo 🔧 Configuration du PATH pour FlutterFire CLI
echo ============================================================

REM Chemin du répertoire Pub Cache bin
set "pubCacheBin=%LOCALAPPDATA%\Pub\Cache\bin"

REM Vérifier si flutterfire.bat existe
if exist "%pubCacheBin%\flutterfire.bat" (
    echo ✅ Fichier flutterfire.bat trouvé à: %pubCacheBin%
    
    REM Ajouter au PATH utilisateur
    setx PATH "%PATH%;%pubCacheBin%" >nul 2>&1
    
    echo ✅ FlutterFire ajouté au PATH utilisateur
    echo 🔄 Redémarrez votre terminal pour que les changements prennent effet
) else (
    echo ❌ Fichier flutterfire.bat non trouvé à: %pubCacheBin%
    echo 💡 Exécutez: dart pub global activate flutterfire_cli
)

echo ============================================================
echo 🎯 Configuration terminée!
echo 💡 Prochaines étapes:
echo    1. Redémarrez votre terminal
echo    2. Testez: flutterfire --version
echo    3. Configurez: flutterfire configure
pause

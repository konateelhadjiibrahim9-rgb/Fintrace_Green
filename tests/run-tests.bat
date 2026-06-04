@echo off
chcp 65001 >nul
title FinTrace Green - Tests Automatisés

echo ==========================================
echo  🧪 FINTRACE GREEN - TESTS AUTOMATISÉS
echo ==========================================
echo.

:: Vérifier Node.js
node --version >nul 2>&1
if errorlevel 1 (
    echo ❌ Node.js non trouvé. Veuillez l'installer.
    pause
    exit /b 1
)

echo ✅ Node.js détecté
echo.

:: Aller dans le dossier tests
cd /d "%~dp0"

:: Menu
echo 📋 Choisissez les tests à exécuter:
echo.
echo 1️⃣  Tests API uniquement (rapide)
echo 2️⃣  Tests E2E avec Puppeteer (interface visible)
echo 3️⃣  Tests E2E headless (arrière-plan)
echo 4️⃣  Tous les tests (complet)
echo 5️⃣  Vérifier les services
echo.
set /p choice="Votre choix (1-5): "

if "%choice%"=="1" goto api
if "%choice%"=="2" goto e2e
if "%choice%"=="3" goto headless
if "%choice%"=="4" goto all
if "%choice%"=="5" goto check

echo ❌ Choix invalide
pause
exit /b 1

:api
echo.
echo 🚀 Lancement des tests API...
node api\balance-validation.test.js
goto end

:e2e
echo.
echo 🎭 Lancement des tests E2E (interface visible)...
node e2e\puppeteer-test.js
goto end

:headless
echo.
echo 🎭 Lancement des tests E2E (mode headless)...
node e2e\puppeteer-test.js --headless
goto end

:all
echo.
echo 🚀 Lancement de tous les tests...
powershell -ExecutionPolicy Bypass -File run-all-tests.ps1
goto end

:check
echo.
echo 🔍 Vérification des services...
echo.
echo Backend (port 3000):
netstat -ano | findstr :3000 | findstr LISTENING >nul && echo ✅ Backend actif || echo ❌ Backend inactif
echo.
echo Admin Panel (port 5174):
netstat -ano | findstr :5174 | findstr LISTENING >nul && echo ✅ Admin Panel actif || echo ❌ Admin Panel inactif
echo.
goto end

:end
echo.
echo ==========================================
echo  ✨ Tests terminés !
echo ==========================================
echo.
echo 📁 Rapports disponibles dans: test-results\
echo.
pause

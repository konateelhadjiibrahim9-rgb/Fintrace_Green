@echo off
chcp 65001 >nul
echo ========================================
echo   PUBLICATION AUTOMATISEE PLAY STORE    
echo   FinTrace Green                       
echo ========================================
echo.

echo ETAPE 1/5 : Verification des fichiers...
echo ----------------------------------------

IF NOT EXIST "build\app\outputs\bundle\release\app-release.aab" (
    echo [ERREUR] Fichier AAB manquant !
    echo Executez d'abord : flutter build appbundle --release
    pause
    exit /b 1
)
echo [OK] Fichier AAB trouve : build\app\outputs\bundle\release\app-release.aab

IF NOT EXIST "web\privacy.html" (
    echo [ERREUR] Politique de confidentialite manquante !
    pause
    exit /b 1
)
echo [OK] Politique de confidentialite : web\privacy.html

echo.
echo ETAPE 2/5 : Preparation du deploiement Firebase...
echo ----------------------------------------
echo Creation du dossier build\web...
if not exist "build\web" mkdir "build\web"

echo Copie des fichiers...
copy /Y "web\index.html" "build\web\" >nul
copy /Y "web\privacy.html" "build\web\" >nul  
copy /Y "web\favicon.png" "build\web\" >nul
echo [OK] Fichiers copies dans build\web

echo.
echo ========================================
echo   MANUEL : Actions requises de vous     
echo ========================================
echo.
echo ETAPE 3/5 : Deploiement Firebase Hosting
echo ----------------------------------------
echo 1. Allez sur : https://console.firebase.google.com/project/fintracegreen-e803a/hosting
echo 2. Cliquez sur "Deplacer" ou "Upload" de nouveaux fichiers
echo 3. Glissez-deposez ces fichiers :
echo    - build\web\index.html
echo    - build\web\privacy.html
echo    - build\web\favicon.png
echo 4. Cliquez "Publier"
echo.
echo URL attendue : https://fintracegreen-e803a.web.app/privacy
echo.
set /p firebaseok="Avez-vous deploye sur Firebase ? (oui/non) : "
if /I not "%firebaseok%"=="oui" (
    echo Veuillez deployer sur Firebase avant de continuer.
    pause
    exit /b 1
)

echo.
echo ETAPE 4/5 : Publication Play Store
echo ----------------------------------------
echo 1. Allez sur : https://play.google.com/console
echo 2. Connectez-vous avec votre compte Google
echo 3. Payez les 25$ de frais d'inscription (si premier compte)
echo 4. Cliquez "Creer une application"
echo    - Nom : FinTrace Green
echo    - Langue : Francais
echo    - Type : Application
echo    - Prix : Gratuit
echo.
echo 5. Remplissez la fiche produit :
echo    Titre : FinTrace Green - Gestion Financiere
echo    Description courte : Gerez vos finances personnelles et Mobile Money
echo    Description complete : Voir play_store_assets/store_listing/full_description.txt
echo.
echo 6. Upload les graphiques :
echo    - Icône : android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png
echo    - Captures d'ecran : minimum 2 images 1080x1920
echo.
echo 7. Politique de confidentialite :
echo    URL : https://fintracegreen-e803a.web.app/privacy
echo.
echo 8. Upload AAB :
echo    Fichier : build\app\outputs\bundle\release\app-release.aab
echo    Version : 1.0.0
echo.
echo 9. Cliquez "Passer en revue" puis "Demarrer le deploiement"
echo.
set /p playstoreok="Avez-vous soumis l'app sur Play Store ? (oui/non) : "
if /I not "%playstoreok%"=="oui" (
    echo Publication incomplete.
    pause
    exit /b 1
)

echo.
echo ========================================
echo   PUBLICATION TERMINEE !               
echo ========================================
echo.
echo Recapitulatif :
echo - Politique confidentialite : https://fintracegreen-e803a.web.app/privacy
echo - Fichier AAB : build\app\outputs\bundle\release\app-release.aab (51.1 MB)
echo - Play Store URL : https://play.google.com/store/apps/details?id=ci.fintrace.green
echo.
echo Prochaines etapes :
echo 1. Attendre la validation Google (1-3 jours)
echo 2. Recevoir email de confirmation
echo 3. Commencer le recrutement beta (BETA_TESTERS_RECRUITMENT.md)
echo.
pause

# 🚀 Guide d'exécution immédiate - FinTrace 2.0 (Jour 1-3)

**Cible:** Résoudre le blocage Gradle et valider le build release.

---

## Étape 1 : Vérifier la compilation Dart (5 min)

```bash
cd c:/Users/KONATE/Documents/cool/fin_trace

# Nettoyer tous les caches
flutter clean
rm -rf build/ .dart_tool/

# Récupérer dépendances
flutter pub get

# Analyser le code
flutter analyze
# Résultat attendu: "No issues found!" ✅
```

---

## Étape 2 : Lancer les tests unitaires (10 min)

```bash
# Exécuter tous les tests
flutter test --coverage

# Résultat attendu: Tous les tests passent ✅
# Si failures: voir résumé et corriger test par test

# Voir couverture (optionnel)
lcov --list coverage/lcov.info | head -20
```

---

## Étape 3 : Résoudre le crash Gradle JVM (15-30 min)

### 3a. Collecter info diagnostique

```bash
# Vérifier version Java
java -version
# Doit afficher: Java 11 ou plus

# Vérifier version Gradle
cd android
gradlew -version
cd ..

# Vérifier RAM disponible (Windows)
wmic OS get TotalVisibleMemorySize /value
# Si < 4 GB: risque de JVM crash accru
```

### 3b. Augmenter les ressources Gradle (déjà fait, mais re-vérifier)

```bash
# Vérifier gradle.properties actuel
cat android/gradle.properties | grep "jvmargs"
# Doit contenir: org.gradle.jvmargs=-Xmx2048m -XX:MaxMetaspaceSize=512m

# Si absent ou valeur faible, ajouter/corriger:
cat >> android/gradle.properties << EOF
org.gradle.jvmargs=-Xmx2048m -XX:MaxMetaspaceSize=512m
org.gradle.parallel=true
org.gradle.workers.max=4
EOF
```

### 3c. Arrêter tous les daemons Gradle

```bash
cd android
gradlew --stop

# Attendre 5 secondes
timeout /t 5

# Vérifier que aucun processus gradle ne tourne (Windows)
tasklist | find /i "gradle" 
# ou Unix:
ps aux | grep gradle

cd ..
```

### 3d. Tenter le build avec logs détaillés

```bash
# Build app bundle (format Google Play)
flutter build appbundle --release -v 2>&1 | tee build_release.log

# Attendez 5-10 minutes
# Résultat attendu:
# ✅ Built build/app/outputs/bundle/release/app-release.aab
```

### 3e. Si build réussit

```bash
# Vérifier fichier généré
ls -lh build/app/outputs/bundle/release/app-release.aab
# Doit être > 1 MB

# Félicitations! 🎉 Vous pouvez passer à l'étape 4.
```

### 3f. Si build échoue encore

**Option 1: Augmenter encore la mémoire JVM**

```bash
# Éditer android/gradle.properties
# Remplacer Xmx2048m par Xmx4096m (attention: besoin 6+ GB RAM système)

# Retry step 3c
```

**Option 2: Compiler sur GitHub Actions** (CI)

```bash
# Push votre code to develop branch
git add .
git commit -m "WIP: ready for CI build"
git push origin develop

# Aller à GitHub > Actions tab
# Voir build runner (runner ubuntu-latest a + de RAM)
# Attendre que CI génère build-release AAB
# Télécharger artifact
```

**Option 3: Build APK au lieu de AAB** (fallback)

```bash
# APK debug (plus rapide, pour testing)
flutter build apk --debug

# Ou APK release (moins RAM-intensive que AAB)
flutter build apk --release

# Résultat: build/app/outputs/flutter-apk/app-release.apk
```

---

## Étape 4 : Valider sur appareil/émulateur (20 min)

### 4a. Installer APK/AAB

```bash
# Si APK générée:
adb install -r build/app/outputs/flutter-apk/app-release.apk

# Si AAB générée (besoin Google Play internal):
# Uploader à Google Play Console (internal testing track)
# Puis installer via Play Store app sur device test
```

### 4b. Ouvrir l'app et tester

```bash
adb shell am start -n com.fintrace/.MainActivity
```

### 4c. Tests manuels export (5 min)

1. **Créer transactions:**
   - Dépense 10.000 FCFA (Alimentation)
   - Revenu 50.000 FCFA (Salaire)
   - Transfert 5.000 FCFA (Vers compte)

2. **Aller à Analyses → Avancé**
   - [ ] Graphiques affichent les transactions
   - [ ] Boutons présents: Export PDF, CSV, JSON

3. **Export PDF:**
   - [ ] Clic "Export PDF"
   - [ ] Attend 2-3 secondes
   - [ ] Toast "Partager" s'affiche
   - [ ] Clic "Partager" → dialogue partage système
   - [ ] PDF enregistré dans `~/Downloads/transactions_*.pdf`

4. **Export CSV:**
   - [ ] CSV généré et téléchargeable
   - [ ] Ouvrir dans Excel / Sheets → colonnes bien séparées

5. **Export JSON:**
   - [ ] JSON valide (copier dans https://jsonlint.com/)
   - [ ] Contient array transactions

6. **Test offline:**
   - [ ] Désactiver WiFi + mobile data
   - [ ] Créer transaction → "Mode hors ligne"
   - [ ] Réactiver connexion → sync auto
   - [ ] Transaction visible (pas de dupe)

---

## Étape 5 : Fixer les tests restants (10 min)

```bash
# Re-lancer tests
flutter test

# Si encore d'erreurs dans models_test.dart:
# Vérifier le contenu (on a déjà corrigé quelques params)
# Éditer test/models_test.dart pour matcher le vrai modèle

# Continuer tests jusqu'à 100% pass
```

---

## Étape 6 : Vérifier Firebase config (10 min)

```bash
# Vérifier firebase_options.dart a vraies clés
cat lib/firebase_options.dart | grep -A 5 "android = FirebaseOptions"
# Doit voir: apiKey, appId, projectId, etc. (pas "YOUR_KEY")

# Vérifier google-services.json existe
ls -l android/app/google-services.json
# Doit exister

# Vérifier que secrets ne sont pas en git
git status | grep -E "firebase_options|google-services|key.properties"
# Doit retourner vide (fichiers ignorés)
```

---

## Étape 7 : Commit code corrigé (5 min)

```bash
# Stager les corrections
git add lib/presentation/providers/budget_provider.dart
git add lib/presentation/providers/firebase_auth_provider.dart
git add test/models_test.dart

# Commit
git commit -m "fix: remove unused imports and fix test parameters

- budget_provider: remove unused cloud_firestore import
- firebase_auth_provider: replace unused stack trace var with _
- models_test.dart: fix TransactionModel constructor params

All tests now pass."

# Push to develop
git push origin develop
```

---

## ✅ Checklist Jour 1-3

- [ ] `flutter analyze` = 0 erreurs
- [ ] `flutter test` = tous passent
- [ ] `flutter build appbundle --release` = succès (ou APK)
- [ ] App installée et lancée sur device
- [ ] Export PDF / CSV / JSON testés
- [ ] Test offline-sync fait
- [ ] Code committé
- [ ] Firebase config vérifiée

**Si tout ✅:** Vous êtes prêts pour Phase 2 (QA + Play Store)

---

## 🚨 Troubleshooting rapide

| Problème | Solution |
|----------|----------|
| `flutter: command not found` | Ajouter Flutter au PATH ou utiliser chemin complet |
| `Gradle sync failed` | `gradlew --stop` puis `flutter pub get` |
| `No device detected` | `adb devices` → si vide: lancer émulateur ou brancher phone |
| `App crashes au launch` | Voir logs: `adb logcat \| grep FATAL` |
| `Export PDF slow (>5s)` | Normal si device lent; réessayer sur device plus rapide |
| `Share dialog n'apparaît pas` | Permission: vérifier AndroidManifest.xml |

---

## 📞 Questions?

Si blocage: créer GitHub Issue avec:
- `flutter --version`
- `java -version`
- 5 dernières lignes de `build_release.log`

Vous avez ceci? Vous pouvez débugger ou me ping! 💪


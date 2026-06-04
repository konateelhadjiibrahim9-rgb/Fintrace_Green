# 🎯 Plan de clôture et déploiement FinTrace 2.0

**Date d'établissement:** 5 Février 2026  
**Date prévue de release:** 19 Février 2026  
**Version:** 2.0.0

---

## 📌 Vue d'ensemble

Ce document consolide les 14 tâches restantes en un plan exécutif de **2 semaines** pour fermer le projet et mettre en release FinTrace 2.0 sur Play Store.

### Code Source Actuel
- **État Dart (lib/):** Sans erreurs de compilation ✅
- **État Tests:** Corrections appliquées, prêt pour `flutter test` ✅
- **État Build Android:** Bloqué sur crash Gradle JVM (item #2 critère)
- **État Firebase:** Config partiellement faite, besoin de valider production
- **État Exports:** Implémenté (PDF/CSV/JSON + share_plus)

---

## 🚨 Blocage critique (Jour 1-2)

### ⚡ [IMMÉDIAT] Résoudre crash Gradle / JVM (TODO #2)

**Symptôme:** `flutter build appbundle --release` crash avec JVM errors (hs_err_pid*.log)  
**Actions:**

1. **Collecte logs hs_err:**
   ```bash
   # Retrouver les derniers fichiers hs_err sur le système
   ls -lart ~/hs_err_pid*.log | tail -1
   # Ou Windows:
   dir %TEMP%\hs_err_pid*.log
   ```

2. **Augmenter JVM heap** (déjà fait dans gradle.properties):
   ```properties
   org.gradle.jvmargs=-Xmx2048m -XX:MaxMetaspaceSize=512m
   ```

3. **Exécuter Gradle reset:**
   ```bash
   cd android
   gradlew --stop
   cd ..
   flutter clean
   rm -rf build/ .dart_tool/
   flutter pub get
   ```

4. **Retry build avec logs:**
   ```bash
   flutter build appbundle --release -v 2>&1 | tee build.log
   ```

5. **Si échoue encore:**
   - Vérifier JDK version: `java -version` (doit être 11+)
   - Augmenter encore: `-Xmx4096m` (demander 4GB RAM système)
   - Alternative: build sur machine avec plus de RAM ou utiliser CI (GitHub Actions)

**Critère de succès:** `app-release.aab` généré et listé dans `build/app/outputs/bundle/release/`

---

## 🎯 Phase 1 : Validation locale & tests (Jour 1-4)

### TODO #3: Valider exports sur appareil

**Objectif:** Tester PDF/CSV/JSON export + share_plus end-to-end sur Android.

```bash
# Mettre en cache les outputs du build debug
flutter build apk --debug

# Installer et lancer sur émulateur / device
adb install -r build/app/outputs/flutter-apk/app-debug.apk
adb shell am start -n com.fintrace/.MainActivity
```

**Tests manuels:**
1. ✅ Créer 3-5 transactions (income, expense, transfer)
2. ✅ Aller à l'écran Analyses → onglet Avancé
3. ✅ Tester **Export PDF** → vérifier fichier dans Downloads
4. ✅ Tester **Partager PDF** → Google Drive / Email / Whatsapp
5. ✅ Tester **Export CSV** → ouvrir dans Excel / Sheets
6. ✅ Tester **Export JSON** → JSON valide (https://jsonlint.com/)
7. ✅ Offline: Désactiver WiFi/Mobile → créer transaction → réactiver → vérifier sync

**Documenter bugs** dans Google Sheet ou GitHub Issues.

---

### TODO #4: Faire passer les tests unitaires

```bash
flutter test --coverage
```

**Actions:**
- [ ] Exécuter localement et résoudre tous les failures
- [ ] Corriger `models_test.dart` (déjà commencé)
- [ ] Corriger `validator_test.dart`
- [ ] Ajouter couverture pour export functions (ExportService)
- [ ] Vérifier coverage > 70% pour code critique (models, validators, repositories)

```bash
# Générer rapport coverage lisible
lcov --list coverage/lcov.info | head -20
```

**Critère:** Tous les tests passent localement (`flutter test` exit code 0)

---

## 🔒 Phase 2 : Sécurité & config production (Jour 3-5)

### TODO #5: Finaliser Firebase production config

**Vérifier et verrouiller:**

1. **firebase_options.dart** — actualiser avec vraies clés:
   ```bash
   # Depuis Firebase Console (Paramètres > Clés)
   # Copier apiKey, appId, messagingSenderId, projectId, storageBucket
   ```

2. **google-services.json** — à jour:
   - [ ] Placé dans `android/app/google-services.json`
   - [ ] En .gitignore pour ne pas committer accidentellement
   - [ ] Signé avec bon package name (`com.fintrace`)

3. **Firestore Rules** — sécuriser:
   ```bash
   # Lire firestore.rules
   cat firestore.rules
   ```
   - [ ] Vérifier que `match /users/{uid}/transactions` requiert `request.auth.uid == uid`
   - [ ] Pas d'accès public (remove test mode)

4. **Auth providers** — vérifier Firebase Console:
   - [ ] Email/Password activé ✅
   - [ ] Google Sign-In configuré (optionnel mais recommandé)
   - [ ] Verify Email activé ✅
   - [ ] Password reset enabled ✅

5. **Secrets exclus de VCS:**
   ```bash
   cat .gitignore | grep -E "firebase_options|google-services|key.properties|.env"
   # Doit contenir ces fichiers
   ```

**Documenter dans** `FIREBASE_SETUP.md` comment reproduire la config.

---

### TODO #6: Créer keystore Android & signer

**Générer clé de signature (une seule fois):**

```bash
# Sur machine locale (ne pas committer le .jks!)
keytool -genkey -v \
  -keystore ~/fin_trace_release.jks \
  -keyalg RSA \
  -keysize 2048 \
  -validity 10000 \
  -alias fin_trace_key \
  -dname "CN=KONATE EL HADJI IBRAHIM, OU=FinTrace, O=Personal, C=CI"
# Mot de passe requis : [NOTER SECRÈTEMENT]
```

**Préparer pour CI (GitHub Actions):**

```bash
# Encoder le .jks en base64
base64 -w 0 ~/fin_trace_release.jks > keystore_base64.txt

# Copier la chaîne dans GitHub Secrets:
# 1. Repo > Settings > Secrets and variables > Actions
# 2. Créer:
#    - ANDROID_KEYSTORE_BASE64 = [contenu de keystore_base64.txt]
#    - ANDROID_STORE_PASSWORD = [mot de passe store]
#    - ANDROID_KEY_PASSWORD = [mot de passe clé]
```

**Tester signé localement:**

```bash
# Créer android/key.properties (local, ne pas committer)
cat > android/key.properties << EOF
storePassword=MON_PASSWORD
keyPassword=MON_PASSWORD
keyAlias=fin_trace_key
storeFile=$(pwd)/android/key.jks
EOF

# Build release signed
flutter build appbundle --release
```

**Vérifier APK signé:**
```bash
jarsigner -verify -verbose build/app/outputs/flutter-apk/app-release.apk
```

---

## 🔄 Phase 3 : CI/CD & Automatisation (Jour 4-6)

### TODO #7: CI/CD pipeline (GitHub Actions)

**Fichier créé:** `.github/workflows/ci_cd.yml`

**Jobs inclus:**
- ✅ Analyse statique (flutter analyze)
- ✅ Tests unitaires (flutter test + coverage)
- ✅ Build debug APK
- ✅ Build release AAB (signé via secrets)
- ✅ Deploy à Play Store (internal track)
- ✅ Security scan (secrets, vulnérabilités)

**Activer dans GitHub:**

1. Push du `.github/workflows/ci_cd.yml`
2. Aller à Actions tab dans GitHub
3. Vérifier que workflow détecté
4. Ajouter secrets (ANDROID_KEYSTORE_BASE64, ANDROID_STORE_PASSWORD, etc.)

**Lancer manuellement:**
```bash
git add .github/workflows/ci_cd.yml
git commit -m "CI: Add GitHub Actions pipeline for builds & tests"
git push origin develop
```

**Critère:** Workflow exécute sans erreur et génère artifacts.

---

## 📊 Phase 4 : QA & Monitoring (Jour 5-10)

### TODO #8: QA Checklist & Testing

**Livrable:** `QA_CHECKLIST_FR.md` (créé ✅)

**Plan:**
- Week 1: QA basique (auth, transactions, exports)
- Week 2: Régression + performance + edge cases

**Ressources:**
- 1 QA tester (ou self-test si une personne)
- Device/Émulateur Android (+iOS si budget)
- Spreadsheet pour tracker bugs

**Évolution bugs:**
- Bug critique (crash, perte data) → fix immédiat
- Bug mineur (typo, UI) → backlog v2.1

---

### TODO #10: Monitoring & Crash Reporting

**Intégrer Crashlytics (déjà dans pubspec.yaml:**

1. **Activer Crashlytics dans Firebase Console:**
   ```
   Firebase > Crashlytics > Activer (s'il existe un projet)
   ```

2. **Code**: Crashlytics est déjà intégré via `firebase_core`, pas de changement nécessaire.

3. **Test crash fictif** (optionnel avant production):
   ```dart
   // Ajouter dans dev screen
   ElevatedButton(
     onPressed: () => FirebaseCrashlytics.instance.crash(),
     child: Text('Test Crash'),
   )
   ```

4. **Analytics** (Google Analytics):
   - Activé automatiquement si Firebase Analytics ajouté dans `main.dart`
   - Remontées: screen_view, user_engagement, crash events

---

## 🚀 Phase 5 : Préparation Play Store (Jour 8-12)

### TODO #9: Play Store Listing & Compliance

**Préparation:**

1. **Créer compte Play Console:**
   - [ ] Google Play Developer account ($25 fee)
   - Accès: https://play.google.com/console

2. **Assets & Métadonnées:**
   - [ ] Screenshots (2-5 par orientation)
   - [ ] Icon (512x512 PNG)
   - [ ] Feature graphic (1024x500 PNG)
   - [ ] Description courte (80 chars)
   - [ ] Description longue (4000 chars en français)
   - [ ] Catégorie: Finances
   - [ ] Note de contenu: Finance

3. **Conformité & Legal:**
   - [ ] Politique de confidentialité (créer si absent)
   - [ ] Conditions d'utilisation
   - [ ] Content rating questionnaire (IARC)
   - [ ] Pays de distribution (cocher Côte d'Ivoire + régions prioritaires)

4. **Tester sur Play Console (Internal Testing):**
   - [ ] Uploader AAB en track "Internal"
   - [ ] Inviter testeurs internes (emails)
   - [ ] Tester depuis Play Store app en interne
   - [ ] 24-48h pour review Google

**Template Privacy Policy:**
```
FinTrace collecte :
- Email + password (authentification)
- Transactions financières (Firestore)
- Device ID (analytics)
- Crash logs (Crashlytics)

Données NON partagées à tiers.
Données stockées en EU (Firestore default).
Utilisateur peut supprimer son compte = suppression données.
```

---

### TODO #11: Performance & Accessibility Audit

**Performance:**
```bash
# Profile build
flutter build apk --profile

# Tester sur appareil pendant 30 min
# Vérifier: Memory < 200MB stable, CPU < 50% idle
```

**Accessibility (WCAG AA):**
- [ ] Tous les boutons > 48x48 dp
- [ ] Contraste texte ≥ 4.5:1 (AA)
- [ ] Labels sur icônes (semantics)
- [ ] Navigation clavier complète

```bash
# Auditer contraste dans Material 3
# Color.fromARGB(255, r, g, b) doit passer https://webaim.org/resources/contrastchecker/
```

---

## 📚 Phase 6 : Documentation & Handoff (Jour 10-12)

### TODO #12: Documentation finalisée

**Fichiers à mettre à jour:**

1. **README.md** — Vue d'ensemble pour users:
   - Features principales
   - Lien Play Store
   - Support contact

2. **GETTING_STARTED.md** — Déjà fait ✅

3. **DEPLOYMENT_GUIDE.md** — Déjà existant, vérifier à jour

4. **Release Notes (v2.0.0):**
   ```markdown
   # FinTrace 2.0.0 - 19 Février 2026

   ## Nouvelles fonctionnalités
   - Analyses et rapports fusionnés
   - Export PDF/CSV/JSON + partage
   - Mode sombre
   - Authentification Firebase

   ## Corrections
   - Freeze UI lors de scroll (perf)
   - Logout ne vidait pas cache

   ## Support
   - Email: support@fintrace.ci
   - Chat: Whatsapp
   ```

5. **Runbook** (pour support):
   - Redémarrer après crash
   - Réinitialiser cache
   - Supprimer & réinstaller

---

### TODO #13: Localization & Translations

**Vérifier:**
```bash
# Auditer chaînes hardcoded
grep -r '"[A-Z][a-z].*"' lib/ --include="*.dart" | head -20
```

**Strings existants:**
- Doivent être dans `lib/core/constants/app_strings.dart`
- Vérifier zéro hardcodes visibles à l'utilisateur

**Traductions futures (v2.1):**
- Français (par défaut) ✅
- Anglais
- Autres langues locales

---

## 🎬 Phase 7 : Lancement (Jour 13-14)

### TODO #14: Stratégie de rollout final

**Calendrier:**

| Date | Phase | Actions |
|------|-------|---------|
| Jour 13 | Beta interne | Uploader Play Store (Internal track) |
| Jour 13-14 | QA Final 2h | Play test app + crash testing |
| Jour 14 | Production Ready | Approuver pour Staged rollout |
| Jour 14 | Release | Push à 25% utilisateurs jour 1 |
| Jour 14+1 | Monitor | Vérifier Crashlytics, analytics |
| Jour 14+3 | 100% Rollout | Si stabilité OK |

**Rollout Strategy:**
1. **0% → 25%** (Day 1): Monitor crashes 24h
2. **25% → 50%** (Day 2): Si stable, continuer
3. **50% → 100%** (Day 3-7): Rollout progressif
4. **100%** (Day 7+): Release largement disponible

**Critères d'arrêt rollout:**
- Crash rate > 1% → pause + investigate
- Nouvelle issue critique → pause + fix + retest

**Communication utilisateurs:**
- Announcement: "FinTrace 2.0 disponible! Interface améliorée, exports PDF"
- Changelog visible dans Play Store

---

## ✅ Checklist finale (Before Release)

### Code & Build
- [ ] `flutter analyze` = 0 erreurs
- [ ] `flutter test` = all pass
- [ ] `flutter build appbundle --release` = success
- [ ] AAB size < 50 MB
- [ ] APK (split) < 30 MB per arch

### Sécurité
- [ ] Secrets hors VCS (.gitignore)
- [ ] Firebase security rules en place
- [ ] JWT tokens handled securely
- [ ] Pas de API keys hardcoded

### QA
- [ ] Auth flow: signup/login/logout ✅
- [ ] Transactions CRUD ✅
- [ ] Exports (PDF/CSV/JSON) ✅
- [ ] Share function ✅
- [ ] Analytics screens ✅
- [ ] Offline mode ✅
- [ ] Performance: launch < 3s ✅
- [ ] Crash testing: 0 unhandled crashes ✅

### Play Store
- [ ] Listing complete (description, screenshots, icon)
- [ ] Privacy policy linked
- [ ] Content rating submitted
- [ ] Tested in Internal track

### Post-Launch
- [ ] Crashlytics configured & monitored
- [ ] Analytics enabled
- [ ] Support email monitored
- [ ] Rollout schedule confirmed

---

## 📞 Escalation & Support

**Pendant release:**
- **Critical bugs**: Slack #urgent → 2h response
- **Crash spike**: Pause rollout + hotfix
- **User feedback**: Collect dans sheet, prioritize pour v2.1

**Après release:**
- Week 1: Daily monitoring Crashlytics
- Week 2-4: Weekly reports, QA improvements

---

## 🎉 Fin du projet

Une fois release stable (0 crashes 1 week), clôturer:
- [ ] Documenter issues restantes pour v2.1
- [ ] Archiver branches temporaires
- [ ] Célébrer! 🎊


# ⚡ Quick Start - FinTrace 2.0 Testing

**Temps estimé:** 5 minutes pour setup + 15 minutes pour testing basique

---

## 🚀 5 Minutes Setup

### 1. Préparer l'Environnement
```bash
cd ~/Documents/cool/fin_trace

# Nettoyer les builds précédentes
flutter clean

# Installer les dépendances
flutter pub get
```

### 2. Lancer l'App
```bash
# Sur émulateur/device (défaut)
flutter run

# Ou spécifier une plateforme
flutter run -d chrome      # Web
flutter run -d windows     # Windows
flutter run -d macos       # macOS
flutter run -d linux       # Linux
```

### 3. Attendre le Démarrage
```
Launching lib/main.dart on [device]...
✓ Build successful!
Syncing files to device [device]...
```

**L'app est prête!** ✅

---

## 🎯 15 Minutes Quick Test

### Test 1: Navigation Basique (3 min)
```
1. 👀 Regarder l'écran d'accueil (Dashboard)
   - Vérifier que la balance s'affiche
   - Vérifier que les transactions récentes s'affichent

2. 👆 Cliquer sur chaque onglet bottom navigation:
   ① Accueil        → Dashboard
   ② Transactions   → Liste des transactions
   ③ Budget         → Budget manager
   ④ Comptes        → NOUVEAU ✨ (Comptes multiples)
   ⑤ Épargne        → NOUVEAU ✨ (Objectifs)
   ⑥ Factures       → NOUVEAU ✨ (Invoices)
   ⑦ Rapports       → NOUVEAU ✨ (Advanced reports)
   ⑧ Analytics      → Analytics
   ⑨ Profil         → Profile

   ✅ Chaque onglet affiche le bon écran
```

### Test 2: Nouvelle Feature - Comptes (3 min)
```
1. 👆 Cliquer sur onglet "Comptes" (4ème onglet)
   → Doit afficher AccountsScreen

2. 🔘 Cliquer sur bouton "+" (FAB)
   → Dialog de création de compte

3. ✍️ Remplir le formulaire:
   - Nom: "Mon compte"
   - Type: CHECKING
   - Solde: 500000
   - Devise: XOF
   
4. ✅ Cliquer "Créer"
   → Compte apparaît dans la liste

5. 📊 Aller à Accueil (onglet 1)
   → Card "Comptes" affiche "1 compte(s)"
```

### Test 3: Nouvelle Feature - Épargne (3 min)
```
1. 👆 Cliquer sur onglet "Épargne" (5ème onglet)
   → Doit afficher SavingsGoalsScreen

2. 🔘 Cliquer sur bouton "+"
   → Dialog de création d'objectif

3. ✍️ Remplir le formulaire:
   - Nom: "Voyage"
   - Cible: 1000000
   - Actuellement: 200000
   - Deadline: 31/12/2026
   
4. ✅ Cliquer "Créer"
   → Objectif apparaît avec progress 20%

5. 📊 Aller à Accueil
   → Card "Épargne" affiche "1 objectif(s)"
```

### Test 4: Nouvelle Feature - Factures (3 min)
```
1. 👆 Cliquer sur onglet "Factures" (6ème onglet)
   → Doit afficher InvoicesScreen

2. 🔘 Cliquer sur bouton "+"
   → Dialog de création de facture

3. ✍️ Remplir le formulaire:
   - Titre: "Électricité"
   - Montant: 50000
   - Catégorie: "Électricité"
   - Date: 01/02/2026
   
4. ✅ Cliquer "Créer"
   → Facture apparaît en PENDING

5. 📊 Aller à Accueil
   → Card "Factures" affiche "1 en attente"
```

### Test 5: Dark Mode (2 min)
```
1. 👆 Cliquer sur onglet "Profil" (9ème onglet)
   → Doit afficher ProfileScreen

2. 🌙 Chercher toggle "Dark mode" ou paramètres thème
   → Activer dark mode
   → Toute l'app devient sombre ✅

3. 🌙 Désactiver
   → Toute l'app redevient claire ✅

4. 🔄 Redémarrer l'app
   → Le thème devrait être sauvegardé ✅
```

---

## ✅ Success Criteria

Si tous ces points sont verts ✅, l'intégration est réussie:

- [x] Navigation bottom bar affiche 9 onglets
- [x] Onglet Comptes (4) fonctionne
- [x] Onglet Épargne (5) fonctionne
- [x] Onglet Factures (6) fonctionne
- [x] Onglet Rapports (7) fonctionne
- [x] Dashboard affiche 3 cards de résumé
- [x] Cards sont cliquables et naviguent
- [x] Dark mode fonctionne
- [x] Pas de crash ou erreur rouge

---

## 🐛 Troubleshooting Rapide

### Erreur: "Undefined name"
```bash
# Solution: Vérifier que pubspec.yaml et imports sont OK
flutter pub get
flutter clean
flutter pub get
flutter run
```

### App Crashe au Démarrage
```bash
# Solution: Vérifier Firebase
# Firebase doit être configuré (voir FIREBASE_SETUP.md)
# Si pas de compte test: créer un compte test sur Firebase Console
```

### Dark Mode ne Change Pas
```bash
# Solution: Vérifier que SharedPreferences est installé
flutter pub get

# Puis tester à nouveau
flutter run
```

### Navigation ne Marche Pas
```bash
# Solution: Hot reload ne suffit pas, faire hot restart
r  # Hot reload
R  # Hot restart (plus lent)
```

---

## 📝 Résumé des 4 Nouvelles Features

### Feature 1: Comptes Multiples ✅
- Créer plusieurs comptes (Courant, Épargne, Investissement)
- Marquer un compte comme défaut
- Voir la balance totale

### Feature 2: Épargne Personnelle ✅
- Créer des objectifs d'épargne
- Ajouter de l'argent progressivement
- Voir la progress bar (0-100%)

### Feature 3: Gestion des Factures ✅
- Créer des factures à venir
- Marquer comme payées
- Voir les factures en retard

### Feature 4: Dark Mode ✅
- Basculer entre clair/sombre
- Thème sauvegardé automatiquement
- S'applique à toute l'app

---

## 🎓 Fichiers à Consulter

### Si vous voulez comprendre le code:
- [INTEGRATION_GUIDE_2_0.md](INTEGRATION_GUIDE_2_0.md) - Détails techniques
- [lib/presentation/screens/accounts/accounts_screen.dart](lib/presentation/screens/accounts/accounts_screen.dart) - Comptes
- [lib/presentation/screens/savings/savings_goals_screen.dart](lib/presentation/screens/savings/savings_goals_screen.dart) - Épargne
- [lib/presentation/screens/invoices/invoices_screen.dart](lib/presentation/screens/invoices/invoices_screen.dart) - Factures

### Si vous trouvez un bug:
1. Voir [TESTING_GUIDE.md](TESTING_GUIDE.md) pour les étapes reproduire le bug
2. Noter les détails: device, étapes, résultat attendu vs actuel
3. Signaler avec logs

---

## 🚀 Prochaines Étapes

**Après ce quick test:**

1. **Si tout fonctionne:** ✅
   → Allez au [TESTING_GUIDE.md](TESTING_GUIDE.md) pour tester complètement
   → Préparer le déploiement avec [DEPLOYMENT_GUIDE.md](DEPLOYMENT_GUIDE.md)

2. **Si erreur trouvée:** 🐛
   → Voir [INTEGRATION_GUIDE_2_0.md](INTEGRATION_GUIDE_2_0.md) pour dépanner
   → Ou [FIREBASE_SETUP.md](FIREBASE_SETUP.md) si c'est un problème Firebase

---

**Durée totale:** ~20 minutes ⏱️  
**Niveau de difficulté:** ⭐⭐☆ (Facile)  
**Résultat:** Vérification rapide de l'intégration ✅

---

Bonne chance! 🍀

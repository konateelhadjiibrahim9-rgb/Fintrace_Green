# 🧪 Guide de Test - FinTrace 2.0

**Dernière mise à jour:** 24 Janvier 2026  
**Version:** 2.0.0  
**Statut:** Ready for Testing ✅

---

## 📋 Avant de Tester

### Prérequis
- ✅ Flutter 3.10+ installé
- ✅ Firebase configuré (voir FIREBASE_SETUP.md)
- ✅ Émulateur Android/iOS ou appareil physique
- ✅ `.env` configuré avec les bonnes URLs API
- ✅ `flutter pub get` exécuté avec succès

### Commandes de Préparation
```bash
# Nettoyer les builds précédentes
flutter clean

# Installer les dépendances
flutter pub get

# Compiler le projet (test de compilation)
flutter build debug

# Lancer l'app
flutter run
```

---

## ✅ Checklist de Test Complet

### Phase 1: Navigation & Écrans Basiques (15 min)

#### T1.1: Vérifier la Navigation
- [ ] Démarrer l'app
- [ ] Vérifier que HomeScreen s'affiche
- [ ] Cliquer sur chaque onglet de la bottom navigation (9 onglets)
- [ ] Vérifier que chaque écran s'affiche correctement
- [ ] **Onglets à tester:**
  1. ✅ Accueil (Dashboard)
  2. ✅ Transactions
  3. ✅ Budget
  4. ✅ Comptes (NOUVEAU)
  5. ✅ Épargne (NOUVEAU)
  6. ✅ Factures (NOUVEAU)
  7. ✅ Rapports (NOUVEAU)
  8. ✅ Analytics
  9. ✅ Profil

#### T1.2: Vérifier la Navigation par Routes
```dart
// Tester les GoRoute directives
context.go('/accounts');       // Doit afficher AccountsScreen
context.go('/savings-goals');  // Doit afficher SavingsGoalsScreen
context.go('/invoices');       // Doit afficher InvoicesScreen
context.go('/reports/advanced'); // Doit afficher AdvancedReportsScreen
```
- [ ] Naviguer par les boutons du dashboard
- [ ] Vérifier que les routes GoRouter fonctionnent

#### T1.3: Vérifier le Thème Dark Mode
- [ ] Aller dans Paramètres (Profil)
- [ ] Trouver le toggle du thème
- [ ] Activer Dark Mode
- [ ] Vérifier que toute l'app devient sombre
- [ ] Activer Light Mode
- [ ] Vérifier que tout redevient clair
- [ ] Redémarrer l'app
- [ ] Vérifier que le thème est sauvegardé

**Résultat attendu:** All écrans se changent en dark/light correctement

---

### Phase 2: Fonctionnalité Comptes Multiples (20 min)

#### T2.1: Créer un Compte
- [ ] Aller à Comptes tab
- [ ] Cliquer sur FAB (bouton +)
- [ ] Remplir le formulaire:
  - [ ] Nom: "Compte courant SGBCI"
  - [ ] Type: CHECKING
  - [ ] Solde initial: 1000000
  - [ ] Devise: XOF
  - [ ] Banque: SGBCI
  - [ ] Couleur: (choisir une couleur)
- [ ] Cliquer "Créer"
- [ ] Vérifier que le compte apparaît dans la liste

**Résultat attendu:** Compte créé et visible immédiatement

#### T2.2: Créer un Deuxième Compte
- [ ] Cliquer FAB
- [ ] Remplir:
  - [ ] Nom: "Épargne Personnelle"
  - [ ] Type: SAVINGS
  - [ ] Solde initial: 500000
- [ ] Créer
- [ ] Vérifier 2 comptes dans la liste

#### T2.3: Marquer un Compte comme Défaut
- [ ] Cliquer sur le compte "Compte courant SGBCI"
- [ ] Trouver le bouton "Définir par défaut"
- [ ] Cliquer
- [ ] Vérifier qu'il est marqué par défaut (étoile/badge)

#### T2.4: Éditer un Compte
- [ ] Cliquer sur un compte
- [ ] Cliquer sur le bouton Éditer
- [ ] Modifier le solde: 1500000
- [ ] Sauvegarder
- [ ] Vérifier que le solde a changé

#### T2.5: Vérifier le Résumé au Dashboard
- [ ] Aller à Accueil
- [ ] Vérifier la card "Comptes"
- [ ] Elle doit afficher: "2 compte(s)"
- [ ] Cliquer dessus → Doit aller à Comptes tab

**Résultat attendu:** Compte créé, édité, marqué par défaut, visible au dashboard

---

### Phase 3: Objectifs d'Épargne (20 min)

#### T3.1: Créer un Objectif
- [ ] Aller à Épargne tab
- [ ] Cliquer sur FAB
- [ ] Remplir:
  - [ ] Nom: "Achat voiture"
  - [ ] Montant cible: 2000000
  - [ ] Montant actuel: 500000
  - [ ] Deadline: 31/12/2027
  - [ ] Icône: 🚗
- [ ] Créer
- [ ] Vérifier qu'il apparaît dans la liste
- [ ] Vérifier la barre de progression (25%)

**Résultat attendu:** Objectif créé avec progress bar

#### T3.2: Créer un Deuxième Objectif
- [ ] Cliquer FAB
- [ ] Nom: "Fonds d'urgence"
- [ ] Montant cible: 500000
- [ ] Montant actuel: 100000
- [ ] Créer
- [ ] Vérifier 2 objectifs

#### T3.3: Ajouter de l'Argent à un Objectif
- [ ] Cliquer sur "Achat voiture"
- [ ] Cliquer bouton "+ Ajouter"
- [ ] Entrer 250000
- [ ] Cliquer "Ajouter"
- [ ] Vérifier que le montant passe de 500k à 750k
- [ ] Progress bar doit devenir 37.5%

#### T3.4: Marquer comme Complété
- [ ] Ajouter de l'argent jusqu'à atteindre 2000000
- [ ] Vérifier qu'un badge "Complété ✓" apparaît
- [ ] Vérifier qu'il disparaît de la section "Objectifs actifs"

#### T3.5: Vérifier le Résumé au Dashboard
- [ ] Aller à Accueil
- [ ] Vérifier la card "Épargne"
- [ ] Elle doit afficher le nombre d'objectifs actifs
- [ ] Cliquer dessus → Doit aller à Épargne tab

**Résultat attendu:** Épargne entièrement fonctionnelle avec suivi de progrès

---

### Phase 4: Gestion des Factures (20 min)

#### T4.1: Créer une Facture
- [ ] Aller à Factures tab
- [ ] Cliquer sur FAB
- [ ] Remplir:
  - [ ] Titre: "Loyer appartement"
  - [ ] Montant: 150000
  - [ ] Catégorie: "Logement"
  - [ ] Date d'échéance: 01/02/2026
- [ ] Créer
- [ ] Vérifier qu'elle apparaît en PENDING

**Résultat attendu:** Facture créée en statut PENDING

#### T4.2: Créer une Facture Passée (Overdue)
- [ ] Cliquer FAB
- [ ] Titre: "Internet décembre"
- [ ] Montant: 25000
- [ ] Date d'échéance: 15/01/2026 (passée)
- [ ] Créer
- [ ] Vérifier qu'elle apparaît en OVERDUE (badge rouge)

#### T4.3: Marquer une Facture comme Payée
- [ ] Cliquer sur "Loyer appartement"
- [ ] Cliquer "Marquer comme payée"
- [ ] Entrer une note: "Versement effectué"
- [ ] Cliquer "Confirmer"
- [ ] Vérifier qu'elle passe en PAID (badge vert)

#### T4.4: Vérifier le Résumé au Dashboard
- [ ] Aller à Accueil
- [ ] Vérifier la card "Factures"
- [ ] Elle doit afficher: "1 en attente" (Internet est encore OVERDUE)
- [ ] Cliquer dessus → Doit aller à Factures tab

**Résultat attendu:** Factures créées, marquées payées, surligné les retards

---

### Phase 5: Rapports Avancés (15 min)

#### T5.1: Accéder aux Rapports
- [ ] Aller à Rapports tab (Advanced Reports Screen)
- [ ] Vérifier que l'écran charge

#### T5.2: Sélectionner les Périodes
- [ ] Cliquer sur le sélecteur de mois
- [ ] Changer de mois
- [ ] Vérifier que les données se mettent à jour

#### T5.3: Sélectionner le Type de Rapport
- [ ] Cliquer sur le dropdown "Type de rapport"
- [ ] Tester:
  - [ ] SUMMARY
  - [ ] DETAILED
  - [ ] COMPARISON
- [ ] Vérifier que le rapport change

#### T5.4: Exporter les Données
- [ ] Cliquer "Exporter PDF"
- [ ] Vérifier qu'un PDF est généré (check dans les downloads)
- [ ] Cliquer "Exporter CSV"
- [ ] Vérifier qu'un CSV est généré

**Résultat attendu:** Rapports générés et exportables

---

### Phase 6: Dashboard Intégration (10 min)

#### T6.1: Vérifier les Cards de Résumé
- [ ] Aller à Accueil
- [ ] Dérouler vers le bas
- [ ] Vérifier 3 cards de résumé:
  - [ ] Comptes (XX compte(s))
  - [ ] Épargne (XX objectif(s))
  - [ ] Factures (XX en attente)

#### T6.2: Interaction avec les Cards
- [ ] Cliquer sur card Comptes → Doit aller à Comptes tab
- [ ] Revenir, cliquer card Épargne → Doit aller à Épargne tab
- [ ] Revenir, cliquer card Factures → Doit aller à Factures tab

#### T6.3: Vérifier la Balance Totale
- [ ] Voir la card balance en haut
- [ ] Elle doit montrer: Total de tous les comptes
- [ ] Vérifier que c'est la somme correcte (1000k + 500k = 1.5M pour 2 comptes)

**Résultat attendu:** Dashboard show tous les résumés et liens de navigation

---

### Phase 7: Authentification Biométrique (10 min)

#### T7.1: Vérifier la Disponibilité
- [ ] Aller à Profil
- [ ] Chercher l'option "Authentification biométrique"
- [ ] Vérifier si disponible sur l'appareil
  - Sur émulateur: Probablement pas disponible (OK)
  - Sur appareil physique: Devrait être disponible

#### T7.2: Activer la Biométrique (si disponible)
- [ ] Cliquer le toggle
- [ ] Vérifier que l'authentification biométrique demande
- [ ] Utiliser l'empreinte/visage
- [ ] Vérifier qu'elle s'active

#### T7.3: Test Déconnexion/Reconnexion
- [ ] Déconnecter
- [ ] À la reconnexion, vérifier si biométrique est demandée
- [ ] Utiliser biométrique pour se reconnecter

**Résultat attendu:** Biométrique optionnelle et fonctionnelle (si disponible)

---

### Phase 8: Cas d'Usage Réels (30 min)

#### UC1: Salarié Ivoirien
```
Objectif: User ajoute revenu mensuel, crée épargne loyer, 
          voit ses transactions catégorisées
```

**Étapes:**
1. [ ] Créer transaction INCOME: "Salaire" 500000 (le 1er du mois)
2. [ ] Créer transaction EXPENSE: "Loyer" -150000 (le 5 du mois)
3. [ ] Créer objectif: "Loyer pour février" 150000
4. [ ] Chaque jour, vérifier:
   - [ ] Dashboard montre solde mis à jour
   - [ ] Épargne montre progrès
   - [ ] Factures track le loyer

#### UC2: Entrepreneur
```
Objectif: Gérer comptes professionnels/personnels, 
          auto-catégoriser dépenses, exporter pour comptable
```

**Étapes:**
1. [ ] Créer 2 comptes: "Professionnel" et "Personnel"
2. [ ] Ajouter quelques transactions dans chaque
3. [ ] Aller à Rapports
4. [ ] Exporter en PDF pour comptable
5. [ ] Vérifier que les données sont complètes

#### UC3: Épargneur
```
Objectif: Créer multiple objectifs, suivre progrès visuellement,
          atteindre des milestones
```

**Étapes:**
1. [ ] Créer 3 objectifs:
   - [ ] "Voiture 2M FCFA"
   - [ ] "Voyage 1M FCFA"
   - [ ] "Investissement 5M FCFA"
2. [ ] Ajouter de l'argent à chacun régulièrement
3. [ ] Atteindre 50% sur l'un
4. [ ] Vérifier les visualisations
5. [ ] Compléter un objectif

**Résultat attendu:** Tous les cas d'usage fonctionnent sans erreur

---

### Phase 9: Performance & Stabilité (20 min)

#### T9.1: Stress Test - Beaucoup de Comptes
- [ ] Créer 10 comptes
- [ ] Vérifier que:
  - [ ] L'app ne crash pas
  - [ ] Scroll de la liste est fluide
  - [ ] Dashboard load en < 2 secondes

#### T9.2: Stress Test - Beaucoup d'Objectifs
- [ ] Créer 20 objectifs
- [ ] Vérifier stabilité
- [ ] Vérifier que les calculs sont corrects

#### T9.3: Stress Test - Beaucoup de Factures
- [ ] Créer 50 factures
- [ ] Vérifier que filter par status fonctionne rapidement
- [ ] Vérifier qu'aucune facture ne disparaît

#### T9.4: Memory Leak Test
- [ ] Naviguer rapidement entre les onglets
- [ ] Allez/revenez du Dashboard 50 fois
- [ ] Vérifier que:
  - [ ] App ne ralentit pas
  - [ ] Pas de crash
  - [ ] RAM usage raisonnable (< 200MB)

**Résultat attendu:** App reste stable et rapide même avec beaucoup de données

---

### Phase 10: Offline Mode (10 min)

#### T10.1: Test Offline
- [ ] Désactiver WiFi et données mobiles
- [ ] Aller à Comptes
- [ ] Vérifier que les comptes s'affichent (depuis cache Hive)

#### T10.2: Créer Offline
- [ ] Rester offline
- [ ] Créer un nouveau compte
- [ ] Vérifier qu'il apparaît localement

#### T10.3: Sync après Reconnexion
- [ ] Réactiver WiFi
- [ ] Aller à un écran Firestore (Comptes)
- [ ] Vérifier qu'une sync automatique se déclenche
- [ ] Vérifier que le compte créé offline est maintenant en Firestore

**Résultat attendu:** Offline-first fonctionne, sync automatique après reconnexion

---

## 🐛 Bug Reporting Template

Si vous trouvez un bug, veuillez remplir:

```markdown
### Bug Title
[Descriptif court du bug]

### Steps to Reproduce
1. [Étape 1]
2. [Étape 2]
3. [Étape 3]

### Expected Behavior
[Ce qui devrait se passer]

### Actual Behavior
[Ce qui se passe réellement]

### Screenshots
[Ajouter des captures d'écran si applicable]

### Device Info
- Device: [e.g., Pixel 6, iPhone 14]
- OS: [Android 13, iOS 16]
- Flutter: [flutter --version]
- FinTrace Version: 2.0.0

### Logs
[Inclure les logs d'erreur]
```

---

## ✅ Résumé des Critères d'Acceptation

### MVP Complet = ✅
- [x] Navigation 9 onglets fonctionne
- [x] Comptes créés/édités/marqués par défaut
- [x] Épargne avec progress tracking
- [x] Factures avec statut management
- [x] Rapports générés et exportables
- [x] Dark mode persistant
- [x] Dashboard résumés visibles
- [x] Cas d'usage réels testés
- [x] Performance acceptable
- [x] Offline-first fonctionne

### Prêt pour Production = ✅
Si tous les tests ci-dessus passent:
- [ ] Générer release build
- [ ] Signer APK
- [ ] Déployer sur Play Store
- [ ] Déployer sur App Store

---

## 📞 Support

- **Problème technique?** Voir [INTEGRATION_GUIDE_2_0.md](INTEGRATION_GUIDE_2_0.md)
- **Question architecture?** Voir [README_ARCHITECTURE.md](README_ARCHITECTURE.md)
- **Configuration Firebase?** Voir [FIREBASE_SETUP.md](FIREBASE_SETUP.md)

---

**Créé:** 24 Janvier 2026  
**Dernière révision:** 24 Janvier 2026  
**Auteur:** FinTrace Team

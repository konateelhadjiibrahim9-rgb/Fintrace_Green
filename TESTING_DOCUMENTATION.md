# Documentation de Tests Fonctionnels - FinTrace Green

## 📋 Vue d'ensemble

Ce document définit les cas de test, scénarios utilisateur et critères de validation pour FinTrace Green, couvrant les versions **Free** et **Premium**.

---

## 🎯 Objectifs des Tests

1. **Fiabilité** : Vérifier que toutes les fonctionnalités fonctionnent comme prévu
2. **Différenciation** : Valider les limites Free vs avantages Premium
3. **Sécurité** : S'assurer de la protection des données utilisateur
4. **UX** : Garantir une expérience utilisateur fluide

---

## 🔧 Environnement de Test

### Versions à tester
- **App Flutter** : Android (API 21-34) & iOS (15+)
- **Backend** : Node.js sur Render
- **Firebase** : Firestore, Auth, Storage

### Comptes de test
| Rôle | Email | Mot de passe | Abonnement |
|------|-------|--------------|------------|
| Utilisateur Free | `test.free@fintrace.green` | `Test123!` | Free |
| Utilisateur Premium | `test.premium@fintrace.green` | `Test123!` | Premium |
| Super Admin | `fintracegreen@gmail.com` | `Admin123!` | - |

### Données de test
- **Compte Mobile Money** : `+22507070707` (Wave)
- **Compte Bancaire** : `CI123456789` (CITI)
- **OTP de test** : Visible dans les logs Render (mode mock)

---

## 📝 Cas de Test par Module

### 1. Authentification & Inscription

#### TC-AUTH-001 : Inscription nouvel utilisateur
**Priorité** : Haute | **Type** : Fonctionnel

| Étape | Action | Résultat attendu |
|-------|--------|------------------|
| 1 | Lancer l'app | Page d'accueil affichée |
| 2 | Tap "S'inscrire" | Formulaire d'inscription |
| 3 | Remplir : nom, email, téléphone, mot de passe | Champs validés en temps réel |
| 4 | Sélectionner opérateur Mobile Money | Liste déroulante OK |
| 5 | Upload photo de profil | Image compressée < 5MB |
| 6 | Tap "Créer mon compte" | Compte Firebase créé |
| 7 | Vérifier email (OTP envoyé) | Email reçu ou logs Render |
| 8 | Entrer code OTP | Vérification OK |
| 9 | Vérifier téléphone (SMS OTP) | SMS reçu ou logs Render |
| 10 | Entrer code OTP téléphone | Accès au dashboard |

**Critères de succès** :
- ✅ Email reçoit OTP
- ✅ Téléphone reçoit OTP (logs Render si mock)
- ✅ Utilisateur créé dans Firestore avec `verificationStatus: verified`
- ✅ Redirection vers dashboard après vérification

---

#### TC-AUTH-002 : Connexion utilisateur existant
**Priorité** : Haute

| Étape | Action | Résultat attendu |
|-------|--------|------------------|
| 1 | Lancer l'app | Splash screen → Login |
| 2 | Saisir email valide | Pas d'erreur |
| 3 | Saisir mot de passe | Masqué (dots) |
| 4 | Tap "Se connecter" | Session créée, dashboard affiché |
| 5 | Vérifier Firestore | `lastLoginAt` mis à jour |

---

#### TC-AUTH-003 : Mot de passe oublié
**Priorité** : Moyenne

| Étape | Action | Résultat attendu |
|-------|--------|------------------|
| 1 | Tap "Mot de passe oublié ?" | Formulaire email |
| 2 | Saisir email | Email de reset envoyé |
| 3 | Vérifier boîte mail | Lien Firebase présent |
| 4 | Cliquer lien | Page de reset OK |
| 5 | Nouveau mot de passe | Connexion possible |

---

#### TC-AUTH-004 : Gestion erreur "requires-recent-login"
**Priorité** : Haute | **Bug observé** : Oui

| Étape | Action | Résultat attendu |
|-------|--------|------------------|
| 1 | Se connecter (session ancienne) | Connecté |
| 2 | Aller dans Profil > Sécurité | Page affichée |
| 3 | Changer mot de passe | **Demande re-authentification** |
| 4 | Saisir mot de passe actuel | Validation OK |
| 5 | Nouveau mot de passe | Modification réussie |

**Bug actuel** : Erreur `[firebase_auth/requires-recent-login]` affichée sans proposition de re-authentification.

**Correction requise** : Implémenter `reauthenticateWithCredential()` avant opérations sensibles.

---

### 2. Gestion des Transactions

#### TC-TRANS-001 : Ajouter transaction dépense (Free)
**Priorité** : Haute

| Étape | Action | Résultat attendu |
|-------|--------|------------------|
| 1 | Dashboard > Tap "+" | Formulaire transaction |
| 2 | Type : Dépense | Catégories affichées |
| 3 | Montant : 5000 FCFA | Format numérique OK |
| 4 | Catégorie : Alimentation | Sélectionnée |
| 5 | Description : "Marché" | Texte libre |
| 6 | Tap "Enregistrer" | Transaction créée |
| 7 | Vérifier limite mensuelle | Compteur : 3/10 (Free) |

**Limites Free** : 10 transactions/mois

---

#### TC-TRANS-002 : Ajouter transaction (Premium)
**Priorité** : Haute

| Étape | Action | Résultat attendu |
|-------|--------|------------------|
| 1 | Répéter TC-TRANS-001 × 15 | Toutes enregistrées |
| 2 | Vérifier compteur | Illimité (Premium) |
| 3 | Ajouter pièce jointe | Photo uploadée |
| 4 | Vérifier qualité | Image compressée OK |

**Avantages Premium** : Transactions illimitées + pièces jointes

---

#### TC-TRANS-003 : Transaction récurrente
**Priorité** : Moyenne | **Premium uniquement**

| Étape | Action | Résultat attendu |
|-------|--------|------------------|
| 1 | Nouvelle transaction | Formulaire |
| 2 | Activer "Récurrente" | Options affichées |
| 3 | Période : Mensuelle | Sélectionnée |
| 4 | Date de fin : 6 mois | Calcul OK |
| 5 | Enregistrer | Transactions futures créées |

---

### 3. Budgets & Objectifs

#### TC-BUDGET-001 : Créer budget mensuel (Free)
**Priorité** : Haute

| Étape | Action | Résultat attendu |
|-------|--------|------------------|
| 1 | Onglet Budget | Liste budgets |
| 2 | Tap "+ Nouveau budget" | Formulaire |
| 3 | Nom : "Courses" | Saisi |
| 4 | Montant : 50000 FCFA | Saisi |
| 5 | Période : Avril 2026 | Sélectionnée |
| 6 | Catégories : Alimentation, Transport | Multi-sélection OK |
| 7 | Alertes : 80% | Seuil configuré |
| 8 | Enregistrer | Budget créé |
| 9 | Vérifier limite | 1/2 budgets (Free) |

**Limites Free** : 2 budgets actifs maximum

---

#### TC-BUDGET-002 : Budgets illimités (Premium)
**Priorité** : Haute

| Étape | Action | Résultat attendu |
|-------|--------|------------------|
| 1 | Créer 5 budgets différents | Tous créés |
| 2 | Vérifier compteur | Illimité |
| 3 | Alertes personnalisées | Email + Push OK |

---

#### TC-BUDGET-003 : Alerte dépassement
**Priorité** : Haute

| Étape | Action | Résultat attendu |
|-------|--------|------------------|
| 1 | Budget : 10000 FCFA | Créé |
| 2 | Ajouter transaction : 9000 | 90% atteint |
| 3 | Notification | Alerte push reçue |
| 4 | Ajouter transaction : 1500 | Dépassement |
| 5 | Notification | Alerte rouge reçue |

---

### 4. Analyses & Rapports

#### TC-ANALYSIS-001 : Tableau de bord (Free)
**Priorité** : Haute

| Étape | Action | Résultat attendu |
|-------|--------|------------------|
| 1 | Onglet Accueil | Dashboard affiché |
| 2 | Vue mensuelle | Graphique camembert |
| 3 | Top 3 catégories | Affichées |
| 4 | Tendance 7 jours | Graphique ligne |
| 5 | Vérifier données | À jour en temps réel |

**Limites Free** : Analyse basique, 7 jours d'historique

---

#### TC-ANALYSIS-002 : Rapports avancés (Premium)
**Priorité** : Haute

| Étape | Action | Résultat attendu |
|-------|--------|------------------|
| 1 | Onglet Analyses IA | IA features |
| 2 | Prévisions IA | Projection 3 mois |
| 3 | Anomalies détectées | Alertes IA |
| 4 | Comparaisons | vs mois précédent |
| 5 | Export PDF | Rapport généré |
| 6 | Export Excel | Fichier téléchargeable |

---

### 5. Mobile Money & Comptes

#### TC-MM-001 : Ajouter compte Mobile Money
**Priorité** : Haute

| Étape | Action | Résultat attendu |
|-------|--------|------------------|
| 1 | Profil > Moyens de paiement | Liste vide |
| 2 | Tap "+ Ajouter" | Sélection type |
| 3 | Choisir "Mobile Money" | Formulaire MM |
| 4 | Sélectionner opérateur | Wave, Orange, MTN, Moov |
| 5 | Saisir numéro : +22507070707 | Validation format |
| 6 | Nom du compte : "Principal" | Saisi |
| 7 | Vérification OTP | SMS envoyé |
| 8 | Entrer OTP | Compte vérifié |
| 9 | Vérifier Firestore | `verified: true` |

---

#### TC-MM-002 : Transaction depuis Mobile Money
**Priorité** : Haute

| Étape | Action | Résultat attendu |
|-------|--------|------------------|
| 1 | Nouvelle transaction | Formulaire |
| 2 | Source : "Principal (Wave)" | Sélectionné |
| 3 | Montant : 10000 FCFA | Saisi |
| 4 | Enregistrer | Transaction liée au compte |
| 5 | Historique compte | Transaction visible |

---

### 6. Profil & Paramètres

#### TC-PROFILE-001 : Modifier profil
**Priorité** : Moyenne

| Étape | Action | Résultat attendu |
|-------|--------|------------------|
| 1 | Onglet Profil | Page affichée |
| 2 | Tap photo de profil | Options : Galerie, Appareil |
| 3 | Choisir nouvelle photo | Preview affichée |
| 4 | Crop/Redimensionner | Outils OK |
| 5 | Enregistrer | Photo mise à jour |
| 6 | Vérifier Storage | Nouvelle image uploadée |

---

#### TC-PROFILE-002 : Changer mot de passe (avec re-auth)
**Priorité** : Haute | **Bug à corriger**

| Étape | Action | Résultat attendu |
|-------|--------|------------------|
| 1 | Profil > Sécurité | Page affichée |
| 2 | Tap "Changer mot de passe" | Dialog re-auth |
| 3 | Saisir mot de passe actuel | Validation |
| 4 | Nouveau mot de passe : "NewPass123!" | Force ≥ 8 caractères |
| 5 | Confirmation | Match |
| 6 | Enregistrer | Succès + reconnexion |

**Correction requise** : Gérer `requires-recent-login` avec re-authentification.

---

#### TC-PROFILE-003 : Notification push
**Priorité** : Moyenne

| Étape | Action | Résultat attendu |
|-------|--------|------------------|
| 1 | Profil > Notifications | Toggle présent |
| 2 | Activer notifications | Permission système demandée |
| 3 | Accepter permission | Token FCM généré |
| 4 | Vérifier Firestore | Token sauvegardé |
| 5 | Test notification | Message de test reçu |

---

### 7. Abonnement (Free vs Premium)

#### TC-SUB-001 : Passer à Premium
**Priorité** : Haute

| Étape | Action | Résultat attendu |
|-------|--------|------------------|
| 1 | Profil > Débloquer fonctionnalités | Page plans |
| 2 | Voir comparaison Free/Premium | Tableau clair |
| 3 | Choisir "Premium Mensuel" | Sélectionné |
| 4 | Tap "S'abonner" | Paiement mobile money |
| 5 | Confirmer paiement | Succès |
| 6 | Vérifier statut | `subscription: premium` |
| 7 | Tester fonctionnalité Premium | Accès illimité |

---

#### TC-SUB-002 : Renouvellement automatique
**Priorité** : Moyenne | **Premium**

| Étape | Action | Résultat attendu |
|-------|--------|------------------|
| 1 | Date de fin proche | Notification envoyée |
| 2 | Paiement automatique | Prélevé sur compte MM |
| 3 | Confirmation | Email reçu |
| 4 | Vérifier Firestore | `nextBillingDate` mis à jour |

---

#### TC-SUB-003 : Annuler abonnement
**Priorité** : Moyenne | **Premium**

| Étape | Action | Résultat attendu |
|-------|--------|------------------|
| 1 | Profil > Mon abonnement | Gestion |
| 2 | Tap "Annuler" | Confirmation demandée |
| 3 | Confirmer | Annulation programmée |
| 4 | Vérifier | `cancelAtPeriodEnd: true` |
| 5 | Fin période | Retour Free automatique |

---

### 8. Admin Panel (Web)

#### TC-ADMIN-001 : Connexion admin
**Priorité** : Haute

| Étape | Action | Résultat attendu |
|-------|--------|------------------|
| 1 | Ouvrir admin-panel URL | Login page |
| 2 | Saisir super admin credentials | Validation |
| 3 | Se connecter | Dashboard admin |
| 4 | Vérifier accès | Toutes sections accessibles |

---

#### TC-ADMIN-002 : Liste utilisateurs
**Priorité** : Haute

| Étape | Action | Résultat attendu |
|-------|--------|------------------|
| 1 | Menu > Utilisateurs | Liste paginée |
| 2 | Rechercher utilisateur | Filtre OK |
| 3 | Voir détails | Profil complet |
| 4 | Modifier statut | Active/Inactive |
| 5 | Vérifier Firestore | Changement effectif |

---

#### TC-ADMIN-003 : Statistiques globales
**Priorité** : Moyenne

| Étape | Action | Résultat attendu |
|-------|--------|------------------|
| 1 | Dashboard admin | KPI affichés |
| 2 | Total utilisateurs | Nombre exact |
| 3 | Répartition Free/Premium | Pourcentages |
| 4 | Transactions 30 jours | Graphique |
| 5 | Revenus abonnements | Montant total |

---

## 🔄 Scénarios Utilisateur Complets

### Scénario 1 : Parcours utilisateur Free

```gherkin
Feature: Parcours complet utilisateur Free

  Scenario: Nouvel utilisateur avec limite Free
    Given Je suis un nouvel utilisateur
    When Je crée un compte avec email "test.free@fintrace.green"
    And Je vérifie mon email et téléphone
    Then J'accède au dashboard
    
    When J'ajoute 10 transactions ce mois
    Then La 10ème transaction est acceptée
    
    When J'essaye d'ajouter une 11ème transaction
    Then Message "Limite atteinte - Passez à Premium"
    And Bouton "Voir les offres" affiché
    
    When Je crée 2 budgets
    Then Les 2 budgets sont actifs
    
    When J'essaye de créer un 3ème budget
    Then Message "Limite de 2 budgets atteinte"
    
    When Je consulte les analyses
    Then Graphique basique affiché
    And Option "Analyses avancées" grisée avec badge "Premium"
```

---

### Scénario 2 : Passage Free → Premium

```gherkin
Feature: Upgrade vers Premium

  Scenario: Utilisateur Free devient Premium
    Given Je suis connecté en Free
    And J'ai atteint la limite de 10 transactions
    
    When Je tape sur "Débloquer toutes les fonctionnalités"
    Then Page de comparaison Free/Premium affichée
    And Prix clairement indiqués : 500 FCFA/mois ou 5000 FCFA/an
    
    When Je choisis "Premium Annuel"
    Then Économie de 17% mise en évidence
    
    When Je confirme le paiement
    Then Paiement Mobile Money initié
    And Confirmation reçue par SMS et email
    
    When Je retourne au dashboard
    Then Badge "Premium" affiché sur mon profil
    And Limite de transactions supprimée
    And Export PDF activé
    And Analyses IA accessibles
```

---

### Scénario 3 : Gestion de compte Mobile Money

```gherkin
Feature: Vérification et utilisation Mobile Money

  Scenario: Ajouter et vérifier compte Wave
    Given Je suis sur mon profil
    When Je tape "Moyens de paiement"
    Then Liste vide ou existante affichée
    
    When Je tape "+ Ajouter un compte"
    Then Option "Mobile Money" sélectionnable
    
    When Je choisis "Wave"
    And Je saisis mon numéro +22507070707
    Then Format validé automatiquement
    
    When Je confirme
    Then SMS OTP envoyé (visible logs Render)
    And Statut "En attente de vérification"
    
    When Je saisis le code OTP reçu
    Then Compte marqué "Vérifié ✓"
    And Couleur verte appliquée
    
    When Je crée une transaction
    Then Compte "Wave - Principal" sélectionnable comme source
```

---

### Scénario 4 : Erreur re-authentification

```gherkin
Feature: Gestion erreur requires-recent-login

  Scenario: Changement mot de passe après longue session
    Given Je suis connecté depuis plus de 5 minutes
    When Je vais dans Profil > Sécurité > Changer mot de passe
    And Je saisis nouveau mot de passe : "NewPass123!"
    Then Erreur NE DOIT PAS s'afficher
    
    When Le système détecte une session ancienne
    Then Dialog "Confirmation requise" s'affiche
    And Message "Pour votre sécurité, veuillez confirmer votre mot de passe actuel"
    
    When Je saisis mon mot de passe actuel
    Then Re-authentification Firebase effectuée
    
    When Je confirme le changement
    Then Mot de passe modifié avec succès
    And Notification email envoyée
```

---

## ✅ Critères de Validation

### Niveau 1 : Fonctionnel (Must Have)
- [ ] Connexion/Inscription fonctionne
- [ ] OTP email reçu et validé
- [ ] Transactions créées et affichées
- [ ] Budgets calculés correctement
- [ ] Dashboard affiche données à jour
- [ ] Profil modifiable

### Niveau 2 : Différenciation Free/Premium (Should Have)
- [ ] Limite 10 transactions respectée (Free)
- [ ] Limite 2 budgets respectée (Free)
- [ ] Analyses basiques fonctionnent (Free)
- [ ] Transactions illimitées (Premium)
- [ ] Export PDF/Excel fonctionne (Premium)
- [ ] Analyses IA disponibles (Premium)

### Niveau 3 : Sécurité (Must Have)
- [ ] Re-authentification avant opérations sensibles
- [ ] OTP requis pour téléphone
- [ ] Email vérifié obligatoire
- [ ] Token Firebase sécurisé
- [ ] Données chiffrées (Firestore rules)

### Niveau 4 : UX/UI (Nice to Have)
- [ ] Temps de chargement < 3s
- [ ] Animations fluides (60fps)
- [ ] Messages d'erreur clairs
- [ ] Feedback haptic sur actions
- [ ] Mode sombre fonctionnel

---

## 🐛 Template de Reporting Bug

```markdown
## Bug Report

**ID** : BUG-XXX | **Sévérité** : Critique/Majeure/Mineure | **Priorité** : Haute/Moyenne/Basse

### Description
Description claire et concise du bug.

### Étapes de reproduction
1. Aller à '...'
2. Cliquer sur '...'
3. Scroller jusqu'à '...'
4. Erreur apparaît

### Comportement attendu
Ce qui devrait se passer.

### Comportement actuel
Ce qui se passe réellement.

### Screenshots
[Screenshot si applicable]

### Environnement
- **App** : Android/iOS vX.X.X
- **Backend** : Render (prod/staging)
- **Firebase** : Project ID
- **Utilisateur** : Free/Premium/Admin

### Logs
```
Erreur console / Stack trace
```

### Proposition de correction
Idée de solution (optionnel).
```

---

## 🚀 Exécution des Tests

### Checklist pré-test
- [ ] Backend déployé sur Render
- [ ] Firebase functions actives
- [ ] Comptes de test créés
- [ ] Données de test insérées
- [ ] App buildée en mode debug

### Checklist post-test
- [ ] Tous les cas prioritaires passés
- [ ] Bugs documentés avec template
- [ ] Screenshots pris si besoin
- [ ] Rapport généré
- [ ] Corrections planifiées

---

## 📊 Métriques de Qualité

| Métrique | Objectif | Actuel |
|----------|----------|--------|
| Cas de test passés | > 95% | - |
| Bugs critiques | 0 | - |
| Temps moyen par test | < 5 min | - |
| Crash rate | < 1% | - |

---

## 📅 Planning de Tests

### Phase 1 : Tests fonctionnels (Semaine 1)
- Jours 1-2 : Auth & Transactions
- Jours 3-4 : Budgets & Analyses
- Jour 5 : Profil & Paramètres

### Phase 2 : Tests différenciation (Semaine 2)
- Jours 1-2 : Free vs Premium
- Jours 3-4 : Abonnements & Paiements
- Jour 5 : Admin Panel

### Phase 3 : Tests sécurité & intégration (Semaine 3)
- Jours 1-2 : Sécurité & Auth
- Jours 3-4 : Mobile Money & Vérifications
- Jour 5 : Recette finale & corrections

---

**Version** : 1.0  
**Dernière mise à jour** : 2024-04-30  
**Responsable** : QA Team / Dev Team

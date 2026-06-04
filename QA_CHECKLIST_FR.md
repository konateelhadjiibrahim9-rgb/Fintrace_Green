# 🧪 Checklist QA FinTrace - 2.0 Release

**Date de départ:** 5 Février 2026  
**Durée estimée:** 2 semaines  
**Plateformes testées:** Android (priorité), iOS (secondaire), Web (optionnel)

---

## 📋 Critères d'acceptation généraux

- [ ] Aucun crash non géré sur les flux critiques
- [ ] Pas de fuite mémoire (profiler pendant 30 min)
- [ ] Temps de démarrage < 3s
- [ ] Performance: navigation < 500ms, export < 2s
- [ ] UI cohérente avec Material Design 3
- [ ] Accessibilité: labels + contraste WCAG AA
- [ ] Tous les logs d'erreur remontées dans Crashlytics

---

## 🔐 Authentification & Sécurité

### Tests d'inscription (Sign Up)
- [ ] **Valide:** Email correct + mot de passe fort → succès, redirection home
- [ ] **Email dupliqué:** Tentative enregistrement email existant → erreur "Email déjà utilisé"
- [ ] **Email invalide:** xyz@, abc.com (pas d'extension) → erreur validation
- [ ] **Mot de passe faible:** < 6 caractères → erreur
- [ ] **Champs vides:** Toute combinaison → erreur "Requis"
- [ ] **Déconnexion** → écran de connexion

### Tests de connexion (Sign In)
- [ ] **Identifiants corrects** → succès, redirection home
- [ ] **Mot de passe incorrect** → erreur "Email ou mot de passe invalide"
- [ ] **Email inexistant** → erreur "Compte inexistant"
- [ ] **Trop de tentatives de connexion** → rate limiting appliqué
- [ ] **Session expirée après inactivité** → re-login requis

### Stockage sécurisé
- [ ] Tokens JWT stockés de manière sécurisée (pas en SharedPreferences en clair)
- [ ] Mot de passe jamais affiché en logs
- [ ] Refresh token fonctionne correctement

---

## 💰 Transactions (CRUD)

### Créer une transaction
- [ ] **Dépense simple:** montant + catégorie + date → enregistrée + visible
- [ ] **Revenu:** type "income" → créé et différencié visuellement
- [ ] **Transfert:** type "transfer" entre comptes → logique correcte
- [ ] **Avec description & notes:** sauvegardées et affichées
- [ ] **Montant 0 ou négatif** → erreur ou rejet

### Lire / Afficher
- [ ] Dashboard montre transactions récentes
- [ ] Liste triée par date (plus récent en premier)
- [ ] Filtre par catégorie fonctionne
- [ ] Recherche par description / montant fonctionne
- [ ] Nombres formatés correctement (séparateurs décimaux pour Côte d'Ivoire)

### Modifier
- [ ] Clic sur transaction → édition
- [ ] Changement montant/catégorie → sauvegarde + mise à jour UI
- [ ] Annulation → retour sans changement

### Supprimer
- [ ] Swipe ou bouton supprimer → confirmation
- [ ] Après confirmation → transaction disparaît
- [ ] Après suppression → notification "Supprimée"

---

## 📊 Analyses & Rapports

### Onglet Analyses
- [ ] Graphique montrant revenus vs dépenses par mois
- [ ] Graphique camembert par catégorie
- [ ] Statistiques: total dépenses, revenus, solde
- [ ] Données reflètent les transactions actuelles

### Onglet Avancé (export + stats)
- [ ] **PDF export:**
  - [ ] Bouton "Exporter PDF" présent
  - [ ] PDF généré et save sur appareil
  - [ ] Contient liste transactions + graphiques
  - [ ] Format lisible (pas de corruption)
- [ ] **CSV export:**
  - [ ] Génération complète
  - [ ] Champs correctement séparés
  - [ ] Ouverture dans tableur (Excel, Sheets)
- [ ] **JSON export:**
  - [ ] Structure JSON valide
  - [ ] Parseable par parseur JSON
- [ ] **Share:**
  - [ ] Bouton "Partager" fonctionne
  - [ ] Dialogue système s'affiche
  - [ ] Email, Whatsapp, Drive reçoivent le fichier

---

## 💳 Budgets & Objectifs d'épargne

### Créer un budget
- [ ] Montant + catégorie + période → sauvegardé
- [ ] Impossible de créer si montant ≤ 0

### Suivi budget
- [ ] Progresse en fonction des transactions
- [ ] Alerte si > 80% atteint (notification)
- [ ] Alerte si dépassé (notification + visuellement rouge)
- [ ] Reset automatique chaque mois/semaine selon config

### Objectifs d'épargne
- [ ] Créer objectif avec montant cible + date → sauvegardé
- [ ] Progression visible dans UI
- [ ] Notification de succès si atteint avant date limite

---

## 🌙 Mode sombre & Thème

- [ ] Toggle mode sombre disponible
- [ ] Tous les widgets adaptent couleurs
- [ ] Contraste acceptable en mode sombre (WCAG AA)
- [ ] Persistence du choix (relancer app)
- [ ] Graphiques lisibles en mode sombre

---

## 📱 Offline-first & Sync

- [ ] Enregistrer transaction **sans connexion**
  - [ ] Stocker localement
  - [ ] Afficher "En attente de sync"
- [ ] Rétablir connexion
  - [ ] Sync automatique déclenché
  - [ ] Badge "En attente" disparaît
  - [ ] Aucune dupe créée côté serveur

---

## 🔔 Notifications & Alertes

- [ ] Notification push reçue pour alerte budget
- [ ] Clic notification → ouvre écran approprié
- [ ] Notification permission demandée à l'installation

---

## ⚡ Performance & Stabilité

### Temps de réponse
- [ ] Dashboard charge < 1s
- [ ] Flux transaction (CRUD) < 500ms
- [ ] Export PDF < 2s
- [ ] Graphiques animent sans lag

### Mémoire
- [ ] Ouvrir/fermer écran 10 fois → pas croissance mémoire
- [ ] Scroll long liste (100+ transactions) → pas freeze
- [ ] Charger image profil → pas planté

### Batterie (Android)
- [ ] App idle → CPU usage < 1%
- [ ] Fond blanc → moins d'énergie que fond noir (sur OLED)

---

## 🌐 Compatibilité

### Android
- [ ] **API 21+ (Android 5.0):** Force stop / redémarrage app
- [ ] **Écrans petits (4.5"):** UI adaptée
- [ ] **Écrans larges (6.5"+):** UI lisible, pas texto cramé
- [ ] **Orientation portrait & paysage:** Switch sans crash

### iOS (si testé)
- [ ] **iOS 12+:** Fonctionnel
- [ ] **Petit écran (5.5"):** UI adaptée
- [ ] **Encoche / Dynamic Island:** Respecté

### Web (si applicable)
- [ ] **Desktop (1920x1080):** Layout correct
- [ ] **Tablet (iPad):** Responsive
- [ ] **Mobile web:** Version mobile appliquée

---

## 🔗 Intégrations externes

### Firebase Auth
- [ ] Login / Signup fonctionne
- [ ] Reset mot de passe envoyé par email
- [ ] 2FA (si configuré) testé

### Firestore
- [ ] Créer transaction → sauvegardée Firestore
- [ ] Lire transactions → téléchargées correctement
- [ ] Permissions: user ne voit que ses données

### Mobile Money (Simulation)
- [ ] Si intégration présente: test flux complet
- [ ] Confirmation transaction mock reçue

---

## 🐛 Gestion des erreurs

### Erreur réseau
- [ ] Affiche message "Pas de connexion"
- [ ] Bouton "Réessayer" ou retry auto après 5s
- [ ] Pas de crash

### Erreur Firebase
- [ ] Auth timeout → message sympathique
- [ ] Firestore unavailable → offline mode ou retry

### Erreur utilisateur
- [ ] Montant invalide → message clair en français
- [ ] Date future impossible → rejet avec explication
- [ ] Pas d'erreur cryptée type "Exception 500"

---

## 🎨 UI/UX Polish

- [ ] Tous les textes en français correct (pas de typos)
- [ ] Icônes cohérentes et claires
- [ ] Couleurs distinctes pour income (vert) vs expense (rouge)
- [ ] Animations smooth (pas de saccades)
- [ ] Boutons actionnables, pas désactivés sans raison
- [ ] Padding/spacing uniforme
- [ ] Pas de texte qui dépasse la limite

---

## 📋 Régression Tests (Sprint final)

### Critères de passage
- [ ] Tous les tests ci-dessus cochés ✅
- [ ] Zéro crash trouvé durant 2h de play-through
- [ ] Performance benchmark atteint

### Procédure de test régression avant release
1. Installer APK/IPA fraîchement compilée
2. Exécuter tous les cas ci-dessus
3. Documenter tout écart ou crash
4. Créer issue GitHub pour chaque bug trouvé
5. Bug critique → bloque release ; bug mineur → backlog v2.1

---

## 👥 Testeurs assignés & Timeline

| Rôle | Assigné | Disponibilité | Plateforme |
|------|---------|---------------|-----------|
| Auth flow | TBD | 2 jours | Android |
| Transactions | TBD | 3 jours | Android |
| Analytics / Export | TBD | 2 jours | Android |
| Performance | TBD | 1 jour | Android |
| iOS validation | TBD | 2 jours | iOS |
| Regression (final) | TBD | 1 jour | Android + iOS |

---

## 📊 Signoff

- [ ] Testeur QA signoff
- [ ] Product owner signoff
- [ ] CTO / Lead dev signoff
- [ ] Date signoff: _______________

**Notes & Issues remontées:**
```
[Ajouter ici les bugs ou observations durant QA]
```

---

## 📞 Escalade & Support

- **Bug critique découvert:** Slack #bugs-critical → 24h fix max
- **Performance issue:** Réanalyser backend + cache strategy
- **Crash enregistré:** Récupérer stack trace Crashlytics + reproduire


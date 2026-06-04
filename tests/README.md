# 🧪 FinTrace Green - Tests Automatisés

Ce dossier contient tous les tests automatisés pour valider la cohérence des données et le fonctionnement de l'application.

## 📁 Structure des Tests

```
tests/
├── api/                          # Tests API (Node.js)
│   └── balance-validation.test.js   # Validation cohérence soldes
├── e2e/                          # Tests E2E (Puppeteer)
│   ├── puppeteer-test.js       # Scénarios utilisateur
│   └── run-tests.ps1           # Script PowerShell
├── integration/                  # Tests Intégration (Dart)
│   └── flutter-api-test.dart   # Tests API pour Flutter
├── run-all-tests.ps1            # Script maître tous tests
└── package.json                 # Dépendances Node.js
```

## 🚀 Lancement Rapide

### 1. Tous les tests (API + E2E + Intégration)
```powershell
cd tests
powershell -ExecutionPolicy Bypass -File run-all-tests.ps1
```

### 2. Tests API uniquement
```bash
cd tests
node api/balance-validation.test.js
```

### 3. Tests E2E avec Puppeteer (interface visible)
```bash
cd tests
node e2e/puppeteer-test.js
```

### 4. Tests E2E en mode headless (CI/CD)
```bash
cd tests
node e2e/puppeteer-test.js --headless
```

### 5. Tests Intégration Flutter (si Dart installé)
```bash
dart integration/flutter-api-test.dart
```

## 📝 Scénarios de Test

### Tests API (`balance-validation.test.js`)

Vérifie la cohérence des données backend:

1. ✅ **Connexion API** - Vérifie que le backend répond
2. ✅ **Authentification** - Teste la connexion admin
3. ✅ **Récupération transactions** - Liste toutes les transactions
4. ✅ **Stats cohérence** - Compare stats vs liste
5. ✅ **Calcul des totaux** - Valide revenus/dépenses
6. ✅ **Mobile Money** - Vérifie les transactions MM
7. ✅ **Utilisateurs** - Liste les utilisateurs
8. ✅ **Dashboard Analytics** - Vérifie les métriques

**Rapport généré:** `test-results/balance-validation-report.json`

### Tests E2E Puppeteer (`puppeteer-test.js`)

Simule un utilisateur réel sur l'admin panel:

1. ✅ **Page de login** - Charge la page de connexion
2. ✅ **Connexion admin** - S'authentifie avec les credentials
3. ✅ **Dashboard** - Vérifie les métriques visibles
4. ✅ **Navigation** - Teste les liens du menu
5. ✅ **Tableau transactions** - Vérifie le tableau
6. ✅ **Stats** - Vérifie les cartes de stats
7. ✅ **Diagnostic** - Teste la page de diagnostic
8. ✅ **API Health** - Vérifie l'API backend
9. ✅ **Endpoints** - Teste les endpoints protégés
10. ✅ **Cohérence** - Valide stats vs liste

**Captures d'écran:** `test-results/*.png`
**Rapport:** `test-results/test-report.json`

### Tests Intégration Flutter (`flutter-api-test.dart`)

Valide le format des données pour l'app Flutter:

1. ✅ **Format transactions** - Vérifie les champs requis
2. ✅ **Stats dashboard** - Format des stats
3. ✅ **Utilisateurs** - Format des données utilisateur
4. ✅ **Analytics** - Format du dashboard
5. ✅ **Mobile Money** - Mapping des champs MM

## 📊 Validation des Soldes

Les tests vérifient la cohérence entre:

| Source | Données vérifiées |
|--------|------------------|
| **Liste transactions** | Nombre total, montants |
| **Stats API** | Revenus, dépenses, flux net |
| **Dashboard** | Métriques agrégées |
| **Mobile Money** | Transactions par opérateur |

### Contrôles effectués:

- ✅ Nombre transactions (liste) = Nombre transactions (stats)
- ✅ Somme revenus (calculée) = Revenus (stats API)
- ✅ Somme dépenses (calculée) = Dépenses (stats API)
- ✅ Champs requis présents (id, title, amount, type, date)
- ✅ Types de compte distingués (bank vs mobileMoney)

## 🔧 Prérequis

### Node.js (Tests API & E2E)
```bash
# Vérifier l'installation
node --version  # v18+ recommandé
npm --version

# Installer les dépendances
cd tests
npm install
```

### Dart (Tests Flutter - Optionnel)
```bash
# Vérifier l'installation
dart --version
```

### Services à démarrer
Avant de lancer les tests, assurez-vous que:

1. **Backend** est démarré (`npm run dev` dans `backend/`)
2. **Admin Panel** est démarré (`npm run dev` dans `admin-panel/`)

Ou utilisez le script automatique qui démarre tout:
```powershell
powershell -ExecutionPolicy Bypass -File run-all-tests.ps1
```

## 🐛 Dépannage

### Erreur "Auth failed: 401"
L'admin n'existe pas dans la base. Créez un admin:
```bash
cd backend
node scripts/createAdmin.js
```

### Erreur "Cannot find module 'puppeteer'"
Installez les dépendances:
```bash
cd tests
npm install
```

### Erreur "Connexion impossible"
Vérifiez que les services sont démarrés:
```powershell
netstat -ano | findstr :3000  # Backend
netstat -ano | findstr :5174  # Admin Panel
```

### Tests lents
Le premier lancement télécharge Chromium (~150MB). Les lancements suivants seront plus rapides.

## 📈 Interprétation des Résultats

### Taux de réussite
- **100%** ✅ Tous les systèmes fonctionnent
- **>80%** ⚠️ Certains tests échouent (vérifier les erreurs)
- **<80%** ❌ Problèmes majeurs à résoudre

### Différences détectées
Si les tests signalent des différences entre:
- Liste transactions et Stats: C'est normal si les méthodes de comptage diffèrent
- Soldes calculés et affichés: Vérifier les arrondis

## 🔄 Intégration CI/CD

Exemple GitHub Actions:

```yaml
name: Tests E2E
on: [push, pull_request]

jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      
      - name: Setup Node.js
        uses: actions/setup-node@v3
        with:
          node-version: '18'
      
      - name: Install dependencies
        run: |
          cd tests
          npm install
      
      - name: Run API tests
        run: node tests/api/balance-validation.test.js
      
      - name: Run E2E tests
        run: node tests/e2e/puppeteer-test.js --headless
```

## 📝 Rapports générés

Après chaque exécution, les fichiers suivants sont créés:

```
test-results/
├── test-report.json              # Rapport complet Puppeteer
├── balance-validation-report.json # Rapport validation soldes
├── dashboard.png                 # Capture dashboard
├── transactions.png              # Capture page transactions
├── diagnostic.png                # Capture diagnostic
└── transaction-stats.png         # Capture stats
```

---

**💡 Conseil:** Exécutez les tests régulièrement pour détecter rapidement les régressions, surtout après des modifications du backend ou des providers Flutter.

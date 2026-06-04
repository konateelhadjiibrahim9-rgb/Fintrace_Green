# 🤝 Contribuer à FinTrace Green

Bienvenue dans le projet FinTrace Green ! Nous sommes ravis de vous avoir comme contributeur pour construire la première application de finance durable en Afrique francophone.

---

## 🌱 Notre Mission

FinTrace Green vise à révolutionner la gestion financière personnelle en intégrant l'impact écologique à chaque transaction. Votre contribution peut aider des millions d'Africains à mieux gérer leurs finances tout en protégeant notre planète.

---

## 🚀 Comment Contribuer

### 🐛 Rapporter des Bugs

Avant de rapporter un bug, vérifiez s'il n'existe pas déjà :

1. **Rechercher dans les [Issues](https://github.com/fintrace/fintrace-green/issues)**
2. **Créer une nouvelle issue** avec :
   - Titre descriptif
   - Description détaillée
   - Étapes pour reproduire
   - Screenshots si applicable
   - Configuration (OS, Flutter version, etc.)

### 💡 Suggérer des Fonctionnalités

1. **Discuter dans les [Issues](https://github.com/fintrace/fintrace-green/issues)** avec le tag `enhancement`
2. **Décrire le problème** que la fonctionnalité résout
3. **Proposer une solution** avec des cas d'usage
4. **Considérer l'impact** sur l'expérience utilisateur

### 🔨 Contribuer au Code

#### Prérequis
- **Flutter 3.41.4+**
- **Node.js 18+**
- **Git**
- **Compte GitHub**

#### Setup Développement

```bash
# 1. Fork le repository
git clone https://github.com/VOTRE_USERNAME/fintrace-green.git
cd fintrace-green

# 2. Ajouter le repository upstream
git remote add upstream https://github.com/fintrace/fintrace-green.git

# 3. Installer les dépendances
flutter pub get
cd backend && npm install

# 4. Créer une branche feature
git checkout -b feature/nom-de-votre-feature

# 5. Développer et tester
flutter test
cd backend && npm test

# 6. Commit et push
git commit -m "✨ Ajout: nouvelle fonctionnalité X"
git push origin feature/nom-de-votre-feature

# 7. Créer une Pull Request
```

---

## 📋 Conventions de Code

### 🎯 **Style Flutter**

```dart
// ✅ Bon exemple
class ESGScoreWidget extends ConsumerWidget {
  const ESGScoreWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final esgState = ref.watch(esgProvider);
    
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Score ESG',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            // ... reste du widget
          ],
        ),
      ),
    );
  }
}
```

### 🎯 **Style Node.js**

```javascript
// ✅ Bon exemple
const calculateCarbonFootprint = async (transactions) => {
  try {
    const totalCarbon = transactions.reduce((sum, transaction) => {
      const factor = emissionFactors[transaction.category] || 0.6;
      return sum + (transaction.amount / 1000) * factor;
    }, 0);

    return {
      carbonKg: totalCarbon,
      transactionsCount: transactions.length,
      averagePerTransaction: totalCarbon / transactions.length,
    };
  } catch (error) {
    logger.error('Error calculating carbon footprint:', error);
    throw new Error('Failed to calculate carbon footprint');
  }
};
```

### 📝 **Conventions de Commit**

Utilisez le format [Conventional Commits](https://www.conventionalcommits.org/) :

```
<type>[optional scope]: <description>

[optional body]

[optional footer]
```

**Types :**
- `feat` : Nouvelle fonctionnalité
- `fix` : Correction de bug
- `docs` : Documentation
- `style` : Style/formatage
- `refactor` : Refactoring
- `test` : Tests
- `chore` : Maintenance

**Exemples :**
```
feat(esg): add carbon footprint calculation
fix(mobile-money): resolve orange money authentication
docs(api): update ESG endpoints documentation
test(backend): add integration tests for analytics
```

---

## 🧪 Tests

### 📱 **Tests Flutter**

```bash
# Tests unitaires
flutter test

# Tests widgets
flutter test test/widget_test.dart

# Tests d'intégration
flutter test integration_test/

# Couverture de code
flutter test --coverage
```

### 🛠️ **Tests Backend**

```bash
# Tests unitaires
npm test

# Tests d'intégration
npm run test:integration

# Tests E2E
npm run test:e2e

# Couverture de code
npm run test:coverage
```

### 📋 **Checklist de Tests**

Avant de soumettre une PR, assurez-vous que :

- [ ] Tous les tests passent
- [ ] Nouveaux tests ajoutés pour les nouvelles fonctionnalités
- [ ] Couverture de code ≥ 80%
- [ ] Tests manuels sur les plateformes cibles
- [ ] Documentation mise à jour

---

## 🌱 Guidelines ESG

### 📊 **Calcul Empreinte Carbone**

```dart
// Facteurs d'émission adaptés marché CI
static const Map<String, double> _emissionFactors = {
  'Nourriture': 0.15,      // kg CO2 / 1000 FCFA
  'Transport': 2.8,        // Carburant, transports publics
  'Shopping': 1.2,         // Vêtements, électronique
  'Services': 0.3,         // Services numériques
  'Santé': 0.5,            // Soins médicaux, pharmacies
  'Divertissement': 0.8,   // Cinéma, restaurants, loisirs
  'Autre': 0.6,            // Par défaut
};
```

### 🎯 **Score ESG**

- **Environnemental (40%)** : Empreinte carbone + choix durables
- **Social (30%)** : Économie locale + éthique
- **Gouvernance (30%)** : Planification + transparence

### 💡 **Recommandations**

- Basées sur comportement réel utilisateur
- Alternatives locales et durables
- Gamification des objectifs écologiques
- Personnalisation par IA

---

## 📱 Mobile Money Integration

### 🔌 **Providers Supportés**

```javascript
const providers = {
  orange_money: {
    baseUrl: 'https://api.orange.com/orange-money-moneytransfer',
    validation: /^(225)?(07|05|01|02)\d{7}$/,
  },
  mtn_money: {
    baseUrl: 'https://api.mtn.com/v1.0',
    validation: /^(225)?(04|05|06|08)\d{7}$/,
  },
  moov_money: {
    baseUrl: 'https://api.moov.ci',
    validation: /^(225)?(01|04|05|07)\d{7}$/,
  },
};
```

### 🛡️ **Sécurité**

- Tokens d'authentification chiffrés
- Validation numéros CI
- Rate limiting par provider
- Audit logging complet

---

## 📝 Documentation

### 📚 **Types de Documentation**

- **Code Comments** : Pour la logique complexe
- **README.md** : Vue d'ensemble et setup
- **API Docs** : Endpoints et exemples
- **Architecture Docs** : Décisions techniques
- **User Guides** : Tutoriels et FAQ

### 🖥️ **Outils Documentation**

- **Swagger/OpenAPI** : Documentation API
- **DartDoc** : Documentation code Flutter
- **JSDoc** : Documentation code Node.js
- **Markdown** : Documentation utilisateur

---

## 🎨 Design & UI/UX

### 🎯 **Principes de Design**

- **Accessibility** : WCAG 2.1 AA compliance
- **Performance** : 60fps animations
- **Responsive** : Multi-écrans
- **Dark Mode** : Support complet

### 🎨 **Thème FinTrace Green**

```dart
static const Color fintraceGreen = Color(0xFF2E7D32);
static const Color fintraceLight = Color(0xFF81C784);
static const Color fintraceDark = Color(0xFF1B5E20);
static const Color fintraceAccent = Color(0xFF4CAF50);
```

---

## 🔍 Code Review Process

### 📋 **Checklist Review**

Avant de merger une PR, vérifiez :

- [ ] Code suit les conventions
- [ ] Tests ajoutés et passants
- [ ] Documentation mise à jour
- [ ] Performance acceptable
- [ ] Sécurité considérée
- [ ] UI/UX cohérent
- [ ] Pas de breaking changes sans version

### 🔄 **Processus Review**

1. **Auto-review** : Vérifiez votre propre code
2. **Peer review** : Au moins 1 autre contributeur
3. **Tech lead review** : Pour les changements majeurs
4. **Approval** : 2 approvals minimum
5. **Merge** : Squash merge avec message clair

---

## 🌍 Internationalisation

### 🌐 **Langues Supportées**

- **Français** : Langue principale (CI, Sénégal, Mali, etc.)
- **Anglais** : International et business
- **Portugais** : Angola, Mozambique (future)

### 📝 **Ajouter une Langue**

```dart
// lib/l10n/app_en.arb
{
  "@@locale": "en",
  "appTitle": "FinTrace Green",
  "dashboard": "Dashboard",
  "esgScore": "ESG Score",
}

// lib/l10n/app_fr.arb
{
  "@@locale": "fr",
  "appTitle": "FinTrace Green",
  "dashboard": "Tableau de bord",
  "esgScore": "Score ESG",
}
```

---

## 🚀 Déploiement

### 📱 **Build & Release**

```bash
# Build Web
flutter build web --release

# Build Android
flutter build apk --release
flutter build appbundle --release

# Build iOS
flutter build ios --release
```

### 🛠️ **Backend Deployment**

```bash
# Production
npm run build
npm run deploy:prod

# Staging
npm run build
npm run deploy:staging
```

---

## 🤝 Communauté

### 💬 **Communication**

- **GitHub Issues** : Bugs et fonctionnalités
- **Discord** : Discussion et support
- **Twitter** : Annonces et updates
- **LinkedIn** : Business et partnerships

### 🌱 **Contributions Spéciales**

- **Beta Testing** : Testeurs early access
- **Translation** : Traduction dans de nouvelles langues
- **Design** : UI/UX et branding
- **Research** : Études de marché et ESG
- **Partnerships** : Mobile Money et entreprises

---

## 🎯 Roadmap Contribution

### 📅 **Prochaines Priorités**

1. **IA/ML Avancé** : Prédictions et recommandations
2. **Blockchain** : Transactions transparentes
3. **Voice Assistant** : Commandes vocales
4. **AR/VR** : Visualisations immersives
5. **IoT Integration** : Smart devices ESG

### 🚀 **Comment Proposer**

1. **Discuter** dans les issues avec tag `roadmap`
2. **Faire une proposition** détaillée
3. **Considérer l'impact** sur les utilisateurs
4. **Estimer l'effort** de développement
5. **Prioriser** selon la valeur ajoutée

---

## 🏆 Reconnaissance

### 🌟 **Types de Contributions**

- **Code** : Développement de fonctionnalités
- **Documentation** : Guides et tutoriels
- **Design** : UI/UX et branding
- **Testing** : QA et bug reports
- **Community** : Support et modération
- **Translation** : Localisation
- **Research** : Études et analyses

### 🎁 **Bénéfices**

- **Recognition** : Credits dans l'app et README
- **Beta Access** : Accès anticipé aux nouvelles features
- **Swag** : Merchandise FinTrace Green
- **Networking** : Connexion avec l'équipe et les partenaires
- **Opportunities** : Possibilités de collaboration et emploi

---

## 📞 Contacts & Support

### 🛠️ **Support Technique**

- **GitHub Issues** : Bugs et problèmes techniques
- **Discord** : Support communautaire
- **Email** : dev@fintrace.ci

### 🤝 **Partenariats**

- **Business** : business@fintrace.ci
- **API** : api@fintrace.ci
- **Research** : research@fintrace.ci

---

## 📜 License

En contribuant à FinTrace Green, vous acceptez que vos contributions soient sous la même [license MIT](LICENSE) que le projet.

---

## 🌱 Merci !

Votre contribution aide à construire une application qui peut :

- 💚 **Réduire l'impact écologique** de millions de personnes
- 💰 **Améliorer la santé financière** des Africains
- 🌍 **Créer un écosystème** de finance durable
- 🚀 **Inspirer d'autres** à développer des solutions ESG

**Chaque ligne de code, chaque idée, chaque test compte !**

---

*Rejoignez-nous pour construire l'avenir de la finance durable en Afrique* 🌱💚🌍

---

*FinTrace Green Contributing Guide*  
*Version 1.0.0-green*  
*Dernière mise à jour : 17 Mars 2026*

# 🚀 FinTrace - Gestion Financière Personnelle

**Version**: 1.0.0  
**Plateforme**: Flutter (iOS, Android, Web)  
**Marché**: Côte d'Ivoire

## 📋 Vue d'ensemble

FinTrace est une application mobile complète de gestion financière personnelle conçue spécifiquement pour le marché ivoirien. L'application centralise tous vos comptes financiers (banque, mobile money, espèces) dans une interface unique et intuitive.

## ✨ Fonctionnalités Principales

- ✅ **Authentification sécurisée** - Inscription et connexion
- ✅ **Dashboard centralisé** - Vue d'ensemble de tous vos comptes
- ✅ **Gestion des transactions** - Enregistrer revenus et dépenses
- ✅ **Catégorisation automatique** - IA pour classer les transactions
- ✅ **Budget planning** - Définir et suivre vos budgets
- ✅ **Analyses financières** - Graphiques et statistiques
- ✅ **Synchronisation mobile money** - Orange Money, MTN
- ✅ **Alertes personnalisées** - Notifications intelligentes

## 🏗️ Architecture du Projet

```
lib/
├── core/                      # Code partagé
│   ├── constants/            # Couleurs, textes, dimensions
│   ├── theme/                # Thème Material
│   └── utils/                # Utilitaires (logger, validator, snackbar)
├── data/                      # Couche données
│   ├── models/               # Modèles (User, Transaction)
│   ├── services/             # Services API & Local
│   └── repositories/         # Abstraction des données
├── presentation/             # Couche présentation
│   ├── screens/              # Écrans (Home, Auth, etc.)
│   ├── widgets/              # Widgets réutilisables
│   └── providers/            # État (Provider)
└── main.dart                 # Point d'entrée
```

## 🚀 Démarrage

### Prérequis
- Flutter 3.10+
- Dart 3.0+
- Android Studio ou Xcode
- Git

### Installation

1. **Cloner le projet**
```bash
git clone <repository-url>
cd fin_trace
```

2. **Installer les dépendances**
```bash
flutter pub get
```

3. **Configurer l'environnement**
```bash
# Modifier le fichier .env avec vos paramètres
cp .env.example .env
```

4. **Lancer l'application**
```bash
flutter run
```

## 📦 Dépendances Principales

### State Management
- **Provider**: Gestion d'état réactive

### Networking
- **Dio**: Client HTTP avec intercepteurs
- **http**: Requêtes HTTP basiques

### Storage
- **SharedPreferences**: Stockage clé-valeur
- **Hive**: Base de données NoSQL locale
- **SQLite**: Base de données relationnelle

### UI & UX
- **Google Fonts**: Typographie personnalisée
- **Flutter SVG**: Support des SVG

### Utilities
- **Logger**: Logging robuste
- **GoRouter**: Navigation déclarative
- **Intl**: Internationalisation

## 🎨 Thème & Design

L'application utilise Material Design 3 avec une palette de couleurs adaptée au marché ivoirien:

- **Primaire**: Indigo (#6366F1)
- **Secondaire**: Émeraude (#10B981)
- **Accent**: Ambré (#F59E0B)
- **Erreur**: Rouge (#EF4444)

## 🔐 Sécurité

- Authentification JWT
- Stockage sécurisé des tokens
- Validation des entrées
- Chiffrement des données sensibles
- HTTPS pour toutes les API

## 📱 Plateformes Supportées

- ✅ Android 6.0+
- ✅ iOS 12.0+
- ⏳ Web (en développement)
- ⏳ macOS (en développement)

## 🧪 Tests

```bash
# Lancer les tests unitaires
flutter test

# Lancer les tests d'intégration
flutter drive --target=test_driver/app.dart
```

## 📊 Structure des Données

### User
```dart
{
  id: String,
  email: String,
  fullName: String,
  phoneNumber: String?,
  profileImage: String?,
  createdAt: DateTime,
  updatedAt: DateTime
}
```

### Transaction
```dart
{
  id: String,
  userId: String,
  title: String,
  description: String,
  amount: double,
  type: enum(income|expense|transfer),
  category: String,
  source: String?,
  date: DateTime,
  createdAt: DateTime
}
```

## 🔄 Flux de l'Application

1. **Splash Screen** → Vérification de l'authentification
2. **Auth Screen** → Login/Signup
3. **Home Screen** → Dashboard avec navigation en bas
4. **Sub Screens** → Transactions, Budget, Analyse, Profil

## 🛠️ Commandes Utiles

```bash
# Générer les dépendances
flutter pub get

# Analyser le code
flutter analyze

# Formater le code
dart format lib/

# Générer les modèles (si utilisation de build_runner)
flutter pub run build_runner build

# Nettoyer et reconstruire
flutter clean
flutter pub get
flutter run
```

## 📝 Convention de Code

- Utiliser **camelCase** pour les variables et fonctions
- Utiliser **PascalCase** pour les classes et types
- Préfixer les variables privées avec `_`
- Commenter le code complexe
- Utiliser **const** pour les constructeurs immuables

## 🐛 Signaler des Bugs

Merci de signaler les bugs en créant une issue avec:
- Description du problème
- Étapes pour reproduire
- Résultat attendu vs. réel
- Version de Flutter utilisée

## 📞 Support

Pour toute question ou assistance:
- Email: konateelhadjiibrahim344@gmail.com
- Téléphone: +225 05 54 04 71 21

## 📄 Licence

Ce projet est licencié sous [Spécifier la licence]

---

**Dernière mise à jour**: January 2026  
**Maintaineur**: KONATE EL HADJI IBRAHIM

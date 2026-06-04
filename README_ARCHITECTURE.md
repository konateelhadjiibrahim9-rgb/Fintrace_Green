# FinTrace - Gestion Financière Personnelle

## Architecture du Projet

```
lib/
├── core/                      # Code partagé
│   ├── constants/
│   │   ├── app_colors.dart   # Palette de couleurs
│   │   └── app_strings.dart  # Textes et labels
│   ├── theme/
│   │   └── app_theme.dart    # Thème de l'application
│   └── utils/                # Utilitaires
├── data/                      # Couche données
│   ├── models/               # Modèles de données
│   ├── services/             # Services API
│   └── repositories/         # Repositories (abstraction)
├── presentation/             # Couche présentation
│   ├── screens/              # Écrans
│   ├── widgets/              # Widgets réutilisables
│   └── providers/            # État (Provider)
└── main.dart                 # Point d'entrée
```

## Structure d'Architecture

Le projet utilise une architecture en trois couches:
- **Data Layer**: Gère les données (API, local storage)
- **Domain Layer**: Logique métier (via repositories et providers)
- **Presentation Layer**: UI et navigation

## Dépendances Principales

- **Provider**: Gestion d'état
- **Dio**: Requêtes HTTP
- **Hive**: Base de données locale
- **GoRouter**: Navigation
- **Google Fonts**: Typographie

## Fonctionnalités Prévues

- ✅ Authentification
- ✅ Gestion des transactions
- ✅ Catégorisation automatique
- ✅ Budget planning
- ✅ Analyses financières
- ✅ Synchronisation mobile money
- ✅ Alertes personnalisées

---

**Démarrage**: `flutter pub get` suivi de `flutter run`

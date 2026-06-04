# Ressources Google Play Store - FinTrace Green

Ce dossier contient toutes les ressources nécessaires pour publier l'application sur le Google Play Store.

## Structure des Ressources

```
play_store_assets/
├── icons/
│   ├── ic_launcher_512x512.png      # Icône haute résolution (512x512)
│   └── ic_launcher_foreground.png    # Icône adaptive foreground
├── screenshots/
│   ├── phone/                        # Captures d'écran téléphone
│   │   ├── 1_welcome.png            # 1080x1920 ou 1080x2160
│   │   ├── 2_dashboard.png
│   │   ├── 3_transactions.png
│   │   ├── 4_analytics.png
│   │   ├── 5_budget.png
│   │   └── 6_profile.png
│   ├── tablet_7inch/                 # Tablettes 7 pouces
│   └── tablet_10inch/                  # Tablettes 10 pouces
├── feature_graphic/
│   └── feature_graphic_1024x500.png   # Bannière (1024x500)
└── store_listing/
    ├── title.txt                      # Titre (50 caractères max)
    ├── short_description.txt          # Résumé court (80 caractères max)
    ├── full_description.txt           # Description complète (4000 caractères max)
    └── changelog.txt                  # Notes de version
```

## Spécifications Techniques

### Icône de l'Application
- **Format** : PNG 32-bit
- **Dimensions** : 512 x 512 pixels
- **Taille max** : 1 Mo
- **Arrière-plan** : Recommandé transparent ou couleur unie

### Captures d'Écran (Téléphone)
- **Formats acceptés** : JPEG ou PNG 24-bit
- **Ratio** : 16:9, 18:9, 19:9, 19.5:9, 20:9
- **Dimensions minimales** : 1080x1920 pixels
- **Dimensions maximales** : 3840x2160 pixels
- **Max 8 screenshots** par type d'appareil

### Feature Graphic (Bannière)
- **Format** : PNG ou JPEG
- **Dimensions** : 1024 x 500 pixels
- **Taille max** : 1 Mo
- **Zone sécurisée** : Gardez le texte/logo dans le centre 800x400

## Conseils de Design

### Feature Graphic
- Utilisez le vert FinTrace (#4CAF50) comme couleur dominante
- Incluez le logo et le nom "FinTrace Green"
- Ajoutez un tagline court : "Votre finance, simplifiée"
- Évitez le texte dans les 20% des bords (zone de coupe)

### Screenshots
- Montrez les fonctionnalités principales dans l'ordre :
  1. Onboarding/Welcome
  2. Tableau de bord
  3. Transactions
  4. Analyses/Budget
  5. Mobile Money
  6. Profil/Paramètres
- Utilisez des données de démonstration réalistes
- Ajoutez du texte explicatif si nécessaire (localisé en français)

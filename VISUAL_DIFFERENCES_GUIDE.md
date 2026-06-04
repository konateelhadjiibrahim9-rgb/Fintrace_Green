# Guide des Différences Visuelles - Mode Gratuit vs Premium

Ce document décrit toutes les différences visuelles entre le mode gratuit et le mode Premium dans l'application FinTrace.

## 🎨 Vue d'ensemble

L'application utilise un système de thèmes visuels distinct pour différencier clairement l'expérience utilisateur entre le mode gratuit et le mode Premium.

---

## 📱 Différences par Écran

### 1. **AppBar (Barre de navigation)**

#### Mode Gratuit
- Couleur : Bleu standard (`AppColors.primaryColor`)
- Badge : "GRATUIT" avec icône de cadenas 🔒
- Style : Simple, sans gradient
- Élévation : 2

#### Mode Premium
- Couleur : Gradient doré (Or → Orange)
- Badge : "PREMIUM ⭐" ou "ESSAI (X j) ⭐"
- Style : Gradient luxueux avec effet brillant
- Élévation : 4
- Ombre dorée subtile

**Code d'utilisation :**
```dart
// Remplace automatiquement AppBar standard
PremiumAwareAppBar(
  title: 'Mon Écran',
  actions: [...],
)
```

---

### 2. **Écran d'Accueil (Dashboard)**

#### Mode Gratuit
- Bannière d'upgrade visible en haut
- Message : "Essai gratuit de 15 jours - Débloquez toutes les fonctionnalités"
- Couleur : Gradient doré attractif
- Action : Redirige vers l'écran Premium
- Cards standards avec ombre simple

#### Mode Premium
- Pas de bannière d'upgrade
- Cards avec bordure dorée subtile
- Effet shimmer sur certains éléments
- Badge Premium visible dans l'AppBar

**Bannière d'upgrade :**
```dart
const UpgradeBanner(
  message: 'Essai gratuit de 15 jours - Débloquez toutes les fonctionnalités',
)
```

---

### 3. **Écran de Profil**

#### Mode Gratuit
- AppBar standard avec badge "GRATUIT"
- Sections verrouillées avec icône de cadenas
- Overlay sombre sur les fonctionnalités Premium
- Bouton "Passer à Premium" visible

#### Mode Premium
- AppBar avec gradient doré et badge "PREMIUM"
- Toutes les sections débloquées
- Pas d'overlay de verrouillage
- Indicateur de jours restants si en essai

---

### 4. **Cards et Conteneurs**

#### Mode Gratuit
```dart
PremiumTheme.buildFreeCard(
  child: Widget,
  padding: EdgeInsets,
  margin: EdgeInsets,
)
```
- Fond blanc simple
- Ombre grise légère
- Bordure : Aucune
- Rayon : 12px

#### Mode Premium
```dart
PremiumTheme.buildPremiumCard(
  child: Widget,
  padding: EdgeInsets,
  margin: EdgeInsets,
)
```
- Fond blanc avec bordure dorée (2px)
- Ombre dorée avec blur
- Gradient doré subtil en arrière-plan
- Rayon : 16px
- Effet shimmer optionnel

**Widget automatique :**
```dart
PremiumAwareCard(
  child: Widget,
  // S'adapte automatiquement au statut
)
```

---

## 🔒 Fonctionnalités Verrouillées

### Overlay de Verrouillage

Pour les utilisateurs gratuits, certaines fonctionnalités affichent un overlay :

```dart
LockedFeature(
  isLocked: true,
  child: MyFeatureWidget(),
)
```

**Apparence :**
- Fond noir semi-transparent (70%)
- Icône de cadenas blanche au centre
- Texte "Fonctionnalité Premium"
- Bouton "Passer à Premium" doré

---

## 🎯 Badges et Indicateurs

### Badge Premium

**Dans l'AppBar :**
- Fond : Gradient doré
- Icône : Étoile blanche ⭐
- Texte : "PREMIUM" ou "ESSAI (X j)"
- Ombre : Dorée avec blur

**Standalone :**
```dart
const PremiumBadgeWidget()
// S'affiche uniquement si l'utilisateur est Premium
```

### Badge Gratuit

**Dans l'AppBar :**
- Fond : Gris (#6C757D)
- Icône : Cadenas 🔒
- Texte : "GRATUIT"
- Pas d'ombre

---

## 🌈 Palette de Couleurs

### Couleurs Premium
```dart
PremiumTheme.premiumGold          // #FFD700 (Or)
PremiumTheme.premiumGoldDark      // #B8860B (Or foncé)
PremiumTheme.premiumGradientStart // #FFD700
PremiumTheme.premiumGradientEnd   // #FFA500 (Orange)
```

### Couleurs Mode Gratuit
```dart
PremiumTheme.freeModePrimary      // #6C757D (Gris)
PremiumTheme.freeModeSecondary    // #9E9E9E (Gris clair)
```

---

## 📋 Liste de Fonctionnalités

Utilisez `FeatureList` pour afficher des fonctionnalités avec indicateurs de verrouillage :

```dart
FeatureList(
  features: [
    FeatureItem(
      title: 'Analyses IA',
      subtitle: 'Prédictions et insights',
      icon: Icons.psychology,
      isPremiumOnly: true,
      onTap: () => navigateToAI(),
    ),
    FeatureItem(
      title: 'Transactions',
      icon: Icons.swap_horiz,
      isPremiumOnly: false,
      onTap: () => navigateToTransactions(),
    ),
  ],
)
```

**Rendu :**
- Fonctionnalité gratuite : Icône colorée, texte normal, cliquable
- Fonctionnalité Premium verrouillée : Icône grise avec cadenas, texte gris, bouton "Débloquer"

---

## 🎁 Bannière d'Upgrade

### Pour Utilisateurs Gratuits

```dart
const UpgradeBanner(
  message: 'Message personnalisé',
)
```

**Apparence :**
- Gradient doré attractif
- Icône étoile dans un cercle blanc
- Titre : "Passez à Premium"
- Message personnalisable
- Flèche de navigation
- Ombre dorée
- Cliquable → Redirige vers `/premium`

**Comportement :**
- Visible uniquement pour les utilisateurs gratuits
- Masqué automatiquement pour les utilisateurs Premium
- Animation au tap

---

## 🔄 Widgets Adaptatifs

### PremiumAwareWidget

Widget générique qui s'adapte au statut :

```dart
PremiumAwareWidget(
  builder: (context, isPremium) {
    if (isPremium) {
      return PremiumContent();
    }
    return FreeContent();
  },
)
```

---

## 📊 Comparaison Visuelle

| Élément | Mode Gratuit | Mode Premium |
|---------|--------------|--------------|
| **AppBar** | Bleu standard | Gradient doré |
| **Badge** | "GRATUIT" 🔒 | "PREMIUM" ⭐ |
| **Cards** | Blanches simples | Bordure dorée |
| **Ombres** | Grises légères | Dorées prononcées |
| **Bannière** | Upgrade visible | Masquée |
| **Fonctionnalités** | Certaines verrouillées | Toutes débloquées |
| **Overlay** | Sur fonctions Premium | Aucun |
| **Gradient** | Aucun | Doré partout |
| **Effet shimmer** | Non | Oui (optionnel) |

---

## 🎨 Exemples d'Implémentation

### Écran avec AppBar Premium-aware

```dart
class MyScreen extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: const PremiumAwareAppBar(
        title: 'Mon Écran',
      ),
      body: Column(
        children: [
          // Bannière pour utilisateurs gratuits
          const UpgradeBanner(
            message: 'Débloquez cette fonctionnalité',
          ),
          
          // Card adaptative
          PremiumAwareCard(
            child: Text('Contenu'),
          ),
          
          // Fonctionnalité verrouillée
          LockedFeature(
            isLocked: true,
            child: AdvancedAnalytics(),
          ),
        ],
      ),
    );
  }
}
```

### Liste de Fonctionnalités

```dart
FeatureList(
  features: [
    FeatureItem(
      title: 'Dashboard',
      icon: Icons.home,
      isPremiumOnly: false,
    ),
    FeatureItem(
      title: 'Analyses IA',
      subtitle: 'Prédictions intelligentes',
      icon: Icons.psychology,
      isPremiumOnly: true,
    ),
    FeatureItem(
      title: 'Export PDF',
      icon: Icons.picture_as_pdf,
      isPremiumOnly: true,
    ),
  ],
)
```

---

## 🔧 Configuration

### Activer le Système de Thèmes

Le système est automatiquement actif. Il utilise les providers Riverpod :

- `isPremiumUserProvider` - Statut Premium de l'utilisateur
- `userSubscriptionProvider` - Détails de l'abonnement

### Personnaliser les Couleurs

Modifiez `lib/core/theme/premium_theme.dart` :

```dart
class PremiumTheme {
  static const Color premiumGold = Color(0xFFFFD700);
  // Changez cette couleur pour personnaliser
}
```

---

## ✅ Checklist d'Implémentation

Pour ajouter le système Premium à un nouvel écran :

- [ ] Importer `premium_aware_widget.dart`
- [ ] Remplacer `AppBar` par `PremiumAwareAppBar`
- [ ] Ajouter `UpgradeBanner` si pertinent
- [ ] Utiliser `PremiumAwareCard` pour les cards
- [ ] Envelopper les fonctionnalités Premium dans `LockedFeature`
- [ ] Tester en mode gratuit et Premium
- [ ] Vérifier l'affichage du badge
- [ ] Tester la navigation vers `/premium`

---

## 🎯 Bonnes Pratiques

1. **Cohérence** : Utilisez toujours `PremiumAwareAppBar` pour la cohérence
2. **Clarté** : Indiquez clairement les fonctionnalités verrouillées
3. **Incitation** : Utilisez `UpgradeBanner` stratégiquement
4. **Performance** : Les widgets s'adaptent automatiquement via Riverpod
5. **UX** : Ne frustrez pas l'utilisateur, montrez la valeur Premium

---

## 🐛 Dépannage

### Le badge ne s'affiche pas
- Vérifiez que `isPremiumUserProvider` retourne la bonne valeur
- Assurez-vous que l'utilisateur est connecté

### Les couleurs ne changent pas
- Vérifiez l'import de `premium_theme.dart`
- Redémarrez l'application (hot reload peut ne pas suffire)

### L'overlay de verrouillage ne fonctionne pas
- Vérifiez que `isLocked` est bien `true`
- Assurez-vous que `isPremiumUserProvider` est accessible

---

## 📱 Aperçu Visuel

### Mode Gratuit
```
┌─────────────────────────────┐
│ FinTrace        [GRATUIT 🔒]│ ← AppBar gris/bleu
├─────────────────────────────┤
│ ┌─────────────────────────┐ │
│ │ ⭐ Passez à Premium     │ │ ← Bannière dorée
│ │ Essai gratuit 15 jours →│ │
│ └─────────────────────────┘ │
│                             │
│ ┌─────────────────────────┐ │
│ │ Solde: 50 000 FCFA      │ │ ← Card simple
│ └─────────────────────────┘ │
│                             │
│ ┌─────────────────────────┐ │
│ │ 🔒 Analyses IA          │ │ ← Verrouillé
│ │ [Passer à Premium]      │ │
│ └─────────────────────────┘ │
└─────────────────────────────┘
```

### Mode Premium
```
┌─────────────────────────────┐
│ FinTrace    [PREMIUM ⭐ 12j]│ ← AppBar doré
├─────────────────────────────┤
│                             │ ← Pas de bannière
│ ┌─────────────────────────┐ │
│ │ Solde: 50 000 FCFA      │ │ ← Card avec bordure dorée
│ │                         │ │
│ └─────────────────────────┘ │
│                             │
│ ┌─────────────────────────┐ │
│ │ ⭐ Analyses IA           │ │ ← Débloqué
│ │ Prédictions actives     │ │
│ └─────────────────────────┘ │
└─────────────────────────────┘
```

---

**Dernière mise à jour** : 11 février 2026  
**Version** : 1.0.0  
**Période d'essai** : 15 jours

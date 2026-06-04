# Guide Premium - Essai Gratuit de 3 Jours

Ce guide explique comment fonctionne le système Premium avec l'essai gratuit de 3 jours dans l'application FinTrace.

## 🎁 Essai Gratuit de 3 Jours

### Caractéristiques de l'essai

- **Durée** : 3 jours complets
- **Accès** : Toutes les fonctionnalités Premium
- **Carte bancaire** : Non requise
- **Annulation** : Automatique à la fin de l'essai
- **Activation** : Immédiate et simple

### Comment démarrer l'essai gratuit

1. **Via l'interface** :
   - Allez dans **Profil** → **Abonnement & Offres** → **Premium**
   - Cliquez sur le bouton **🎁 Commencer l'essai gratuit (3 jours)**
   - Confirmez dans le dialogue qui s'affiche
   - Profitez immédiatement de toutes les fonctionnalités Premium !

2. **Programmatiquement** :
```dart
// Dans un ConsumerWidget avec PremiumTrialHandler mixin
await handleStartTrial(
  tier: SubscriptionTier.premium,
  onSuccess: () {
    // Essai activé avec succès
  },
  onError: () {
    // Erreur lors de l'activation
  },
);
```

### Dialogue de confirmation

Lors du démarrage de l'essai, l'utilisateur voit un dialogue informatif avec :

✅ **Aucune carte requise** - Pas besoin de moyen de paiement  
✅ **Annulation automatique** - Retour automatique au plan gratuit après 3 jours  
✅ **Accès immédiat** - Toutes les fonctionnalités débloquées instantanément  

### Banner d'essai actif

Pendant la période d'essai, un banner coloré s'affiche en haut de l'écran Premium :

```
🎉 Essai Premium actif
Il vous reste X jours et Y heures
Fin de l'essai : [Date et heure]
```

---

## 💎 Fonctionnalités Premium

### Incluses dans Premium

- ✅ **Transactions illimitées**
- ✅ **Comptes illimités**
- ✅ **Analyses avancées avec IA**
- ✅ **Export de données** (CSV, PDF)
- ✅ **Support prioritaire**
- ✅ **Synchronisation Mobile Money**
- ✅ **Offres partenaires exclusives**
- ✅ **Rapports personnalisés**
- ✅ **Prédictions financières**
- ✅ **Alertes intelligentes**

### Incluses dans Enterprise (en plus de Premium)

- ✅ **Multi-utilisateurs**
- ✅ **API d'intégration**
- ✅ **Gestion d'équipe**
- ✅ **Support dédié**

---

## 💳 Abonnement après l'essai

### Options d'abonnement

**Premium** :
- **Mensuel** : 5 000 FCFA/mois
- **Annuel** : 50 000 FCFA/an (économisez 2 mois)

**Enterprise** :
- **Mensuel** : 15 000 FCFA/mois
- **Annuel** : 150 000 FCFA/an (économisez 2 mois)

### Comment s'abonner

1. **Après l'essai** :
   - À la fin des 3 jours, vous recevrez une notification
   - Retournez sur la page Premium
   - Cliquez sur **S'abonner directement**
   - Ajoutez un moyen de paiement si nécessaire
   - Confirmez votre abonnement

2. **Pendant l'essai** :
   - Vous pouvez vous abonner à tout moment pendant l'essai
   - Votre essai sera converti en abonnement payant
   - Aucune interruption de service

---

## 🔄 Gestion de l'abonnement

### Vérifier le statut de l'abonnement

```dart
// Dans un ConsumerWidget
final subscription = ref.watch(userSubscriptionProvider);
final isPremium = ref.watch(isPremiumUserProvider);

subscription.when(
  data: (sub) {
    if (sub == null) {
      // Pas d'abonnement
    } else if (sub.isInTrial) {
      // En période d'essai
      final daysRemaining = sub.trialEndDate!.difference(DateTime.now()).inDays;
    } else if (sub.isActive) {
      // Abonnement actif
    }
  },
  loading: () => CircularProgressIndicator(),
  error: (e, st) => Text('Erreur'),
);
```

### Annuler l'abonnement

1. Allez dans **Profil** → **Premium**
2. Si vous avez un abonnement actif, cliquez sur **Annuler l'abonnement**
3. Confirmez l'annulation
4. Votre abonnement restera actif jusqu'à la fin de la période payée

### Renouvellement automatique

- **Activé par défaut** lors de la souscription
- Peut être désactivé dans les paramètres de l'abonnement
- Notification envoyée 3 jours avant le renouvellement

---

## 🛡️ Sécurité et confidentialité

### Protection des données

- Toutes les données d'abonnement sont chiffrées
- Les informations de paiement sont traitées de manière sécurisée
- Conformité RGPD

### Règles Firestore

Les abonnements sont protégés par des règles strictes :

```javascript
match /subscriptions/{subscriptionId} {
  // Lecture : uniquement le propriétaire
  allow read: if request.auth.uid == resource.data.userId;
  
  // Création : uniquement pour soi-même
  allow create: if request.auth.uid == request.resource.data.userId;
  
  // Mise à jour : uniquement le propriétaire
  allow update: if request.auth.uid == resource.data.userId;
  
  // Suppression : interdite
  allow delete: if false;
}
```

---

## 🔧 Implémentation technique

### Modèle d'abonnement

```dart
class SubscriptionModel {
  final String id;
  final String userId;
  final SubscriptionTier tier;        // free, premium, enterprise
  final SubscriptionStatus status;    // active, expired, cancelled, trial
  final DateTime startDate;
  final DateTime? endDate;
  final DateTime? trialEndDate;       // Date de fin de l'essai
  final double price;
  final String currency;
  final bool autoRenew;
  final Map<String, dynamic> features;
  
  bool get isInTrial => status == SubscriptionStatus.trial && 
                        trialEndDate != null && 
                        trialEndDate!.isAfter(DateTime.now());
}
```

### Repository

```dart
class SubscriptionRepository {
  // Démarrer un essai gratuit de 3 jours
  Future<SubscriptionModel> startTrial(String userId, SubscriptionTier tier) async {
    final trialEndDate = DateTime.now().add(const Duration(days: 3));
    
    final subscription = SubscriptionModel(
      userId: userId,
      tier: tier,
      status: SubscriptionStatus.trial,
      trialEndDate: trialEndDate,
      price: 0,
      autoRenew: false,
      features: plan.featureFlags,
    );
    
    return await _firestore.collection('subscriptions').add(subscription);
  }
}
```

### Mixin PremiumTrialHandler

Le mixin `PremiumTrialHandler` fournit des méthodes réutilisables :

- `handleStartTrial()` - Démarre l'essai avec confirmation
- `buildTrialBanner()` - Affiche le banner d'essai actif
- Gestion automatique de l'état de traitement
- Callbacks pour succès et erreur

---

## 📊 Statistiques et suivi

### Métriques à suivre

- Nombre d'essais démarrés
- Taux de conversion essai → abonnement payant
- Durée moyenne d'utilisation pendant l'essai
- Fonctionnalités les plus utilisées pendant l'essai
- Taux d'annulation après l'essai

### Analytics recommandés

```dart
// Lors du démarrage de l'essai
analytics.logEvent(
  name: 'trial_started',
  parameters: {
    'tier': tier.name,
    'user_id': userId,
    'timestamp': DateTime.now().toIso8601String(),
  },
);

// Lors de la conversion en abonnement payant
analytics.logEvent(
  name: 'trial_converted',
  parameters: {
    'tier': tier.name,
    'plan_type': isYearly ? 'yearly' : 'monthly',
    'price': price,
  },
);
```

---

## 🎯 Bonnes pratiques

### Pour les utilisateurs

1. **Testez toutes les fonctionnalités** pendant l'essai
2. **Configurez vos préférences** dès le début
3. **Explorez les analyses IA** pour voir la valeur ajoutée
4. **Décidez avant la fin** de l'essai si vous souhaitez continuer

### Pour les développeurs

1. **Vérifiez toujours** le statut de l'abonnement avant d'accéder aux fonctionnalités Premium
2. **Utilisez les providers** pour un accès réactif au statut
3. **Gérez les cas limites** (essai expiré, paiement échoué, etc.)
4. **Testez la transition** essai → abonnement payant
5. **Loggez les événements** importants pour le suivi

---

## 🐛 Dépannage

### L'essai ne démarre pas

- Vérifiez que l'utilisateur est connecté
- Assurez-vous qu'il n'a pas déjà un abonnement actif
- Vérifiez les logs Firestore pour les erreurs de permissions

### Le banner d'essai ne s'affiche pas

- Vérifiez que `subscription.isInTrial` retourne `true`
- Assurez-vous que `trialEndDate` est défini et dans le futur
- Rafraîchissez le provider : `ref.invalidate(userSubscriptionProvider)`

### Les fonctionnalités Premium ne sont pas débloquées

- Vérifiez `isPremiumUserProvider`
- Assurez-vous que les feature flags sont correctement définis
- Vérifiez que le statut est `trial` ou `active`

---

## 📞 Support

Pour toute question ou problème concernant le système Premium :

1. Consultez d'abord ce guide
2. Vérifiez les logs de l'application
3. Testez avec un compte de test
4. Contactez l'équipe de développement si nécessaire

---

## 🚀 Prochaines étapes

### Améliorations futures

- [ ] Notifications push pour la fin de l'essai
- [ ] Email de rappel 1 jour avant la fin
- [ ] Offres spéciales pour convertir les essais
- [ ] Programme de parrainage
- [ ] Badges et récompenses pour les utilisateurs Premium
- [ ] Statistiques d'utilisation détaillées
- [ ] Comparaison avant/après Premium

### Intégrations possibles

- [ ] Apple Pay / Google Pay
- [ ] PayPal
- [ ] Stripe
- [ ] Mobile Money (Orange Money, MTN Mobile Money, Moov Money)
- [ ] Cartes bancaires locales

---

**Dernière mise à jour** : 11 février 2026  
**Version** : 1.0.0  
**Période d'essai** : 3 jours

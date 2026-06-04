# Guide de Désabonnement Premium

Ce guide explique comment les utilisateurs peuvent se désabonner du mode Premium et revenir au mode gratuit dans l'application FinTrace.

## 🔄 Vue d'ensemble

Les utilisateurs Premium (abonnement payant ou essai gratuit) peuvent à tout moment décider de revenir au mode gratuit. Le système offre deux options :

1. **Désabonnement complet** - Retour immédiat au mode gratuit
2. **Désactivation du renouvellement** - Garder Premium jusqu'à la fin de la période payée

---

## 📱 Comment se désabonner

### **Option 1 : Revenir au mode gratuit (Désabonnement immédiat)**

#### Étapes pour l'utilisateur :

1. Ouvrir l'application FinTrace
2. Aller dans **Profil** → **Abonnement & Offres** → **Premium**
3. Faire défiler jusqu'en bas de l'écran
4. Cliquer sur le bouton **"Revenir au mode gratuit"** (bouton orange)
5. Lire attentivement le dialogue de confirmation
6. Cliquer sur **"Confirmer le désabonnement"**

#### Ce qui se passe :

- ✅ Désabonnement **immédiat**
- ✅ Retour au mode gratuit **instantané**
- ✅ L'abonnement est marqué comme "annulé" dans Firestore
- ✅ Badge "GRATUIT 🔒" s'affiche dans l'AppBar
- ✅ Bannière d'upgrade réapparaît
- ✅ Fonctionnalités Premium verrouillées

#### Dialogue de confirmation :

Le dialogue affiche :
- ⚠️ Titre : "Revenir au mode gratuit"
- 📋 Liste des fonctionnalités perdues :
  - ❌ Analyses IA avancées
  - ❌ Prédictions financières
  - ❌ Export de données
  - ❌ Synchronisation Mobile Money
  - ❌ Offres partenaires exclusives
  - ❌ Support prioritaire
- ℹ️ Information : "Vous pourrez toujours réactiver Premium plus tard"
- 🔘 Boutons : "Annuler" ou "Confirmer le désabonnement"

---

### **Option 2 : Désactiver le renouvellement automatique**

#### Étapes pour l'utilisateur :

1. Ouvrir l'application FinTrace
2. Aller dans **Profil** → **Premium**
3. Cliquer sur **"Désactiver le renouvellement automatique"** (bouton rouge)
4. Confirmer dans le dialogue

#### Ce qui se passe :

- ✅ Le renouvellement automatique est **désactivé**
- ✅ L'utilisateur **garde** l'accès Premium jusqu'à la fin de la période payée
- ✅ Après la date de fin, retour automatique au mode gratuit
- ✅ Aucun prélèvement futur

**Note :** Cette option n'est visible que pour les abonnements avec renouvellement automatique activé.

---

## 💻 Implémentation Technique

### Architecture

```
┌─────────────────────────────────────┐
│  PremiumScreen (UI)                 │
│  - Bouton "Revenir au mode gratuit"│
│  - Dialogue de confirmation         │
└──────────────┬──────────────────────┘
               │
               ▼
┌─────────────────────────────────────┐
│  SubscriptionNotifier (Provider)    │
│  - unsubscribeAndReturnToFree()     │
└──────────────┬──────────────────────┘
               │
               ▼
┌─────────────────────────────────────┐
│  SubscriptionRepository             │
│  - unsubscribeAndReturnToFree()     │
│  - Mise à jour Firestore            │
└─────────────────────────────────────┘
```

### Méthode Repository

**Fichier :** `lib/data/repositories/subscription_repository.dart`

```dart
Future<void> unsubscribeAndReturnToFree(String userId) async {
  try {
    // Récupérer tous les abonnements actifs
    final querySnapshot = await _firestore
        .collection('subscriptions')
        .where('userId', isEqualTo: userId)
        .where('status', whereIn: [
          SubscriptionStatus.active.name,
          SubscriptionStatus.trial.name,
        ])
        .get();

    if (querySnapshot.docs.isEmpty) {
      return; // Aucun abonnement actif
    }

    // Annuler tous les abonnements actifs
    for (final doc in querySnapshot.docs) {
      await doc.reference.update({
        'status': SubscriptionStatus.cancelled.name,
        'autoRenew': false,
        'endDate': Timestamp.fromDate(DateTime.now()),
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      });
    }
  } catch (e) {
    rethrow;
  }
}
```

### Méthode Provider

**Fichier :** `lib/presentation/providers/subscription_provider.dart`

```dart
class SubscriptionNotifier extends StateNotifier<AsyncValue<SubscriptionModel?>> {
  Future<void> unsubscribeAndReturnToFree() async {
    try {
      await _repository.unsubscribeAndReturnToFree(userId);
      // Mettre à jour l'état pour refléter qu'il n'y a plus d'abonnement
      state = const AsyncValue.data(null);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      rethrow;
    }
  }
}
```

### Interface Utilisateur

**Fichier :** `lib/presentation/screens/premium/premium_screen.dart`

**Bouton de désabonnement :**
```dart
OutlinedButton.icon(
  onPressed: _handleUnsubscribe,
  icon: const Icon(Icons.arrow_back),
  label: const Text('Revenir au mode gratuit'),
  style: OutlinedButton.styleFrom(
    foregroundColor: Colors.orange,
    side: const BorderSide(color: Colors.orange, width: 2),
  ),
)
```

**Méthode de gestion :**
```dart
Future<void> _handleUnsubscribe() async {
  // 1. Afficher dialogue de confirmation
  final confirmed = await showDialog<bool>(...);
  
  if (confirmed != true) return;
  
  // 2. Désabonner l'utilisateur
  await ref
      .read(subscriptionNotifierProvider(user.uid).notifier)
      .unsubscribeAndReturnToFree();
  
  // 3. Afficher message de succès
  AppSnackbar.showSuccess(
    context,
    'Vous êtes revenu au mode gratuit. Vous pouvez réactiver Premium à tout moment !',
  );
  
  // 4. Rafraîchir l'état
  ref.invalidate(userSubscriptionProvider);
}
```

---

## 🔒 Sécurité et Règles Firestore

### Règles de sécurité

Les règles Firestore doivent permettre aux utilisateurs de modifier leurs propres abonnements :

```javascript
match /subscriptions/{subscriptionId} {
  // L'utilisateur peut lire son propre abonnement
  allow read: if request.auth.uid == resource.data.userId;
  
  // L'utilisateur peut créer un abonnement pour lui-même
  allow create: if request.auth.uid == request.resource.data.userId;
  
  // L'utilisateur peut mettre à jour son propre abonnement
  // (pour le désabonnement)
  allow update: if request.auth.uid == resource.data.userId
                && request.resource.data.userId == resource.data.userId;
  
  // Suppression interdite
  allow delete: if false;
}
```

---

## 📊 Données Firestore

### Structure avant désabonnement

```json
{
  "id": "sub_123",
  "userId": "user_456",
  "tier": "premium",
  "status": "active",  // ou "trial"
  "startDate": "2026-02-01T00:00:00Z",
  "endDate": "2026-03-01T00:00:00Z",
  "trialEndDate": null,
  "price": 5000,
  "currency": "XOF",
  "autoRenew": true,
  "features": {...},
  "createdAt": "2026-02-01T00:00:00Z",
  "updatedAt": "2026-02-01T00:00:00Z"
}
```

### Structure après désabonnement

```json
{
  "id": "sub_123",
  "userId": "user_456",
  "tier": "premium",
  "status": "cancelled",  // ✅ Changé
  "startDate": "2026-02-01T00:00:00Z",
  "endDate": "2026-02-11T16:30:00Z",  // ✅ Date actuelle
  "trialEndDate": null,
  "price": 5000,
  "currency": "XOF",
  "autoRenew": false,  // ✅ Désactivé
  "features": {...},
  "createdAt": "2026-02-01T00:00:00Z",
  "updatedAt": "2026-02-11T16:30:00Z"  // ✅ Mis à jour
}
```

---

## 🎯 Comportement de l'Application

### Avant le désabonnement (Mode Premium)

| Élément | État |
|---------|------|
| **AppBar** | Gradient doré avec badge "PREMIUM ⭐" |
| **Bannière d'upgrade** | Masquée |
| **Fonctionnalités** | Toutes débloquées |
| **Analyses IA** | Accessibles |
| **Export de données** | Disponible |
| **Support** | Prioritaire |

### Après le désabonnement (Mode Gratuit)

| Élément | État |
|---------|------|
| **AppBar** | Bleu standard avec badge "GRATUIT 🔒" |
| **Bannière d'upgrade** | Visible |
| **Fonctionnalités Premium** | Verrouillées avec overlay |
| **Analyses IA** | Verrouillées |
| **Export de données** | Indisponible |
| **Support** | Standard |

---

## 🔄 Réactivation Premium

### Comment réactiver Premium

Après un désabonnement, l'utilisateur peut réactiver Premium à tout moment :

1. **Nouvel essai gratuit** :
   - Si l'utilisateur n'a jamais utilisé l'essai gratuit
   - Cliquer sur "Commencer l'essai gratuit (15 jours)"

2. **Abonnement direct** :
   - Cliquer sur "S'abonner directement"
   - Choisir un plan (Mensuel ou Annuel)
   - Ajouter un moyen de paiement
   - Confirmer l'abonnement

### Historique des abonnements

Les anciens abonnements annulés restent dans Firestore avec `status: "cancelled"`. Cela permet de :
- Garder un historique des abonnements
- Analyser les taux de désabonnement
- Offrir des promotions de réactivation

---

## 📈 Analytics et Suivi

### Événements à tracker

```dart
// Lors du désabonnement
analytics.logEvent(
  name: 'subscription_cancelled',
  parameters: {
    'user_id': userId,
    'tier': subscription.tier.name,
    'was_trial': subscription.isInTrial,
    'days_subscribed': daysSinceStart,
    'reason': 'user_initiated',
    'timestamp': DateTime.now().toIso8601String(),
  },
);

// Lors de la réactivation
analytics.logEvent(
  name: 'subscription_reactivated',
  parameters: {
    'user_id': userId,
    'new_tier': tier.name,
    'days_since_cancellation': daysSinceCancellation,
  },
);
```

### Métriques importantes

- **Taux de désabonnement** (Churn rate)
- **Durée moyenne d'abonnement** avant désabonnement
- **Taux de réactivation** après désabonnement
- **Raisons de désabonnement** (si collectées)
- **Conversion essai → payant** vs **Désabonnement essai**

---

## ⚠️ Cas Particuliers

### Désabonnement pendant l'essai gratuit

- L'essai est **immédiatement annulé**
- Pas de remboursement nécessaire (gratuit)
- L'utilisateur **ne peut pas** redémarrer un nouvel essai
- Retour au mode gratuit instantané

### Désabonnement d'un abonnement payant

- L'abonnement est **immédiatement annulé**
- **Pas de remboursement** pour la période restante
- Message clair dans le dialogue de confirmation
- L'utilisateur peut choisir de désactiver le renouvellement à la place

### Désabonnement avec renouvellement automatique

- Deux options proposées :
  1. **Désabonnement immédiat** (perte d'accès immédiate)
  2. **Désactivation du renouvellement** (garde l'accès jusqu'à la fin)

---

## 🎨 Messages Utilisateur

### Message de succès

```
"Vous êtes revenu au mode gratuit. Vous pouvez réactiver Premium à tout moment !"
```

### Message d'erreur

```
"Erreur lors du désabonnement"
```

### Dialogue de confirmation

**Titre :**
```
⚠️ Revenir au mode gratuit
```

**Question principale :**
```
Êtes-vous sûr de vouloir vous désabonner et revenir au mode gratuit ?
```

**Liste des pertes :**
```
Vous perdrez immédiatement l'accès à :
❌ Analyses IA avancées
❌ Prédictions financières
❌ Export de données
❌ Synchronisation Mobile Money
❌ Offres partenaires exclusives
❌ Support prioritaire
```

**Note rassurante :**
```
ℹ️ Vous pourrez toujours réactiver Premium plus tard
```

---

## 🧪 Tests

### Scénarios de test

1. **Test de désabonnement basique**
   - Utilisateur Premium actif
   - Clic sur "Revenir au mode gratuit"
   - Confirmation
   - Vérification du retour au mode gratuit

2. **Test d'annulation du dialogue**
   - Clic sur "Revenir au mode gratuit"
   - Clic sur "Annuler" dans le dialogue
   - Vérification que rien ne change

3. **Test de désabonnement pendant l'essai**
   - Utilisateur en essai gratuit
   - Désabonnement
   - Vérification de l'annulation de l'essai

4. **Test de réactivation après désabonnement**
   - Désabonnement
   - Tentative de réactivation
   - Vérification de la création d'un nouvel abonnement

5. **Test de désactivation du renouvellement**
   - Abonnement avec autoRenew = true
   - Désactivation du renouvellement
   - Vérification que l'accès reste actif

### Checklist de test

- [ ] Le bouton "Revenir au mode gratuit" est visible pour les utilisateurs Premium
- [ ] Le dialogue de confirmation s'affiche correctement
- [ ] La liste des fonctionnalités perdues est complète
- [ ] L'annulation du dialogue ne change rien
- [ ] Le désabonnement met à jour Firestore correctement
- [ ] L'état de l'application se rafraîchit après désabonnement
- [ ] Le badge "GRATUIT" s'affiche après désabonnement
- [ ] La bannière d'upgrade réapparaît
- [ ] Les fonctionnalités Premium sont verrouillées
- [ ] Le message de succès s'affiche
- [ ] L'utilisateur peut réactiver Premium après désabonnement

---

## 🔧 Dépannage

### Le bouton de désabonnement n'apparaît pas

- Vérifiez que l'utilisateur a un abonnement actif
- Vérifiez que `isPremiumUserProvider` retourne `true`
- Vérifiez que l'écran Premium affiche bien les détails de l'abonnement

### Le désabonnement ne fonctionne pas

- Vérifiez les logs Firestore pour les erreurs de permissions
- Assurez-vous que les règles Firestore permettent la mise à jour
- Vérifiez que l'utilisateur est bien connecté

### L'interface ne se met pas à jour après désabonnement

- Vérifiez que `ref.invalidate(userSubscriptionProvider)` est appelé
- Assurez-vous que les widgets utilisent `ref.watch()` et non `ref.read()`
- Redémarrez l'application si nécessaire

---

## 📞 Support

Pour toute question concernant le désabonnement :

1. Consultez ce guide
2. Vérifiez les logs de l'application
3. Testez avec un compte de test
4. Contactez l'équipe de développement si le problème persiste

---

**Dernière mise à jour** : 11 février 2026  
**Version** : 1.0.0  
**Fonctionnalité** : Désabonnement Premium

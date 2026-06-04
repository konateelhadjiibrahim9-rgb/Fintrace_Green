# 📱 SDK Flutter - Tracking Utilisateur FinTrace

SDK Flutter complet pour intégrer le tracking des interactions utilisateur dans l'application FinTrace.

## 🚀 Installation

Le SDK est déjà intégré dans le projet. Aucune installation supplémentaire n'est requise.

### Fichiers du SDK

| Fichier | Description |
|---------|-------------|
| `lib/data/services/user_tracking_service.dart` | Service principal de tracking |
| `lib/presentation/providers/user_tracking_provider.dart` | Provider Riverpod |
| `lib/presentation/widgets/tracking/tracking_widgets.dart` | Widgets avec tracking intégré |

---

## 📖 Utilisation de Base

### 1. Initialisation du Tracking

```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_trace/presentation/providers/user_tracking_provider.dart';

class MyApp extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Initialiser le tracking quand l'utilisateur se connecte
    final authState = ref.watch(authStateProvider);
    
    authState.when(
      data: (user) {
        if (user != null) {
          // Initialise le tracking pour cet utilisateur
          final tracking = ref.read(trackingProvider);
          tracking.initialize(user.uid);
        }
      },
      loading: () {},
      error: (_, __) {},
    );
    
    return MaterialApp(...);
  }
}
```

### 2. Tracker des Événements

#### Tracker un clic
```dart
final tracking = ref.read(trackingProvider);

await tracking.trackClick(
  elementId: 'add_transaction_button',
  page: '/home',
  metadata: {'button_type': 'primary'},
);
```

#### Tracker une navigation
```dart
await tracking.trackNavigation(
  fromPage: '/home',
  toPage: '/transactions/add',
  navigationType: 'push',
);
```

#### Tracker une erreur
```dart
await tracking.trackError(
  errorCode: 'INSUFFICIENT_FUNDS',
  errorMessage: 'Solde insuffisant',
  page: '/transactions/add',
  component: 'amount_field',
);
```

---

## 🎯 Tracking des Actions

### Action avec succès/échec

```dart
// Démarrer l'action
final actionId = await tracking.trackActionStart(
  actionType: 'create_transaction',
  page: '/transactions/add',
);

try {
  // Effectuer l'action
  final result = await createTransaction(data);
  
  // Tracker le succès
  await tracking.trackActionEnd(
    actionId: actionId,
    actionType: 'create_transaction',
    status: ActionStatus.success,
    page: '/transactions/add',
    duration: 2500, // en millisecondes
    result: {'transactionId': result.id},
  );
} catch (error) {
  // Tracker l'échec
  await tracking.trackActionEnd(
    actionId: actionId,
    actionType: 'create_transaction',
    status: ActionStatus.failure,
    page: '/transactions/add',
    duration: 3000,
    errorCode: 'TRANSACTION_FAILED',
    errorMessage: error.toString(),
  );
}
```

### Méthodes de convenance pour les transactions

```dart
// Transaction réussie
await tracking.trackTransactionSuccess(
  transactionId: 'tx_123',
  amount: 5000,
  type: 'expense',
  category: 'transport',
  duration: 2000,
);

// Transaction échouée
await tracking.trackTransactionFailure(
  errorCode: 'NETWORK_ERROR',
  errorMessage: 'Connexion internet instable',
  duration: 5000,
);
```

---

## 🧩 Widgets avec Tracking Automatique

### TrackedScreen - Tracking automatique des pages

```dart
import 'package:fin_trace/presentation/widgets/tracking/tracking_widgets.dart';

Route(
  builder: (_) => TrackedScreen(
    pageName: '/home',
    child: HomeScreen(),
  ),
)
```

Fonctionnalités :
- ✅ Track automatique de la vue de page
- ✅ Track de la durée de session sur la page
- ✅ Envoi des données quand l'utilisateur quitte la page

### TrackedButton - Bouton avec tracking

```dart
TrackedButton(
  elementId: 'save_button',
  pageName: '/profile',
  onPressed: () => saveProfile(),
  child: Text('Sauvegarder'),
  metadata: {'button_type': 'primary'},
)
```

### TrackedIconButton - IconButton avec tracking

```dart
TrackedIconButton(
  elementId: 'delete_button',
  pageName: '/transactions',
  onPressed: () => deleteTransaction(),
  icon: Icon(Icons.delete),
)
```

### TrackedListTile - ListTile avec tracking

```dart
TrackedListTile(
  elementId: 'transaction_item_1',
  pageName: '/transactions',
  title: Text('Transaction #1'),
  subtitle: Text('5000 FCFA'),
  onTap: () => viewTransactionDetails(),
)
```

### TrackedFAB - FloatingActionButton avec tracking

```dart
TrackedFAB(
  elementId: 'add_transaction_fab',
  pageName: '/home',
  onPressed: () => navigateToAddTransaction(),
  tooltip: 'Ajouter une transaction',
  child: Icon(Icons.add),
)
```

### TrackedBottomNavBar - BottomNavigationBar avec tracking

```dart
TrackedBottomNavBar(
  pageName: '/main',
  currentIndex: _currentIndex,
  onTap: (index) => setState(() => _currentIndex = index),
  items: [
    BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Accueil'),
    BottomNavigationBarItem(icon: Icon(Icons.list), label: 'Transactions'),
    BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profil'),
  ],
)
```

### Autres widgets disponibles

- `TrackedGestureDetector` - GestureDetector avec tracking
- `TrackedTabBar` - TabBar avec tracking
- `TrackedDropdownButton` - DropdownButton avec tracking
- `TrackedCheckbox` - Checkbox avec tracking
- `TrackedSwitch` - Switch avec tracking
- `TrackedSlider` - Slider avec tracking

---

## 🎨 Mixin TrackingMixin

Pour les StatefulWidget, utilisez le mixin `TrackingMixin` :

```dart
class _MyScreenState extends State<MyScreen> with TrackingMixin {
  @override
  String get pageName => '/my_screen';

  @override
  void initState() {
    super.initState();
    // Track automatique de la vue de page
    trackPageView();
  }

  void handleSave() {
    // Tracker un clic
    trackElementClick('save_button');
    
    // Démarrer une action
    startAction('save_profile').then((_) async {
      try {
        await saveProfile();
        // Succès
        await endActionSuccess(duration: 2000);
      } catch (e) {
        // Échec
        await endActionFailure(
          errorCode: 'SAVE_FAILED',
          errorMessage: e.toString(),
        );
      }
    });
  }

  void handleError() {
    // Tracker une erreur
    trackError(
      'VALIDATION_ERROR',
      'Champ requis manquant',
      component: 'form',
    );
  }
}
```

---

## 📊 Types d'Événements

### TrackingEventType

```dart
enum TrackingEventType {
  click,        // Clic sur un élément
  navigation,   // Changement de page
  action,       // Action utilisateur
  error,        // Erreur/exception
  scroll,       // Défilement
  input,        // Saisie dans un champ
}
```

### ActionStatus

```dart
enum ActionStatus {
  started,   // Action démarrée
  success,   // Action réussie
  failure,   // Action échouée
  cancelled, // Action annulée
}
```

---

## 🔧 Configuration Avancée

### Configuration du service

```dart
final trackingService = UserTrackingService(
  userId: 'user123',
  baseUrl: 'https://api.fintrace.ci/api', // URL de l'API
  deviceInfo: {
    'appVersion': '1.0.0',
    'deviceModel': 'iPhone14,2',
  },
);

await trackingService.initialize();
```

### Batch Processing

Les événements sont envoyés par lots (batch) pour optimiser les performances :
- Taille du lot : 10 événements
- Intervalle : 30 secondes
- Flush automatique quand le lot est plein

### Session Management

```dart
// Mettre à jour la session (heartbeat)
await trackingService.updateSession();

// Terminer la session
await trackingService.endSession();
```

---

## 📝 Exemple Complet : Écran d'Ajout de Transaction

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../presentation/providers/user_tracking_provider.dart';
import '../../presentation/widgets/tracking/tracking_widgets.dart';

class AddTransactionScreen extends ConsumerStatefulWidget {
  @override
  ConsumerState<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends ConsumerState<AddTransactionScreen> with TrackingMixin {
  @override
  String get pageName => '/transactions/add';

  final _amountController = TextEditingController();
  String? _currentActionId;

  @override
  void initState() {
    super.initState();
    trackPageView();
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _createTransaction() async {
    // Démarrer le tracking de l'action
    _currentActionId = await trackActionStart(
      actionType: 'create_transaction',
      page: pageName,
      metadata: {
        'amount': double.tryParse(_amountController.text),
        'type': 'expense',
      },
    );

    final stopwatch = Stopwatch()..start();

    try {
      // Créer la transaction
      final result = await ref.read(transactionServiceProvider).create(
        amount: double.parse(_amountController.text),
        type: 'expense',
      );

      stopwatch.stop();

      // Tracker le succès
      await tracking.trackActionEnd(
        actionId: _currentActionId!,
        actionType: 'create_transaction',
        status: ActionStatus.success,
        page: pageName,
        duration: stopwatch.elapsedMilliseconds,
        result: {'transactionId': result.id},
      );

      // Méthode de convenance alternative
      await tracking.trackTransactionSuccess(
        transactionId: result.id,
        amount: result.amount,
        type: result.type,
        category: result.category,
        duration: stopwatch.elapsedMilliseconds,
      );

      Navigator.pop(context);
    } catch (error) {
      stopwatch.stop();

      // Tracker l'échec
      await tracking.trackActionEnd(
        actionId: _currentActionId!,
        actionType: 'create_transaction',
        status: ActionStatus.failure,
        page: pageName,
        duration: stopwatch.elapsedMilliseconds,
        errorCode: 'CREATE_FAILED',
        errorMessage: error.toString(),
      );

      // Alternative
      await tracking.trackTransactionFailure(
        errorCode: 'CREATE_FAILED',
        errorMessage: error.toString(),
        duration: stopwatch.elapsedMilliseconds,
      );

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur: $error')),
      );
    }
  }

  TrackingNotifier get tracking => ref.read(trackingProvider);

  @override
  Widget build(BuildContext context) {
    return TrackedScreen(
      pageName: pageName,
      child: Scaffold(
        appBar: AppBar(title: Text('Nouvelle Transaction')),
        body: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            children: [
              TextField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Montant',
                  suffixText: 'FCFA',
                ),
              ),
              SizedBox(height: 16),
              TrackedButton(
                elementId: 'create_transaction_button',
                pageName: pageName,
                onPressed: _createTransaction,
                child: Text('Créer la transaction'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
```

---

## 🐛 Debugging

### Logs du SDK

Le SDK utilise `AppLogger` pour les logs :

```
📊 UserTrackingService initialisé - Session: sess_abc123
📊 Event tracked: click - add_transaction_button
🎯 Action started: create_transaction - ID: action_xyz789
🎯 Action ended: create_transaction - Status: success
📤 Batch envoyé: 5 events
```

### Vérifier les données envoyées

```dart
// Activer les logs détaillés
AppLogger.setLevel(LogLevel.debug);

// Vérifier la file d'attente
trint('Events en attente: ${trackingService.eventBuffer.length}');
```

---

## 📈 Bonnes Pratiques

### 1. Nommage des événements

Utilisez des noms descriptifs en snake_case :

```dart
// ✅ Bon
'click_add_transaction_button'
'screen_view_transactions_list'
'nav_home_to_profile'

// ❌ Éviter
'click1'
'screen1'
'nav1'
```

### 2. Metadata pertinente

Ajoutez toujours des metadata utiles :

```dart
// ✅ Bon
metadata: {
  'button_type': 'primary',
  'screen_size': 'small',
  'feature_flag': 'v2_enabled',
}

// ❌ Éviter
metadata: {} // vide ou non pertinent
```

### 3. Tracking des erreurs

Track toujours les erreurs avec contexte :

```dart
// ✅ Bon
trackError(
  errorCode: 'INSUFFICIENT_FUNDS',
  errorMessage: 'Solde insuffisant pour cette transaction',
  page: '/transactions/add',
  component: 'amount_field',
);

// ❌ Éviter
trackError(
  errorCode: 'error',
  errorMessage: 'ça marche pas',
);
```

### 4. Durées d'action

Mesurez toujours les durées pour les actions importantes :

```dart
final stopwatch = Stopwatch()..start();

// Effectuer l'action
await performAction();

stopwatch.stop();

await trackActionEnd(
  actionId: actionId,
  status: ActionStatus.success,
  duration: stopwatch.elapsedMilliseconds,
);
```

---

## 🔐 Sécurité et Confidentialité

- Le SDK n'envoie jamais de données personnelles sensibles
- Les données sont anonymisées côté serveur
- Les requêtes échouées sont ignorées (pas de blocage de l'app)
- Les tokens d'authentification ne sont pas inclus dans les événements

---

## 📞 Support

En cas de problème avec le SDK :

1. Vérifiez les logs dans la console
2. Assurez-vous que l'API backend est accessible
3. Vérifiez que l'utilisateur est bien initialisé avant de tracker
4. Consultez la documentation backend : `backend/USER_TRACKING_MODULE.md`

---

**Version du SDK : 1.0.0**  
**Dernière mise à jour : 21/01/2026**

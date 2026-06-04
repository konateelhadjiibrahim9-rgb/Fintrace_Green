# 🚀 Guide d'Implémentation - 3 Priorités

**Date:** 24 Janvier 2026  
**Version:** 1.0  
**Statut:** 🔴 À Commencer

---

## 📦 Nouvelles Dépendances Ajoutées

```yaml
# Notifications
flutter_local_notifications: ^17.0.0

# Export & Reporting
pdf: ^3.10.0
path_provider: ^2.1.0
```

**Installation:**
```bash
flutter pub get
```

---

## 📁 Fichiers Créés

### Services
- ✅ `lib/data/services/notification_service.dart` - Gestion FCM + Local notifications
- ✅ `lib/data/services/sync_service.dart` - Queue offline + synchronisation
- ✅ `lib/data/services/export_service.dart` - PDF, CSV, JSON export

### Providers Riverpod
- ✅ `lib/presentation/providers/notification_provider.dart` - État notifications
- ✅ `lib/presentation/providers/sync_provider.dart` - État synchronisation
- ✅ `lib/presentation/providers/export_provider.dart` - État export

---

## 🔧 Étape 1: Initialiser les Services dans main.dart

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'data/services/notification_service.dart';
import 'data/services/sync_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Initialiser Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // 2. Initialiser les services
  final notificationService = NotificationService();
  await notificationService.initialize();

  final syncService = SyncService();
  await syncService.initialize();

  runApp(const ProviderScope(child: MyApp()));
}
```

---

## 🔔 Étape 2: Ajouter Widget Notifications dans Screens

**Exemple: Dans dashboard ou settings**

```dart
class NotificationExample extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notificationState = ref.watch(notificationProvider);

    return Scaffold(
      appBar: AppBar(title: Text('Notifications')),
      body: Column(
        children: [
          // Afficher le token FCM
          Text('FCM Token: ${notificationState.fcmToken}'),
          SizedBox(height: 16),
          
          // Bouton test
          ElevatedButton(
            onPressed: () {
              ref.read(notificationProvider.notifier).sendTestNotification(
                title: 'Alerte Budget',
                body: 'Vous avez dépassé votre budget Nourriture!',
              );
            },
            child: Text('Envoyer Notification Test'),
          ),
        ],
      ),
    );
  }
}
```

---

## ⏳ Étape 3: Intégrer Synchronisation Offline

**Quand ajouter une transaction EN OFFLINE:**

```dart
// Dans le provider de transaction
Future<void> addTransactionOffline(TransactionModel transaction) async {
  try {
    // 1. Ajouter à la queue sync (si offline)
    final connectivityResult = await Connectivity().checkConnectivity();
    if (connectivityResult == ConnectivityResult.none) {
      // Offline - ajouter à la queue
      await ref.read(syncProvider.notifier)
          .addToSyncQueue(transaction);
      
      AppSnackbar.showInfo(context, 
        'Transaction sauvegardée localement.\nSync automatique quand connexion revient.');
    } else {
      // Online - envoyer directement à Firebase
      await firebaseTransactionRepository.addTransaction(transaction);
    }
  } catch (e) {
    AppSnackbar.showError(context, 'Erreur: $e');
  }
}
```

**Syncer automatiquement quand connexion revient:**

```dart
// Dans main.dart ou HomeScreen
@override
void initState() {
  super.initState();
  
  // Écouter changements de connectivité
  Connectivity().onConnectivityChanged.listen((result) {
    if (result != ConnectivityResult.none) {
      // Connexion rétablie - sync
      ref.read(syncProvider.notifier).syncPendingTransactions();
    }
  });
}
```

---

## 📊 Étape 4: Ajouter Export dans Transactions Screen

**Exemple: Menu Export**

```dart
class ExportExample extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final exportState = ref.watch(exportProvider);
    final transactions = ref.watch(transactionProvider);

    return PopupMenuButton(
      itemBuilder: (BuildContext context) => [
        PopupMenuItem(
          onTap: () async {
            // Exporter en PDF
            final file = await ref.read(exportProvider.notifier)
                .exportToPDF(
                  userEmail: userEmail,
                  transactions: transactions.value ?? [],
                  month: '2026-01',
                );
            
            if (file != null) {
              AppSnackbar.showSuccess(context, 
                'PDF exporté: ${file.path}');
            }
          },
          child: Text('Exporter en PDF'),
        ),
        PopupMenuItem(
          onTap: () async {
            // Exporter en CSV
            final file = await ref.read(exportProvider.notifier)
                .exportToCSV(
                  userEmail: userEmail,
                  transactions: transactions.value ?? [],
                  month: '2026-01',
                );
            
            if (file != null) {
              AppSnackbar.showSuccess(context, 
                'CSV exporté: ${file.path}');
            }
          },
          child: Text('Exporter en CSV'),
        ),
        PopupMenuItem(
          onTap: () async {
            // Backup JSON
            final file = await ref.read(exportProvider.notifier)
                .exportToJSON(
                  userEmail: userEmail,
                  transactions: transactions.value ?? [],
                );
            
            if (file != null) {
              AppSnackbar.showSuccess(context, 
                'Backup créé: ${file.path}');
            }
          },
          child: Text('Backup JSON'),
        ),
      ],
      child: Icon(Icons.more_vert),
    );
  }
}
```

---

## 🎯 Checklist d'Intégration

### Notifications FCM
- [ ] Ajouter `flutter pub get`
- [ ] Initialiser `NotificationService` dans `main.dart`
- [ ] Tester notification de test
- [ ] Configurer pour alertes budgets
- [ ] Configurer pour nouvelles transactions
- [ ] Tester sur Android + iOS

### Synchronisation Offline
- [ ] Initialiser `SyncService` dans `main.dart`
- [ ] Ajouter `connectivity_plus` pour détecter offline
- [ ] Intégrer dans `addTransaction()`
- [ ] Tester création en offline
- [ ] Tester auto-sync quand online
- [ ] Afficher compteur de transactions en attente

### Export
- [ ] Ajouter bouton menu dans Transactions
- [ ] Implémenter PDF export
- [ ] Implémenter CSV export
- [ ] Implémenter JSON backup
- [ ] Tester ouverture fichiers exportés
- [ ] Ajouter partage (Share)

---

## 📋 Dépendances Supplémentaires Nécessaires

Pour la connectivité (offline detection):
```yaml
connectivity_plus: ^5.0.0  # À ajouter pour Sync offline
share: ^2.0.0              # À ajouter pour partager exports
```

```bash
flutter pub add connectivity_plus share
```

---

## ⚡ Quick Start (15 minutes)

**Si vous avez 15 minutes:**

1. **Ajouter les dépendances:**
   ```bash
   flutter pub get
   ```

2. **Copier les 3 imports dans main.dart:**
   ```dart
   import 'data/services/notification_service.dart';
   import 'data/services/sync_service.dart';
   ```

3. **Initialiser les 2 services:**
   ```dart
   await NotificationService().initialize();
   await SyncService().initialize();
   ```

4. **Tester notification:**
   ```dart
   await NotificationService().sendTestNotification(
     title: 'Test',
     body: 'Cela fonctionne!',
   );
   ```

✅ Prêt! Les services sont actifs.

---

## 🔗 Références

- **FCM Setup:** [Firebase Cloud Messaging](https://firebase.google.com/docs/cloud-messaging)
- **PDF Library:** [pdf package on pub.dev](https://pub.dev/packages/pdf)
- **CSV Format:** [RFC 4180](https://tools.ietf.org/html/rfc4180)
- **Connectivity:** [connectivity_plus package](https://pub.dev/packages/connectivity_plus)

---

## ❓ Questions Fréquentes

**Q: Où les fichiers exportés sont-ils sauvegardés?**
A: Dans le dossier Documents de l'app (`getApplicationDocumentsDirectory()`). Sur Android: `/sdcard/Android/data/com.example.fintrace/files/`

**Q: Les transactions offline perdront-elles données?**
A: Non. Elles sont sauvegardées dans Hive (base de données locale) jusqu'à sync réussi.

**Q: Comment tester FCM sans backend?**
A: Via Firebase Console → Cloud Messaging → Envoyer test notification

---

**Status Actuel:** 🟡 Services créés, prêts pour intégration  
**Temps Estimé:** 4-5 heures pour intégration complète  
**Priorité:** 🔴 Commencer immédiatement après pub get

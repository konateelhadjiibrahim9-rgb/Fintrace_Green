# 🏗️ Architecture Complète - 3 Priorités

**Date:** 24 Janvier 2026  
**Diagrammes:** Architecture, Data Flow, State Management

---

## 📐 Vue d'Ensemble Architecture

```
┌────────────────────────────────────────────────────────────────┐
│                    PRESENTATION LAYER (UI)                      │
│                                                                  │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────────────┐ │
│  │   Screens    │  │   Widgets    │  │  ConsumerWidgets     │ │
│  │              │  │              │  │                      │ │
│  │ • HomeScreen │  │ • AppBar     │  │ • SyncStatusWidget   │ │
│  │ • TransScreen│  │ • FloatBtn   │  │ • ExportActionsBS   │ │
│  │ • SettingsSc │  │ • Modal      │  │ • PrimaryActionsWid │ │
│  │ • ProfileSc  │  │ • Dialog     │  │ • ExportStatusWid   │ │
│  └──────────────┘  └──────────────┘  └──────────────────────┘ │
│                                                                  │
└──────────────────────────────┬─────────────────────────────────┘
                               │
                      ref.watch / ref.read
                               │
┌──────────────────────────────▼─────────────────────────────────┐
│              STATE MANAGEMENT LAYER (Riverpod)                 │
│                                                                  │
│  ┌────────────────────┐  ┌────────────────────────────────────┐│
│  │  NOTIFICATIONS     │  │  SYNCHRONIZATION & EXPORT          ││
│  │                    │  │                                    ││
│  │  notificationProv  │  │  ┌────────────────────────────────┐││
│  │  ├─ isInitialized  │  │  │  syncProvider                  │││
│  │  ├─ fcmToken       │  │  │  ├─ hasPending                 │││
│  │  ├─ lastNotif...   │  │  │  ├─ pendingCount               │││
│  │  └─ Notifier       │  │  │  ├─ isCurrentlySyncing        │││
│  │                    │  │  │  └─ Notifier                   │││
│  │                    │  │  │                                ││
│  │                    │  │  │  ┌────────────────────────────┐││
│  │                    │  │  │  │  exportProvider            │││
│  │                    │  │  │  │  ├─ isExporting           │││
│  │                    │  │  │  │  ├─ exportError           │││
│  │                    │  │  │  │  ├─ successMessage        │││
│  │                    │  │  │  │  └─ lastExportedFile      │││
│  │                    │  │  │  └────────────────────────────┘││
│  │                    │  │  │                                ││
│  │                    │  │  │  ┌────────────────────────────┐││
│  │  alertSettings     │  │  │  │  alertSettingsProvider     │││
│  │  ├─ enableBudget.. │  │  │  │  ├─ enableBudgetAlerts    │││
│  │  ├─ enableLowBal.. │  │  │  │  ├─ lowBalanceThreshold  │││
│  │  └─ Notifier       │  │  │  │  └─ toggleAlerts()        │││
│  │                    │  │  │  └────────────────────────────┘││
│  │                    │  │  └────────────────────────────────┘│
│  └────────────────────┘  └────────────────────────────────────┘│
│                                                                  │
└──────────────────────────────┬─────────────────────────────────┘
                               │
                         Service calls
                               │
┌──────────────────────────────▼─────────────────────────────────┐
│                   SERVICES LAYER (Data)                         │
│                                                                  │
│  ┌──────────────────┐  ┌──────────────────┐  ┌──────────────┐ │
│  │ NOTIFICATION     │  │ SYNC SERVICE     │  │ EXPORT       │ │
│  │ SERVICE          │  │                  │  │ SERVICE      │ │
│  │                  │  │ SyncService      │  │              │ │
│  │ NotificationSvce │  │ (Singleton)      │  │ ExportService│ │
│  │ (Singleton)      │  │                  │  │ (Singleton)  │ │
│  │                  │  │ Methods:         │  │              │ │
│  │ Methods:         │  │ • initialize()   │  │ Methods:     │ │
│  │ • initialize()   │  │ • addToQueue()   │  │ • toPDF()    │ │
│  │ • sendTest...()  │  │ • getPending()   │  │ • toCSV()    │ │
│  │ • getFCMToken()  │  │ • syncPending()  │  │ • toJSON()   │ │
│  │                  │  │ • clearQueue()   │  │              │ │
│  └──────────────────┘  └──────────────────┘  └──────────────┘ │
│                                                                  │
│  ┌──────────────────────────────────────────────────────────┐  │
│  │ ALERT SERVICE                                            │  │
│  │                                                          │  │
│  │ AlertService (Singleton)                                │  │
│  │ Methods:                                                │  │
│  │ • checkBudgetAlert()                                    │  │
│  │ • checkLowBalanceAlert()                                │  │
│  │ • checkLargeTransactionAlert()                          │  │
│  │ • syncCompletedAlert()                                  │  │
│  │ • billDueAlert()                                        │  │
│  └──────────────────────────────────────────────────────────┘  │
│                                                                  │
└──────────────────────────────┬─────────────────────────────────┘
                               │
┌──────────────────────────────▼─────────────────────────────────┐
│              DATA PERSISTENCE LAYER                             │
│                                                                  │
│  ┌──────────────────┐  ┌──────────────────┐  ┌──────────────┐ │
│  │ HIVE DATABASE    │  │ FIREBASE         │  │ FILE SYSTEM  │ │
│  │                  │  │                  │  │              │ │
│  │ • sync_queue     │  │ • Authentication │  │ • PDF files  │ │
│  │ • last_sync      │  │ • Firestore      │  │ • CSV files  │ │
│  │ • Transactions   │  │ • Cloud Storage  │  │ • JSON files │ │
│  │ (offline cache)  │  │ • Cloud Message  │  │              │ │
│  └──────────────────┘  └──────────────────┘  └──────────────┘ │
│                                                                  │
└────────────────────────────────────────────────────────────────┘
```

---

## 🔄 Data Flow Notifications

```
USER ACTION (App Launched)
         │
         ▼
Firebase Cloud Messaging
         │
         ├─→ [Foreground] → FirebaseMessaging.onMessage
         │       │
         │       ▼
         │   flutter_local_notifications
         │       │
         │       ▼
         │   User sees notification
         │
         └─→ [Background] → firebaseMessagingBackgroundHandler
                 │
                 ▼
             System tray notification


TRIGGER ALERT (Budget exceeded)
         │
         ▼
AlertService.checkBudgetAlert()
         │
         ├─→ Check if 80% → sendTestNotification()
         ├─→ Check if 90% → sendTestNotification()
         └─→ Check if 100%+ → sendTestNotification()
                 │
                 ▼
         NotificationService._showLocalNotification()
                 │
                 ▼
         flutter_local_notifications.show()
                 │
                 ▼
         User receives notification
```

---

## 🔄 Data Flow Synchronisation

```
USER CREATES TRANSACTION
         │
         ▼
   ┌─ Is Online? ─┐
   │              │
   YES            NO
   │              │
   ▼              ▼
Firebase      SyncService.addToSyncQueue()
  ✓              │
                 ▼
           Hive Store (persistent)
                 │
           SyncState updates
                 │
           SyncStatusWidget shows pending
                 │
         [Auto-detection: Internet restored]
                 │
                 ▼
        ref.read(syncProvider.notifier)
        .syncPendingTransactions()
                 │
                 ▼
        Loop: pending transactions
                 │
                 ├─→ Firebase.addTransaction(tx)
                 ├─→ Mark as synced
                 └─→ Remove from queue
                 │
                 ▼
         SyncService.clearSyncQueue()
                 │
                 ▼
         SyncState updates (pendingCount = 0)
                 │
                 ▼
           Widget hides
```

---

## 🔄 Data Flow Export

```
USER CLICKS EXPORT MENU
         │
         ▼
showModalBottomSheet(ExportActionsBottomSheet)
         │
      ┌──┴──┬──────┬──────┐
      │     │      │      │
     PDF   CSV   JSON   Cancel
      │     │      │
      ▼     ▼      ▼
    ExportNotifier.exportToPDF()
    ExportNotifier.exportToCSV()
    ExportNotifier.exportToJSON()
      │     │      │
      ▼     ▼      ▼
  ExportService.exportTransactionsToPDF()
  ExportService.exportTransactionsToCSV()
  ExportService.exportTransactionsToJSON()
      │     │      │
      ▼     ▼      ▼
   Generate   Generate  Generate
   PDF        CSV       JSON
      │     │      │
      ▼     ▼      ▼
   path_provider.getApplicationDocumentsDirectory()
      │     │      │
      ▼     ▼      ▼
   File.writeAsBytes()
   File.writeAsString()
   File.writeAsString()
      │     │      │
      ▼     ▼      ▼
   ExportState.successMessage
   ExportStatusWidget shows success
      │
      ▼
   User can share/download file
```

---

## 🎯 State Management Flow (Riverpod)

```
┌─────────────────────────────────────────────────────────┐
│ NotificationProvider Example                             │
└─────────────────────────────────────────────────────────┘

Widget Tree
    │
    ▼
ConsumerWidget.build(context, ref)
    │
    ├─→ ref.watch(notificationProvider)
    │       │
    │       ▼
    │   NotificationNotifier (StateNotifier)
    │       │
    │       ▼
    │   NotificationState
    │   ├─ isInitialized: bool
    │   ├─ fcmToken: String?
    │   └─ lastNotificationTitle: String?
    │
    └─→ ref.read(notificationProvider.notifier)
            │
            ▼
        NotificationNotifier.initialize()
        NotificationNotifier.sendTestNotification()
        NotificationNotifier.getFCMToken()
                │
                ▼
           NotificationService (Singleton)
                │
                ▼
           Firebase/Local Notifications
                │
                ▼
           State Update → Widget Rebuild
```

---

## 📦 Provider Dependencies

```
┌─────────────────────────────────────────┐
│ alertSettingsProvider                    │
│ (StateNotifierProvider)                  │
└──────────────┬──────────────────────────┘
               │
        ref.watch() / ref.read()
               │
      ┌────────┴────────┐
      │                 │
      ▼                 ▼
 SettingsScreen   AlertService
```

```
┌─────────────────────────────────────────┐
│ syncProvider                             │
│ (StateNotifierProvider)                  │
└──────────────┬──────────────────────────┘
               │
        ref.watch() / ref.read()
               │
      ┌────────┴─────────┬──────────────┐
      │                  │              │
      ▼                  ▼              ▼
 HomeScreen      TransactionsScreen  SettingsScreen
 (shows status)   (add transaction)   (configure)
      │
      └──→ ref.read(syncProvider.notifier)
             .syncPendingTransactions()
```

---

## 🔐 Error Handling Architecture

```
Service Method Call
         │
         ▼
    try {
    ├─→ Execute operation
    │       │
    │       ▼
    │   Success? 
    │   ├─ YES → return result
    │   └─ NO  → throw exception
    │
    │
    } catch (e, stackTrace) {
    │
    ├─→ AppLogger.error('context', e, stackTrace)
    │
    ├─→ State.copyWith(error: e.toString())
    │
    ├─→ UI shows ExportStatusWidget with error
    │
    └─→ User sees error message
    
    } finally {
    └─→ Cleanup resources
    }
```

---

## 🔄 Offline-First Architecture

```
┌───────────────────────────────────────────┐
│ ONLINE MODE                                │
└───────────────────────────────────────────┘

Transaction Created
    │
    ▼
Connectivity.checkConnectivity() == Online
    │
    ▼
Firebase.addTransaction(tx)
    │
    ✓ Success → Immediate update
    │
    ✗ Failure → Error shown to user


┌───────────────────────────────────────────┐
│ OFFLINE MODE                               │
└───────────────────────────────────────────┘

Transaction Created
    │
    ▼
Connectivity.checkConnectivity() == None
    │
    ▼
SyncService.addToSyncQueue(tx)
    │
    ▼
Hive.put(transaction_key, json)
    │
    ▼
SyncState.pendingCount++
    │
    ▼
SyncStatusWidget visible
    │
    ▼
[Internet restored]
    │
    ▼
Connectivity listener triggers
    │
    ▼
SyncNotifier.syncPendingTransactions()
    │
    ▼
Loop: get pending → Firebase.add() → mark synced
    │
    ▼
Queue cleared
    │
    ▼
SyncStatusWidget hidden
```

---

## 📊 Service Lifecycle

```
APP STARTUP
    │
    ▼
main()
    │
    ├─→ Firebase.initializeApp()
    │
    ├─→ NotificationService().initialize()
    │   ├─ FirebaseMessaging.requestPermission()
    │   ├─ FlutterLocalNotifications.initialize()
    │   ├─ Setup foreground listener
    │   └─ Get FCM token
    │
    ├─→ SyncService().initialize()
    │   ├─ Hive.openBox('sync_queue')
    │   └─ Check for pending transactions
    │
    └─→ runApp(ProviderScope(MyApp()))
           │
           ▼
       Riverpod providers initialized
           │
           ├─→ notificationProvider
           ├─→ syncProvider
           ├─→ exportProvider
           └─→ alertSettingsProvider
```

---

## 🎨 Widget Tree Example (HomeScreen)

```
Scaffold
    │
    ├─→ AppBar
    │   └─→ Title
    │
    ├─→ Body: Column
    │   │
    │   ├─→ SyncStatusWidget
    │   │   └─ Visible only if hasPendingTransactions
    │   │
    │   ├─→ DashboardContent
    │   │   ├─→ BalanceCard
    │   │   ├─→ RecentTransactions
    │   │   └─→ QuickActions
    │   │
    │   └─→ ExportStatusWidget
    │       └─ Shows success/error messages
    │
    └─→ FloatingActionButton
        └─→ Add Transaction
            │
            ├─→ Check online/offline
            ├─→ Create transaction
            └─→ If offline: add to sync queue
```

---

## 📈 Performance Optimizations

```
┌────────────────────────────┐
│ LAZY LOADING               │
├────────────────────────────┤
│ Services not created until │
│ first use (Singleton)      │
│                            │
│ NotificationService() →    │
│ returns same instance      │
└────────────────────────────┘

┌────────────────────────────┐
│ BATCH OPERATIONS           │
├────────────────────────────┤
│ Sync multiple transactions │
│ in one Firebase batch      │
│                            │
│ syncPendingTransactions()  │
│ loops through queue        │
│ uploads in bulk            │
└────────────────────────────┘

┌────────────────────────────┐
│ STREAMING/PAGINATION       │
├────────────────────────────┤
│ PDF: not fully loaded in   │
│ memory                     │
│                            │
│ CSV: written line by line  │
│                            │
│ Large files: efficient     │
└────────────────────────────┘
```

---

## 🔗 Integration Points

```
FirebaseTransactionRepository
    │
    ├─→ .addTransaction(tx)
    │   ├─→ AlertService.checkBudgetAlert()
    │   ├─→ AlertService.checkLargeTransactionAlert()
    │   └─→ SyncService.addToSyncQueue() (if offline)
    │
    ├─→ .updateTransaction(tx)
    │   └─→ Similar alerts
    │
    └─→ .deleteTransaction(tx)
        └─→ Sync if offline


TransactionsScreen
    │
    ├─→ ref.watch(transactionProvider)
    │   └─→ Show transactions
    │
    ├─→ SyncStatusWidget()
    │   └─→ Show pending count
    │
    └─→ ExportActionsBottomSheet
        ├─→ exportProvider.exportToPDF()
        ├─→ exportProvider.exportToCSV()
        └─→ exportProvider.exportToJSON()


SettingsScreen
    │
    ├─→ ref.watch(alertSettingsProvider)
    │   └─→ Toggle alert switches
    │
    └─→ ref.watch(notificationProvider)
        └─→ Show FCM token
```

---

## ✨ Architecture Highlights

**✅ Clean Separation:**
- UI (Presentation) ← Riverpod ← Services ← Data sources

**✅ Reactive:**
- Widget rebuilds automatically when state changes

**✅ Singleton Services:**
- One instance shared across app

**✅ Error Handling:**
- Try-catch in all services
- Logging at every level
- User-friendly error messages

**✅ Offline-First:**
- Works without internet
- Auto-syncs when online
- No data loss

**✅ Type-Safe:**
- Null-safety enforced
- StateNotifier pattern
- Proper generics

---

**Créé:** 24 Janvier 2026  
**Version:** 1.0.0  
**Status:** ✅ Architecture Complète

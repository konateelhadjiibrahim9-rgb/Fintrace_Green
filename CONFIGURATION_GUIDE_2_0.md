# 🔧 Configuration Recommandée pour main.dart et app_router.dart

## Configuration main.dart

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'firebase_options.dart';
import 'package:fin_trace/presentation/router/app_router.dart';
import 'package:fin_trace/presentation/providers/theme_provider.dart';
import 'package:fin_trace/data/services/notification_service.dart';
import 'package:fin_trace/core/constants/app_colors.dart';

// Background message handler for FCM
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  await NotificationService().initialize();
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Initialize notifications
  await NotificationService().initialize();

  // Set background message handler
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  // Initialize LocalNotifications
  const AndroidInitializationSettings androidSettings =
      AndroidInitializationSettings('@mipmap/launcher_icon');
  const DarwinInitializationSettings iosSettings =
      DarwinInitializationSettings();
  const InitializationSettings initSettings = InitializationSettings(
    android: androidSettings,
    iOS: iosSettings,
  );

  final flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();
  await flutterLocalNotificationsPlugin.initialize(initSettings);

  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends ConsumerWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(goRouterProvider);
    final themeMode = ref.watch(themeProvider);

    return MaterialApp.router(
      title: 'FinTrace',
      theme: _buildLightTheme(),
      darkTheme: _buildDarkTheme(),
      themeMode: _getThemeMode(themeMode),
      routerConfig: router,
      locale: const Locale('fr', 'FR'),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('fr', 'FR'),
        Locale('en', 'US'),
      ],
    );
  }

  ThemeMode _getThemeMode(String theme) {
    switch (theme) {
      case 'dark':
        return ThemeMode.dark;
      case 'light':
        return ThemeMode.light;
      default:
        return ThemeMode.system;
    }
  }

  ThemeData _buildLightTheme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      primaryColor: AppColors.primary,
      scaffoldBackgroundColor: Colors.white,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        centerTitle: true,
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.primary,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
        ),
      ),
      cardTheme: CardTheme(
        color: Colors.grey[50],
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  ThemeData _buildDarkTheme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      primaryColor: AppColors.primary,
      scaffoldBackgroundColor: const Color(0xFF121212),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.grey[900],
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.primary,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
        ),
      ),
      cardTheme: CardTheme(
        color: Colors.grey[800],
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }
}
```

---

## Configuration app_router.dart (Additions)

```dart
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_trace/presentation/screens/home/home_screen.dart';
import 'package:fin_trace/presentation/screens/accounts/accounts_screen.dart';
import 'package:fin_trace/presentation/screens/savings/savings_goals_screen.dart';
import 'package:fin_trace/presentation/screens/invoices/invoices_screen.dart';
import 'package:fin_trace/presentation/screens/reports/advanced_reports_screen.dart';
// ... autres imports

final goRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/',
    routes: [
      // Splash/Auth routes
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/signup',
        builder: (context, state) => const SignupScreen(),
      ),
      // Main routes
      GoRoute(
        path: '/',
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: '/transactions',
        builder: (context, state) => const TransactionsScreen(),
      ),
      GoRoute(
        path: '/transactions/add',
        builder: (context, state) => const AddTransactionScreen(),
      ),
      GoRoute(
        path: '/budget',
        builder: (context, state) => const BudgetScreen(),
      ),
      GoRoute(
        path: '/analytics',
        builder: (context, state) => const AnalyticsScreen(),
      ),
      // ✨ NEW Routes - FinTrace 2.0
      GoRoute(
        path: '/accounts',
        name: 'accounts',
        builder: (context, state) => const AccountsScreen(),
      ),
      GoRoute(
        path: '/savings-goals',
        name: 'savings-goals',
        builder: (context, state) => const SavingsGoalsScreen(),
      ),
      GoRoute(
        path: '/invoices',
        name: 'invoices',
        builder: (context, state) => const InvoicesScreen(),
      ),
      GoRoute(
        path: '/reports/advanced',
        name: 'advanced-reports',
        builder: (context, state) => const AdvancedReportsScreen(),
      ),
      GoRoute(
        path: '/profile',
        builder: (context, state) => const ProfileScreen(),
      ),
    ],
  );
});
```

---

## Configuration Bottom Navigation Bar (si applicable)

```dart
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _selectedIndex = 0;

  final List<Widget> _screens = [
    const HomePage(),        // Home tab
    const TransactionsScreen(),
    const BudgetScreen(),
    const AccountsScreen(),  // ✨ NEW
    const AnalyticsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        type: BottomNavigationBarType.fixed,
        onTap: (index) => setState(() => _selectedIndex = index),
        items: [
          const BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'Accueil',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.swap_horiz),
            label: 'Transactions',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.pie_chart),
            label: 'Budget',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.account_balance),
            label: 'Comptes',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.analytics),
            label: 'Analyses',
          ),
        ],
      ),
    );
  }
}
```

---

## Configuration Firestore Security Rules

```firestore
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Users collection
    match /users/{userId} {
      allow read, write: if request.auth.uid == userId;
    }

    // Accounts - user-specific
    match /accounts/{accountId} {
      allow read, write: if request.auth.uid == resource.data.userId;
      allow create: if request.auth.uid == request.resource.data.userId;
    }

    // Transactions - user-specific
    match /transactions/{transactionId} {
      allow read, write: if request.auth.uid == resource.data.userId;
      allow create: if request.auth.uid == request.resource.data.userId;
    }

    // Recurring Transactions
    match /recurring_transactions/{id} {
      allow read, write: if request.auth.uid == resource.data.userId;
      allow create: if request.auth.uid == request.resource.data.userId;
    }

    // Transaction Rules
    match /transaction_rules/{id} {
      allow read, write: if request.auth.uid == resource.data.userId;
      allow create: if request.auth.uid == request.resource.data.userId;
    }

    // Savings Goals
    match /savings_goals/{id} {
      allow read, write: if request.auth.uid == resource.data.userId;
      allow create: if request.auth.uid == request.resource.data.userId;
    }

    // Invoices
    match /invoices/{id} {
      allow read, write: if request.auth.uid == resource.data.userId;
      allow create: if request.auth.uid == request.resource.data.userId;
    }

    // Budgets
    match /budgets/{id} {
      allow read, write: if request.auth.uid == resource.data.userId;
      allow create: if request.auth.uid == request.resource.data.userId;
    }

    // Activity Logs
    match /activity_logs/{id} {
      allow read: if request.auth.uid == resource.data.userId;
      allow create: if request.auth.uid == request.resource.data.userId;
    }
  }
}
```

---

## Hive Box Configuration (pour cache local)

```dart
// Dans data/services/hive_service.dart
import 'package:hive_flutter/hive_flutter.dart';
import 'package:fin_trace/data/models/account_model.dart';
import 'package:fin_trace/data/models/recurring_transaction_model.dart';

class HiveService {
  static Future<void> initializeBoxes() async {
    await Hive.initFlutter();

    // Register adapters
    Hive.registerAdapter(AccountModelAdapter());
    Hive.registerAdapter(RecurringTransactionModelAdapter());

    // Open boxes
    await Hive.openBox('accounts');
    await Hive.openBox('recurring_transactions');
    await Hive.openBox('transactions');
    await Hive.openBox('user_preferences');
  }

  static Box<T> getBox<T>(String boxName) {
    return Hive.box<T>(boxName);
  }
}

// Use in main():
await HiveService.initializeBoxes();
```

---

## Environment Variables (.env)

```env
# API Configuration
API_BASE_URL=https://api.fintrace.ci
API_TIMEOUT_SECONDS=30

# Firebase Configuration
FIREBASE_PROJECT_ID=fintrace-ci
FIREBASE_API_KEY=AIzaSyD...

# Feature Flags
ENABLE_BIOMETRIC=true
ENABLE_MOBILE_MONEY_SYNC=false
ENABLE_BETA_FEATURES=true

# App Configuration
APP_VERSION=2.0.0
ENVIRONMENT=production
```

---

## Package Configuration (pubspec.yaml updates)

```yaml
# À ajouter/vérifier:
flutter:
  uses-material-design: true

  assets:
    - assets/images/
    - assets/icons/
    - .env                    # ✨ Important pour flutter_dotenv

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^6.0.0
  mockito: ^5.4.0            # Pour tests unitaires
  integration_test:
    sdk: flutter
```

---

## Android Configuration (build.gradle.kts)

```gradle
android {
    // ... existing config ...

    defaultConfig {
        // ... existing config ...
        minSdk = 21                     // Pour local_auth
        targetSdk = 34
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        isCoreLibraryDesugaringEnabled = true      // ✨ Important!
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.0.4")
    // ... autres dependencies ...
}
```

---

## iOS Configuration (ios/Podfile)

```ruby
# Uncomment for local_auth
platform :ios, '12.0'

post_install do |installer|
  installer.pods_project.targets.each do |target|
    flutter_additional_ios_build_settings(target)
  end
end
```

---

## Exemple d'Intégration au Dashboard

```dart
// home_screen.dart - Ajouter widgets

@override
Widget build(BuildContext context) {
  final authState = ref.watch(authProvider);

  return authState.when(
    data: (user) {
      if (user == null) return const SplashScreen();

      final accountsAsyncValue = ref.watch(accountsProvider(user.uid));
      final goalsAsyncValue = ref.watch(savingsGoalsProvider(user.uid));
      final invoicesAsyncValue = ref.watch(invoicesProvider(user.uid));

      return RefreshIndicator(
        onRefresh: () async {
          // Refresh all data
          ref.refresh(accountsProvider(user.uid));
          ref.refresh(savingsGoalsProvider(user.uid));
          ref.refresh(invoicesProvider(user.uid));
        },
        child: ListView(
          children: [
            // ✨ Existing widgets...

            // ✨ NEW: Quick stats for accounts
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Vos comptes',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            accountsAsyncValue.when(
              data: (accounts) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: StatCard(
                          title: 'Solde total',
                          value: '${_getTotalBalance(accounts).toStringAsFixed(0)} F',
                          icon: Icons.account_balance,
                          onTap: () => context.go('/accounts'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: StatCard(
                          title: 'Comptes',
                          value: '${accounts.length}',
                          icon: Icons.credit_card,
                        ),
                      ),
                    ],
                  ),
                );
              },
              loading: () => const SizedBox(height: 100),
              error: (error, stack) => const SizedBox.shrink(),
            ),

            // ✨ NEW: Savings progress
            goalsAsyncValue.when(
              data: (goals) {
                if (goals.isEmpty) return const SizedBox.shrink();
                final activeGoal = goals.where((g) => !g.isCompleted).firstOrNull;
                if (activeGoal == null) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Objectif actif: ${activeGoal.name}',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 12),
                      ProgressCircle(
                        percentage: activeGoal.progressPercentage,
                        label: activeGoal.name,
                        color: Colors.blue,
                      ),
                    ],
                  ),
                );
              },
              loading: () => const SizedBox.shrink(),
              error: (error, stack) => const SizedBox.shrink(),
            ),

            // ✨ NEW: Invoice alerts
            invoicesAsyncValue.when(
              data: (invoices) {
                final overdue = invoices.where((i) => i.isOverdue).toList();
                if (overdue.isEmpty) return const SizedBox.shrink();
                return InsightCard(
                  icon: '⚠️',
                  title: 'Factures en retard',
                  message: '${overdue.length} facture(s)',
                  type: 'WARNING',
                  onTap: () => context.go('/invoices'),
                );
              },
              loading: () => const SizedBox.shrink(),
              error: (error, stack) => const SizedBox.shrink(),
            ),
          ],
        ),
      );
    },
    loading: () => const Center(child: CircularProgressIndicator()),
    error: (error, stack) => Center(child: Text('Erreur: $error')),
  );
}

double _getTotalBalance(List<AccountModel> accounts) {
  return accounts.fold(0, (sum, account) => sum + account.currentBalance);
}
```

---

## Checklist Finale Avant Déploiement

- [ ] `flutter pub get` sans erreurs
- [ ] `flutter analyze` sans warning grave
- [ ] Toutes les routes ajoutées
- [ ] Thème light/dark configuré
- [ ] Assets ajoutées
- [ ] Firestore rules déployées
- [ ] FCM token setup
- [ ] Biometric permission (AndroidManifest.xml)
- [ ] Build Android sans erreur
- [ ] Build iOS sans erreur
- [ ] Test sur émulateur Android
- [ ] Test sur émulateur iOS
- [ ] Test sur device réel

---

**Configuration complète ✅**  
**Prêt pour intégration et déploiement!**

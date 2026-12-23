import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_trace/data/models/business_model.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/signup_screen.dart';
import '../screens/auth/splash_screen.dart';
import '../screens/auth/welcome_screen.dart';
import '../screens/auth/otp_verification_screen.dart';
import '../screens/auth/verification_method_screen.dart';
import '../screens/auth/phone_auth_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/transactions/transactions_screen.dart';
import '../screens/transactions/add_transaction_screen.dart';
import '../screens/accounts/accounts_screen.dart';
import '../screens/accounts/add_account_screen.dart';
import '../screens/accounts/unified_accounts_screen.dart';
import '../screens/mobile_money/mobile_money_connection_screen.dart';
import '../screens/savings/savings_goals_screen.dart';
import '../screens/invoices/invoices_screen.dart';
import '../screens/analytics/simplified_analytics_screen.dart';
import '../screens/analytics/ai_analytics_screen.dart';
import '../screens/budget/budget_screen.dart';
import '../screens/profile/profile_screen_v3.dart';
import '../screens/profile/about_screen.dart';
import '../screens/businesses/businesses_screen.dart';
import '../screens/businesses/business_ledger_screen.dart';
import '../screens/settings/advanced_settings_screen.dart';
import '../../presentation/providers/firebase_auth_provider.dart';

// Router Provider
final appRouterProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(firebaseAuthProvider);

  return GoRouter(
    initialLocation: '/',
    redirect: (context, state) {
      // Pendant le chargement, laisser l'utilisateur sur la page actuelle
      if (authState.isLoading) {
        return null;
      }

      // Récupérer l'utilisateur connecté
      final user = authState.maybeWhen(
        data: (user) => user,
        orElse: () => null,
      );

      final isLoggedIn = user != null;
      final currentPath = state.uri.path;

      // Splash → rediriger selon l'état d'auth
      if (currentPath == '/') {
        return isLoggedIn ? '/home' : '/welcome';
      }

      // Routes publiques (welcome, login, signup, verification)
      final isPublicRoute =
          currentPath == '/welcome' ||
          currentPath == '/login' ||
          currentPath == '/signup' ||
          currentPath == '/verify' ||
          currentPath == '/verify-email' ||
          currentPath == '/verify-sms' ||
          currentPath == '/phone-auth';

      if (isPublicRoute) {
        // Connecté → aller à home (sauf pour les routes de vérification)
        final isVerificationRoute =
            currentPath == '/verify' ||
            currentPath == '/verify-email' ||
            currentPath == '/verify-sms';

        if (isLoggedIn && !isVerificationRoute) {
          return '/home';
        }
        // Non connecté → autoriser l'accès (pour vérification après signup)
        return null;
      }

      // Routes protégées → doit être connecté
      if (!isLoggedIn) {
        return '/welcome';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/',
        name: 'splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/welcome',
        name: 'welcome',
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(
        path: '/login',
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/signup',
        name: 'signup',
        builder: (context, state) => const SignupScreen(),
      ),
      GoRoute(
        path: '/verify',
        name: 'verify',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          return VerificationMethodScreen(
            userId: extra?['userId'] ?? '',
            email: extra?['email'] ?? '',
            phoneNumber: extra?['phoneNumber'],
            fullName: extra?['fullName'],
          );
        },
      ),
      GoRoute(
        path: '/verify-email',
        name: 'verify-email',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          return OTPVerificationScreen(
            userId: extra?['userId'] ?? '',
            method: 'email',
            contact: extra?['contact'] ?? extra?['email'] ?? '',
            fullName: extra?['fullName'],
          );
        },
      ),
      GoRoute(
        path: '/verify-sms',
        name: 'verify-sms',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          return OTPVerificationScreen(
            userId: extra?['userId'] ?? '',
            method: 'sms',
            contact: extra?['contact'] ?? extra?['phoneNumber'] ?? '',
            fullName: extra?['fullName'],
          );
        },
      ),
      GoRoute(
        path: '/phone-auth',
        name: 'phone-auth',
        builder: (context, state) => const PhoneAuthScreen(),
      ),
      GoRoute(
        path: '/home',
        name: 'home',
        builder: (context, state) => const HomeScreen(),
        routes: [
          GoRoute(
            path: 'transactions',
            name: 'home-transactions',
            builder: (context, state) => const TransactionsScreen(),
          ),
          GoRoute(
            path: 'budget',
            name: 'home-budget',
            builder: (context, state) => const BudgetScreen(),
          ),
          GoRoute(
            path: 'analytics',
            name: 'home-analytics',
            builder: (context, state) => const AIAnalyticsScreen(),
          ),
          GoRoute(
            path: 'profile',
            name: 'home-profile',
            builder: (context, state) => const ProfileScreenV3(),
          ),
        ],
      ),
      GoRoute(
        path: '/transactions',
        name: 'transactions',
        builder: (context, state) => const TransactionsScreen(),
      ),
      GoRoute(
        path: '/transactions/add',
        name: 'add-transaction',
        builder: (context, state) => const AddTransactionScreen(),
      ),
      GoRoute(
        path: '/accounts',
        name: 'accounts',
        builder: (context, state) => const AccountsScreen(),
      ),
      GoRoute(
        path: '/accounts/add',
        name: 'add-account',
        builder: (context, state) => const AddAccountScreen(),
      ),
      GoRoute(
        path: '/accounts/unified',
        name: 'unified-accounts',
        builder: (context, state) => const UnifiedAccountsScreen(),
      ),
      GoRoute(
        path: '/accounts/mobile-money',
        name: 'add-mobile-money',
        builder: (context, state) => const MobileMoneyConnectionScreen(),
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
        path: '/analytics',
        name: 'analytics',
        builder: (context, state) => const SimplifiedAnalyticsScreen(),
      ),
      GoRoute(
        path: '/about',
        name: 'about',
        builder: (context, state) => const AboutScreen(),
      ),
      GoRoute(
        path: '/businesses',
        name: 'businesses',
        builder: (context, state) => const BusinessesScreen(),
      ),
      GoRoute(
        path: '/businesses/:businessId/ledger',
        name: 'business-ledger',
        builder: (context, state) {
          final business = state.extra as BusinessModel?;
          return BusinessLedgerScreen(
            businessId: state.pathParameters['businessId']!,
            businessName: business?.name ?? 'Entreprise',
            role: business?.role,
          );
        },
      ),
      GoRoute(
        path: '/settings/advanced',
        name: 'advanced-settings',
        builder: (context, state) => const AdvancedSettingsScreen(),
      ),
    ],
  );
});

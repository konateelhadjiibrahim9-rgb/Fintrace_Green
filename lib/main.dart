import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'firebase_options.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_config.dart';
import 'core/theme/theme_mode_provider.dart';
import 'core/constants/app_strings.dart';
import 'core/utils/app_logger.dart';
import 'presentation/router/app_router.dart';
import 'presentation/providers/theme_provider.dart';
import 'data/services/notification_service.dart';
import 'data/services/sync_service.dart';
import 'data/services/fcm_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize date formatting for FR locale
  await initializeDateFormatting('fr_FR', null);

  // Initialize Firebase
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    AppLogger.info('✅ Firebase initialized successfully');
  } catch (e) {
    AppLogger.error('❌ Firebase initialization error: $e');
  }

  await dotenv.load();

  // Initialize services
  try {
    await NotificationService().initialize();
    AppLogger.info('✅ Notification service initialized successfully');
  } catch (e) {
    AppLogger.error('❌ Notification service initialization error: $e');
  }

  try {
    await SyncService().initialize();
    AppLogger.info('✅ Sync service initialized successfully');
  } catch (e) {
    AppLogger.error('❌ Sync service initialization error: $e');
  }

  // Initialize FCM Service (only if user is logged in)
  try {
    // Check if user is logged in before initializing FCM
    // This prevents errors when user is not authenticated
    // await FCMService().initialize();
    // AppLogger.info('✅ FCM service initialized successfully');
  } catch (e) {
    AppLogger.error('❌ FCM service initialization error: $e');
  }

  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appRouter = ref.watch(appRouterProvider);
    final themeMode = ref.watch(themeProvider);

    // Convertir la chaîne de caractères en ThemeMode
    ThemeMode getThemeMode(String mode) {
      switch (mode) {
        case 'dark':
          return ThemeMode.dark;
        case 'light':
          return ThemeMode.light;
        case 'system':
        default:
          return ThemeMode.system;
      }
    }

    return MaterialApp.router(
      title: AppStrings.appName,
      theme: ThemeConfig.freeTheme,
      darkTheme: ThemeConfig.premiumTheme,
      themeMode: getThemeMode(themeMode),
      debugShowCheckedModeBanner: false,
      routerConfig: appRouter,
    );
  }
}

import 'package:flutter/foundation.dart';

/// Configuration de l'application FinTrace
///
/// Contient les constantes globales et les paramètres de configuration
class AppConfig {
  /// Version de l'application
  static const String appVersion = '1.0.0';

  /// Numéro de build
  static const String buildNumber = '1';

  /// URL de base de l'API backend
  ///
  /// En production, remplacez par l'URL réelle de votre backend
  /// Pour le développement local, utilisez l'IP de votre machine
  /// Pour éviter les erreurs de connexion, utilisez une URL de production ou désactivez la vérification
  static const String apiBaseUrl =
      'https://fintrace-backend-5scs.onrender.com/api';

  /// Timeout pour les requêtes API (en secondes)
  static const int apiTimeoutSeconds = 30;

  /// Activer le mode debug
  static const bool isDebugMode = kDebugMode;

  /// Nom de l'application
  static const String appName = 'FinTrace Green';

  AppConfig._();
}

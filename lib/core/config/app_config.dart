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
  static const String apiBaseUrl = 'http://192.168.100.22:3000/api';

  /// Timeout pour les requêtes API (en secondes)
  static const int apiTimeoutSeconds = 30;

  /// Activer le mode debug
  static const bool isDebugMode = true;

  /// Nom de l'application
  static const String appName = 'FinTrace Green';

  AppConfig._();
}

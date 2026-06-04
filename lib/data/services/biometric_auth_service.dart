import 'package:local_auth/local_auth.dart';
import 'package:fin_trace/core/utils/app_logger.dart';

class BiometricAuthService {
  static final LocalAuthentication _localAuth = LocalAuthentication();

  /// Check if biometric is available
  static Future<bool> isBiometricAvailable() async {
    try {
      final isDeviceSupported = await _localAuth.canCheckBiometrics;
      return isDeviceSupported;
    } catch (e) {
      AppLogger.error(
        'Error checking biometric availability',
        e,
        StackTrace.current,
      );
      return false;
    }
  }

  /// Get available biometrics
  static Future<List<BiometricType>> getAvailableBiometrics() async {
    try {
      return await _localAuth.getAvailableBiometrics();
    } catch (e) {
      AppLogger.error(
        'Error getting available biometrics',
        e,
        StackTrace.current,
      );
      return [];
    }
  }

  /// Authenticate with biometrics
  static Future<bool> authenticate({
    required String reason,
    bool stickyAuth = false,
  }) async {
    try {
      final isAvailable = await isBiometricAvailable();
      if (!isAvailable) {
        AppLogger.info('Biometric not available');
        return false;
      }

      final didAuthenticate = await _localAuth.authenticate(
        localizedReason: reason,
        options: AuthenticationOptions(
          stickyAuth: stickyAuth,
          biometricOnly: true,
        ),
      );

      if (didAuthenticate) {
        AppLogger.info('Biometric authentication successful');
      }

      return didAuthenticate;
    } catch (e) {
      AppLogger.error(
        'Error during biometric authentication',
        e,
        StackTrace.current,
      );
      return false;
    }
  }

  /// Stop authentication (for cancel)
  static Future<void> stopAuthentication() async {
    try {
      await _localAuth.stopAuthentication();
    } catch (e) {
      AppLogger.error('Error stopping authentication', e, StackTrace.current);
    }
  }

  /// Check if device is supported
  static Future<bool> isDeviceSupported() async {
    try {
      return await _localAuth.canCheckBiometrics;
    } catch (e) {
      AppLogger.error('Error checking device support', e, StackTrace.current);
      return false;
    }
  }
}

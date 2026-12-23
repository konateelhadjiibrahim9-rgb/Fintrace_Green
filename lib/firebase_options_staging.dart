import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;

/// Configuration Firebase de staging.
///
/// La clé Web est injectée par `--dart-define` et n'est jamais committée.
abstract final class StagingFirebaseOptions {
  static const projectId = 'fintrace-green-staging';
  static const authDomain = 'fintrace-green-staging.firebaseapp.com';
  static const storageBucket = 'fintrace-green-staging.firebasestorage.app';
  static const messagingSenderId = '834446017865';
  static const androidAppId = '1:834446017865:android:ceb1f4aea05a029c3fc698';
  static const webAppId = '1:834446017865:web:8646410d352ce7483fc698';
  static const apiKey = String.fromEnvironment('FINTRACE_STAGING_API_KEY');

  static FirebaseOptions get currentPlatform {
    if (apiKey.isEmpty) {
      throw StateError(
        'FINTRACE_STAGING_API_KEY doit être fourni pour le staging.',
      );
    }
    if (kIsWeb) {
      return const FirebaseOptions(
        apiKey: apiKey,
        appId: webAppId,
        messagingSenderId: messagingSenderId,
        projectId: projectId,
        authDomain: authDomain,
        storageBucket: storageBucket,
      );
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return const FirebaseOptions(
          apiKey: apiKey,
          appId: androidAppId,
          messagingSenderId: messagingSenderId,
          projectId: projectId,
          storageBucket: storageBucket,
        );
      case TargetPlatform.windows:
      case TargetPlatform.macOS:
      case TargetPlatform.iOS:
        return const FirebaseOptions(
          apiKey: apiKey,
          appId: webAppId,
          messagingSenderId: messagingSenderId,
          projectId: projectId,
          authDomain: authDomain,
          storageBucket: storageBucket,
        );
      case TargetPlatform.linux:
        throw UnsupportedError(
          'Firebase staging n’est pas configuré pour Linux.',
        );
      case TargetPlatform.fuchsia:
        throw UnsupportedError(
          'Firebase staging n’est pas configuré pour Fuchsia.',
        );
    }
  }
}

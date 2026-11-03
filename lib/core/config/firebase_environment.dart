import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kDebugMode, kIsWeb;

import '../../firebase_options.dart';

/// Runtime environment used by the application and integration tests.
///
/// The test environment is intentionally opt-in. It uses a separate Firebase
/// app id and the local Emulator Suite; it must never silently fall back to
/// the production project.
enum FintraceEnvironment { development, test, production }

abstract final class FirebaseEnvironment {
  static const productionProjectId = 'fintrace-green-pro';
  static const emulatorProjectId = 'fintrace-green-emulator';

  static const _declaredEnvironmentName = String.fromEnvironment(
    'FINTRACE_ENV',
    defaultValue: 'development',
  );
  static const _environmentOverride = String.fromEnvironment(
    'ENVIRONMENT',
    defaultValue: '',
  );
  static const _emulatorsRequested = bool.fromEnvironment(
    'FINTRACE_USE_EMULATORS',
    defaultValue: false,
  );
  static const _configuredEmulatorHost = String.fromEnvironment(
    'FIREBASE_EMULATOR_HOST',
    defaultValue: '',
  );

  static const authPort = 9099;
  static const firestorePort = 8080;
  static const storagePort = 9199;

  static bool _emulatorsConfigured = false;

  /// Debug builds and the explicit local environment are emulator-only.
  /// This prevents a debug build from silently using the Firebase project
  /// configured by google-services.json or the production Flutter options.
  static bool get isLocalMode =>
      kDebugMode ||
      _environmentOverride == 'local' ||
      _declaredEnvironmentName == 'test' ||
      _emulatorsRequested;

  static bool get useEmulators => isLocalMode;

  static String get _environmentName =>
      isLocalMode ? 'test' : _declaredEnvironmentName;

  static String get emulatorHost {
    if (_configuredEmulatorHost.isNotEmpty) {
      return _configuredEmulatorHost;
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return '10.0.2.2';
    }
    return '127.0.0.1';
  }

  static FintraceEnvironment get current {
    switch (_environmentName) {
      case 'development':
        return FintraceEnvironment.development;
      case 'test':
        return FintraceEnvironment.test;
      case 'production':
        return FintraceEnvironment.production;
      default:
        throw StateError(
          'FINTRACE_ENV doit être development, test ou production.',
        );
    }
  }

  static bool get isTest => current == FintraceEnvironment.test;

  static FirebaseOptions get options {
    if (isTest) {
      return const FirebaseOptions(
        apiKey: 'fintrace-emulator-api-key',
        appId: '1:000000000000:windows:fintrace-green-emulator',
        messagingSenderId: '000000000000',
        projectId: emulatorProjectId,
        authDomain: 'fintrace-green-emulator.firebaseapp.com',
        storageBucket: 'fintrace-green-emulator.appspot.com',
      );
    }

    return DefaultFirebaseOptions.currentPlatform;
  }

  /// Validates the test contract before any Firebase SDK call is made.
  static void assertIsolatedIntegrationTest() {
    validateTestTarget(
      environmentName: _environmentName,
      useEmulators: useEmulators,
      projectId: emulatorProjectId,
    );
  }

  /// Pure guard that is also covered by unit tests without starting Firebase.
  static void validateTestTarget({
    required String environmentName,
    required bool useEmulators,
    required String projectId,
  }) {
    if (environmentName != 'test') {
      throw StateError(
        'Les tests d’intégration Firebase exigent FINTRACE_ENV=test.',
      );
    }
    if (!useEmulators) {
      throw StateError(
        'Les tests d’intégration Firebase exigent FINTRACE_USE_EMULATORS=true.',
      );
    }
    if (projectId == productionProjectId || projectId != emulatorProjectId) {
      throw StateError(
        'Cible Firebase interdite pour les tests d’intégration: $projectId.',
      );
    }
  }

  static Future<FirebaseApp> initialize() async {
    if (isTest) {
      assertIsolatedIntegrationTest();
    } else if (useEmulators) {
      throw StateError(
        'Les émulateurs ne peuvent être utilisés qu’avec FINTRACE_ENV=test.',
      );
    }

    late final FirebaseApp app;
    try {
      app = Firebase.apps.isEmpty
          ? await Firebase.initializeApp(options: options)
          : Firebase.app();
    } on FirebaseException catch (error) {
      // Android may auto-create the native default app from google-services
      // before the Dart Firebase registry has observed it. Reuse that app
      // instead of attempting a second initialization.
      if (error.code != 'duplicate-app' || Firebase.apps.isEmpty) rethrow;
      app = Firebase.app();
    }

    _verifyInitializedTarget(app);
    if (isTest) {
      await _configureEmulators();
    }
    return app;
  }

  static void verifyInitializedTarget() {
    if (Firebase.apps.isEmpty) {
      throw StateError(
        'Firebase doit être initialisé avant la vérification de cible.',
      );
    }
    _verifyInitializedTarget(Firebase.app());
  }

  static void _verifyInitializedTarget(FirebaseApp app) {
    final projectId = app.options.projectId;
    if (isTest) {
      validateTestTarget(
        environmentName: _environmentName,
        useEmulators: useEmulators,
        projectId: projectId,
      );
      return;
    }

    if (current == FintraceEnvironment.production &&
        projectId != productionProjectId) {
      throw StateError(
        'La production FinTrace doit utiliser $productionProjectId, pas $projectId.',
      );
    }
  }

  static Future<void> _configureEmulators() async {
    if (_emulatorsConfigured) return;

    await FirebaseAuth.instance.useAuthEmulator(emulatorHost, authPort);
    FirebaseFirestore.instance.useFirestoreEmulator(
      emulatorHost,
      firestorePort,
    );
    FirebaseStorage.instance.useStorageEmulator(emulatorHost, storagePort);
    _emulatorsConfigured = true;
  }
}

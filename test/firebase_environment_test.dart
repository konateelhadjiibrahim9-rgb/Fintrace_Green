import 'package:flutter_test/flutter_test.dart';
import 'package:fin_trace/core/config/firebase_environment.dart';
import 'package:fin_trace/firebase_options_staging.dart';

void main() {
  group('FirebaseEnvironment test guard', () {
    test(
      'debug builds use the production target unless local mode is explicit',
      () {
        expect(FirebaseEnvironment.isLocalMode, isFalse);
        expect(FirebaseEnvironment.isTest, isFalse);
        expect(FirebaseEnvironment.useEmulators, isFalse);
        expect(FirebaseEnvironment.current, FintraceEnvironment.production);
        expect(
          FirebaseEnvironment.options.projectId,
          FirebaseEnvironment.productionProjectId,
        );
      },
    );

    test('accepts only the dedicated emulator project', () {
      expect(
        () => FirebaseEnvironment.validateTestTarget(
          environmentName: 'test',
          useEmulators: true,
          projectId: FirebaseEnvironment.emulatorProjectId,
        ),
        returnsNormally,
      );
    });

    test('keeps staging distinct from production and emulator targets', () {
      expect(
        FirebaseEnvironment.productionProjectId,
        isNot('fintrace-green-staging'),
      );
      expect(
        FirebaseEnvironment.emulatorProjectId,
        isNot('fintrace-green-staging'),
      );
      expect(FirebaseEnvironment.isStaging, isFalse);
      expect(StagingFirebaseOptions.projectId, 'fintrace-green-staging');
      expect(StagingFirebaseOptions.androidAppId, contains('834446017865'));
      expect(
        () => FirebaseEnvironment.validateStagingTarget(
          environmentName: 'staging',
          projectId: StagingFirebaseOptions.projectId,
        ),
        returnsNormally,
      );
      expect(
        () => FirebaseEnvironment.validateStagingTarget(
          environmentName: 'staging',
          projectId: FirebaseEnvironment.productionProjectId,
        ),
        throwsA(isA<StateError>()),
      );
      expect(
        () => FirebaseEnvironment.validateStagingTarget(
          environmentName: 'production',
          projectId: StagingFirebaseOptions.projectId,
        ),
        throwsA(isA<StateError>()),
      );
    });

    test('rejects a test run without emulator mode', () {
      expect(
        () => FirebaseEnvironment.validateTestTarget(
          environmentName: 'test',
          useEmulators: false,
          projectId: FirebaseEnvironment.emulatorProjectId,
        ),
        throwsA(isA<StateError>()),
      );
    });

    test('rejects the production project explicitly', () {
      expect(
        () => FirebaseEnvironment.validateTestTarget(
          environmentName: 'test',
          useEmulators: true,
          projectId: FirebaseEnvironment.productionProjectId,
        ),
        throwsA(isA<StateError>()),
      );
    });
  });
}

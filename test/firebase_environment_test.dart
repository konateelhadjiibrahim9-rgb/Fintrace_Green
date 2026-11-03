import 'package:flutter_test/flutter_test.dart';
import 'package:fin_trace/core/config/firebase_environment.dart';

void main() {
  group('FirebaseEnvironment test guard', () {
    test('debug builds are forced onto the local emulator target', () {
      expect(FirebaseEnvironment.isLocalMode, isTrue);
      expect(FirebaseEnvironment.isTest, isTrue);
      expect(FirebaseEnvironment.useEmulators, isTrue);
    });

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

import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fin_trace/presentation/providers/ai_provider.dart';
import 'package:fin_trace/presentation/providers/firebase_auth_provider.dart';

void main() {
  test(
    'unauthenticated state is an explicit provider error, not empty insights',
    () async {
      final container = ProviderContainer(
        overrides: [
          authStateProvider.overrideWith((ref) => Stream.value(null)),
        ],
      );
      addTearDown(container.dispose);

      await expectLater(
        container.read(aiInsightsProvider.future),
        throwsA(isA<AIAuthenticationRequiredException>()),
      );
    },
  );

  test('authentication stream errors remain provider errors', () async {
    final container = ProviderContainer(
      overrides: [
        authStateProvider.overrideWith(
          (ref) => Stream<User?>.error(StateError('auth unavailable')),
        ),
      ],
    );
    addTearDown(container.dispose);

    await expectLater(
      container.read(aiInsightsProvider.future),
      throwsA(isA<StateError>()),
    );
  });
}

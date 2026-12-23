import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fin_trace/presentation/providers/ai_provider.dart';
import 'package:fin_trace/presentation/widgets/ai_error_state.dart';

void main() {
  testWidgets('shows an actionable authentication message and retries', (
    tester,
  ) async {
    var retried = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AIErrorState(
            error: const AIAuthenticationRequiredException(),
            onRetry: () => retried = true,
          ),
        ),
      ),
    );

    expect(find.text('Impossible de charger cette analyse'), findsOneWidget);
    expect(find.textContaining('Connectez-vous'), findsOneWidget);
    await tester.tap(find.text('Réessayer'));
    expect(retried, isTrue);
  });
}

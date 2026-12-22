import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fin_trace/presentation/providers/unified_transaction_provider.dart';

void main() {
  test(
    'Mobile Money load failure propagates instead of becoming zero spend',
    () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final service = UnifiedTransactionService(
        container.read(unifiedTransactionServiceProvider).ref,
        classicTransactionsLoader: (_) async => [],
        mobileMoneyTransactionsLoader: (_) async =>
            throw StateError('Mobile Money indisponible'),
      );

      await expectLater(
        service.getAllTransactions('user-1'),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            contains('indisponible'),
          ),
        ),
      );
    },
  );
}

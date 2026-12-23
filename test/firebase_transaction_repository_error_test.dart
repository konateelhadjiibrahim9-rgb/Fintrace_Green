import 'package:flutter_test/flutter_test.dart';
import 'package:fin_trace/data/repositories/firebase_transaction_repository.dart';

void main() {
  group('transaction backend error messages', () {
    test('extracts the backend error.message field', () {
      final message = transactionBackendErrorMessageFromResponse({
        'success': false,
        'error': {'code': 'ACCOUNT_NOT_FOUND', 'message': 'Compte introuvable'},
      });

      expect(message, 'Compte introuvable');
    });

    test('prefers error.message and supports a top-level legacy message', () {
      expect(
        transactionBackendErrorMessageFromResponse({
          'error': {'message': '  Message backend  '},
          'message': 'Ancien format',
        }),
        'Message backend',
      );
      expect(
        transactionBackendErrorMessageFromResponse({
          'message': 'Erreur héritée',
        }),
        'Erreur héritée',
      );
    });

    test('uses a clear fallback when the response has no message', () {
      expect(
        transactionBackendErrorMessageFromResponse({
          'error': {'code': 'FAILED'},
        }),
        'Erreur transaction backend',
      );
      expect(
        transactionBackendErrorMessageFromResponse(null),
        'Erreur transaction backend',
      );
    });
  });
}

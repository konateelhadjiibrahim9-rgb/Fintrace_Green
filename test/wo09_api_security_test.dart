import 'package:dio/dio.dart';
import 'package:fin_trace/data/services/api_client.dart';
import 'package:fin_trace/data/services/premium_ai_api_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('WO-09 authenticated AI boundary', () {
    test('redacts financial payloads from AI request debug logs', () {
      expect(ApiClient.shouldRedactRequestBody('/ai/budget'), isTrue);
      expect(ApiClient.shouldRedactRequestBody('/ai/esg'), isTrue);
      expect(ApiClient.shouldRedactRequestBody('/transactions'), isFalse);
    });

    test(
      'does not silently fall back when the Firebase session is missing',
      () {
        expect(
          PremiumAIAPIService.isAuthenticationFailure(
            StateError('Session Firebase absente.'),
          ),
          isTrue,
        );
      },
    );

    test('does not silently fall back on unauthorized API responses', () {
      final request = RequestOptions(path: '/ai/esg');
      final error = DioException(
        requestOptions: request,
        response: Response(requestOptions: request, statusCode: 403),
      );
      expect(PremiumAIAPIService.isAuthenticationFailure(error), isTrue);
    });

    test('allows local fallback for a temporary backend outage', () {
      final request = RequestOptions(path: '/ai/budget');
      final error = DioException(
        requestOptions: request,
        response: Response(requestOptions: request, statusCode: 503),
      );
      expect(PremiumAIAPIService.isAuthenticationFailure(error), isFalse);
    });

    test(
      'bounds remote requests to the 100 most recent dated transactions',
      () {
        final transactions = List.generate(150, (index) {
          final day = DateTime(2026, 1, 1).add(Duration(days: index));
          return {
            'id': 'tx-$index',
            'date': day.toIso8601String(),
            'amount': index,
          };
        }).reversed.toList()..add({'id': 'without-date', 'amount': 999});

        final bounded = PremiumAIAPIService.boundedRecentTransactions(
          transactions,
        );

        expect(bounded, hasLength(PremiumAIAPIService.maxRemoteTransactions));
        expect(bounded.first['id'], 'tx-149');
        expect(bounded.last['id'], 'tx-50');
        expect(
          bounded.any((transaction) => transaction['id'] == 'without-date'),
          isFalse,
        );
        for (var index = 1; index < bounded.length; index++) {
          final previous = DateTime.parse(bounded[index - 1]['date'] as String);
          final current = DateTime.parse(bounded[index]['date'] as String);
          expect(previous.isBefore(current), isFalse);
        }
      },
    );
  });
}

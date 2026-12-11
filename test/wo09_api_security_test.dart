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

    test('does not silently fall back when the Firebase session is missing', () {
      expect(
        PremiumAIAPIService.isAuthenticationFailure(
          StateError('Session Firebase absente.'),
        ),
        isTrue,
      );
    });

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
  });
}

import 'package:dio/dio.dart';
import 'api_client.dart';

/// Authenticated client for the existing personal AI endpoints.
class PremiumAIAPIService {
  final ApiClient _client;

  PremiumAIAPIService(this._client);

  Future<Map<String, dynamic>> analyzeBudget({
    required List<Map<String, dynamic>> transactions,
    required Map<String, double> budgets,
    required int year,
    required int month,
  }) async {
    final response = await _client.post(
      '/ai/budget',
      data: {
        'transactions': transactions,
        'budget': {
          'byCategory': budgets,
          'period': {'year': year, 'month': month},
        },
      },
      options: await _client.authenticatedOptions(),
    );
    return _responseData(response.data);
  }

  Future<Map<String, dynamic>> analyzeESG({
    required List<Map<String, dynamic>> transactions,
    required Map<String, dynamic> userProfile,
  }) async {
    final response = await _client.post(
      '/ai/esg',
      data: {'transactions': transactions, 'userProfile': userProfile},
      options: await _client.authenticatedOptions(),
    );
    return _responseData(response.data);
  }

  static Map<String, dynamic> _responseData(dynamic response) {
    if (response is! Map<String, dynamic> || response['success'] != true) {
      throw const FormatException('Réponse IA backend invalide.');
    }
    final data = response['data'];
    if (data is! Map) {
      throw const FormatException('Données IA backend invalides.');
    }
    return Map<String, dynamic>.from(data);
  }

  /// Authentication failures must never be converted to a local/demo result.
  static bool isAuthenticationFailure(Object error) =>
      error is StateError ||
      (error is DioException &&
          (error.response?.statusCode == 401 ||
              error.response?.statusCode == 403));
}

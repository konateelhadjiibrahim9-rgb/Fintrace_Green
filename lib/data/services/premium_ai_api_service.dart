import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'api_client.dart';

/// Authenticated client for the existing personal AI endpoints.
class PremiumAIAPIService {
  static const maxRemoteTransactions = 100;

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
        'transactions': boundedRecentTransactions(transactions),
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
  }) async {
    final response = await _client.post(
      '/ai/esg',
      data: {'transactions': boundedRecentTransactions(transactions)},
      options: await _client.authenticatedOptions(),
    );
    return _responseData(response.data);
  }

  /// Keep only the newest dated transactions in remote AI requests.
  /// Local calculations can continue to use the full transaction history.
  @visibleForTesting
  static List<Map<String, dynamic>> boundedRecentTransactions(
    List<Map<String, dynamic>> transactions,
  ) {
    final sorted =
        transactions
            .where(
              (transaction) =>
                  DateTime.tryParse(transaction['date']?.toString() ?? '') !=
                  null,
            )
            .toList()
          ..sort((left, right) {
            final leftDate = DateTime.tryParse(left['date']?.toString() ?? '');
            final rightDate = DateTime.tryParse(
              right['date']?.toString() ?? '',
            );
            if (leftDate == null) return rightDate == null ? 0 : 1;
            if (rightDate == null) return -1;
            return rightDate.compareTo(leftDate);
          });
    return sorted.take(maxRemoteTransactions).toList(growable: false);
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

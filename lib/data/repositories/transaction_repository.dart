import 'package:dio/dio.dart';
import '../models/transaction_model.dart';
import '../services/api_client.dart';

class TransactionRepository {
  final ApiClient _apiClient = ApiClient();

  // Get all transactions
  Future<List<TransactionModel>> getTransactions({
    String? category,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final response = await _apiClient.get(
        '/transactions',
        queryParameters: {
          'category': ?category,
          if (startDate != null) 'startDate': startDate.toIso8601String(),
          if (endDate != null) 'endDate': endDate.toIso8601String(),
        },
      );

      final List<dynamic> data = response.data;
      return data.map((json) => TransactionModel.fromJson(json)).toList();
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // Get transaction by ID
  Future<TransactionModel> getTransaction(String id) async {
    try {
      final response = await _apiClient.get('/transactions/$id');
      return TransactionModel.fromJson(response.data);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // Create transaction
  Future<TransactionModel> createTransaction({
    required String title,
    required String description,
    required double amount,
    required String type,
    required String category,
    String? source,
    required DateTime date,
  }) async {
    try {
      final response = await _apiClient.post(
        '/transactions',
        data: {
          'title': title,
          'description': description,
          'amount': amount,
          'type': type,
          'category': category,
          'source': source,
          'date': date.toIso8601String(),
        },
      );
      return TransactionModel.fromJson(response.data);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // Update transaction
  Future<TransactionModel> updateTransaction({
    required String id,
    required String title,
    required String description,
    required double amount,
    required String type,
    required String category,
    String? source,
    required DateTime date,
  }) async {
    try {
      final response = await _apiClient.put(
        '/transactions/$id',
        data: {
          'title': title,
          'description': description,
          'amount': amount,
          'type': type,
          'category': category,
          'source': source,
          'date': date.toIso8601String(),
        },
      );
      return TransactionModel.fromJson(response.data);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // Delete transaction
  Future<void> deleteTransaction(String id) async {
    try {
      await _apiClient.delete('/transactions/$id');
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // Get summary
  Future<Map<String, dynamic>> getSummary({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final response = await _apiClient.get(
        '/transactions/summary',
        queryParameters: {
          if (startDate != null) 'startDate': startDate.toIso8601String(),
          if (endDate != null) 'endDate': endDate.toIso8601String(),
        },
      );
      return response.data;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Exception _handleError(DioException error) {
    String message = 'Une erreur est survenue';

    if (error.response != null) {
      message = error.response?.data['message'] ?? message;
    }

    return Exception(message);
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:fin_trace/core/utils/app_logger.dart';
import 'package:fin_trace/data/models/recurring_transaction_model.dart';
import 'package:fin_trace/data/services/api_client.dart';

class RecurringTransactionRepository {
  final FirebaseFirestore _firestore;
  final ApiClient _apiClient = ApiClient();

  RecurringTransactionRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _userCollection(String userId) =>
      _firestore
          .collection('users')
          .doc(userId)
          .collection('recurring_transactions');

  Map<String, dynamic> _planningPayload(RecurringTransactionModel transaction) {
    return {
      'id': transaction.id,
      'title': transaction.title,
      'description': transaction.description,
      'amount': transaction.amount,
      'category': transaction.category,
      'source': transaction.source,
      'type': transaction.type.name,
      'frequency': transaction.frequency.name,
      'startDate': transaction.startDate.toIso8601String(),
      'endType': transaction.endType.name,
      'endAfterCount': transaction.endAfterCount,
      'endDate': transaction.endDate?.toIso8601String(),
      'daysOfWeek': transaction.daysOfWeek,
      'dayOfMonth': transaction.dayOfMonth,
      'isEnabled': transaction.isEnabled,
    };
  }

  RecurringTransactionModel _fromApi(Response<dynamic> response) {
    final body = response.data;
    final raw = body is Map ? body['data'] : null;
    if (raw is! Map) throw StateError('Réponse récurrence backend invalide.');
    final data = Map<String, dynamic>.from(raw);
    for (final field in [
      'startDate',
      'endDate',
      'lastExecutedAt',
      'createdAt',
      'updatedAt',
    ]) {
      final value = data[field];
      if (value is String)
        data[field] = Timestamp.fromDate(DateTime.parse(value));
    }
    return RecurringTransactionModel.fromJson(data, data['id'] as String);
  }

  Future<Options> _authorizedOptions() => _apiClient.authenticatedOptions();

  // Create recurring transaction
  Future<RecurringTransactionModel> create(
    RecurringTransactionModel transaction,
  ) async {
    try {
      final response = await _apiClient.post(
        '/recurring-transactions',
        data: _planningPayload(transaction),
        options: await _authorizedOptions(),
      );
      final created = _fromApi(response);
      AppLogger.info('Recurring transaction created: ${transaction.id}');
      return created;
    } catch (e) {
      AppLogger.error(
        'Error creating recurring transaction',
        e,
        StackTrace.current,
      );
      rethrow;
    }
  }

  // Get all recurring transactions for user
  Future<List<RecurringTransactionModel>> getByUserId(String userId) async {
    try {
      final snapshot = await _userCollection(userId)
          .where('userId', isEqualTo: userId)
          .orderBy('startDate', descending: true)
          .get();

      return snapshot.docs
          .map(
            (doc) =>
                RecurringTransactionModel.fromJson({...doc.data()}, doc.id),
          )
          .toList();
    } catch (e) {
      AppLogger.error(
        'Error fetching recurring transactions',
        e,
        StackTrace.current,
      );
      rethrow;
    }
  }

  // Get active recurring transactions
  Future<List<RecurringTransactionModel>> getActiveByUserId(
    String userId,
  ) async {
    try {
      final snapshot = await _userCollection(userId)
          .where('userId', isEqualTo: userId)
          .where('isActive', isEqualTo: true)
          .orderBy('startDate')
          .get();

      return snapshot.docs
          .map(
            (doc) =>
                RecurringTransactionModel.fromJson({...doc.data()}, doc.id),
          )
          .toList();
    } catch (e) {
      AppLogger.error(
        'Error fetching active recurring transactions',
        e,
        StackTrace.current,
      );
      rethrow;
    }
  }

  // Update recurring transaction
  Future<RecurringTransactionModel> update(
    RecurringTransactionModel transaction,
  ) async {
    try {
      final response = await _apiClient.put(
        '/recurring-transactions/${transaction.id}',
        data: _planningPayload(transaction),
        options: await _authorizedOptions(),
      );
      final updated = _fromApi(response);
      AppLogger.info('Recurring transaction updated: ${transaction.id}');
      return updated;
    } catch (e) {
      AppLogger.error(
        'Error updating recurring transaction',
        e,
        StackTrace.current,
      );
      rethrow;
    }
  }

  // Delete recurring transaction
  Future<void> delete(String userId, String id) async {
    try {
      await _apiClient.delete(
        '/recurring-transactions/$id',
        options: await _authorizedOptions(),
      );
      AppLogger.info('Recurring transaction deleted: $id');
    } catch (e) {
      AppLogger.error(
        'Error deleting recurring transaction',
        e,
        StackTrace.current,
      );
      rethrow;
    }
  }

  Future<RecurringTransactionModel> markExecuted(
    String userId,
    String id,
    int? remainingCount,
  ) async {
    final response = await _apiClient.post(
      '/recurring-transactions/$id/execution',
      data: {'remainingCount': remainingCount},
      options: await _authorizedOptions(),
    );
    return _fromApi(response);
  }

  // Stream recurring transactions for user
  Stream<List<RecurringTransactionModel>> streamByUserId(String userId) {
    return _userCollection(userId)
        .where('userId', isEqualTo: userId)
        .orderBy('startDate', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (doc) =>
                    RecurringTransactionModel.fromJson({...doc.data()}, doc.id),
              )
              .toList(),
        );
  }

  // Get recurring transactions for account
  Future<List<RecurringTransactionModel>> getByAccountId(
    String userId,
    String accountId,
  ) async {
    try {
      final snapshot = await _userCollection(userId)
          .where('userId', isEqualTo: userId)
          .where('accountId', isEqualTo: accountId)
          .get();

      return snapshot.docs
          .map(
            (doc) =>
                RecurringTransactionModel.fromJson({...doc.data()}, doc.id),
          )
          .toList();
    } catch (e) {
      AppLogger.error(
        'Error fetching recurring transactions by account',
        e,
        StackTrace.current,
      );
      rethrow;
    }
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:fin_trace/core/utils/app_logger.dart';
import 'package:fin_trace/data/models/savings_goal_model.dart';
import 'package:fin_trace/data/services/api_client.dart';

class SavingsGoalRepository {
  final FirebaseFirestore _firestore;
  final ApiClient _apiClient = ApiClient();

  SavingsGoalRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  Future<Options> _authorizedOptions(String idempotencyKey) async {
    final options = await _apiClient.authenticatedOptions();
    return Options(
      headers: {...options.headers ?? {}, 'Idempotency-Key': idempotencyKey},
    );
  }

  Map<String, dynamic> _responseData(Response<dynamic> response) {
    final body = response.data;
    if (body is Map && body['success'] == true && body['data'] is Map) {
      return Map<String, dynamic>.from(body['data'] as Map);
    }
    throw StateError('Réponse objectif d’épargne backend invalide.');
  }

  CollectionReference<Map<String, dynamic>> _goals(String userId) =>
      _firestore.collection('users').doc(userId).collection('savings_goals');

  // A non-zero goal must be created through a contribution backed by an
  // account and a ledger entry.
  Future<SavingsGoalModel> create(SavingsGoalModel goal) async {
    try {
      if (goal.currentAmount != 0) {
        throw StateError(
          'Un objectif doit commencer à zéro et être alimenté par une contribution',
        );
      }
      final response = await _apiClient.post(
        '/savings-goals',
        data: {
          'id': goal.id,
          'name': goal.name,
          'description': goal.description,
          'targetAmount': goal.targetAmount,
          'deadline': goal.deadline.toIso8601String(),
          'icon': goal.icon,
          'color': goal.color,
          'sourceAccountIds': goal.sourceAccountIds,
          'targetAccountId': goal.targetAccountId,
        },
        options: await _authorizedOptions('savings-goal-create-${goal.id}'),
      );
      return SavingsGoalModel.fromJson(_responseData(response));
    } catch (e) {
      AppLogger.error('Error creating savings goal', e, StackTrace.current);
      rethrow;
    }
  }

  Future<List<SavingsGoalModel>> getByUserId(String userId) async {
    try {
      final snapshot = await _goals(userId).orderBy('deadline').get();
      return snapshot.docs
          .map(
            (doc) => SavingsGoalModel.fromJson({...doc.data(), 'id': doc.id}),
          )
          .toList();
    } catch (e) {
      AppLogger.error('Error fetching savings goals', e, StackTrace.current);
      rethrow;
    }
  }

  Future<List<SavingsGoalModel>> getActiveByUserId(String userId) async {
    try {
      final snapshot = await _goals(
        userId,
      ).where('isCompleted', isEqualTo: false).orderBy('deadline').get();
      return snapshot.docs
          .map(
            (doc) => SavingsGoalModel.fromJson({...doc.data(), 'id': doc.id}),
          )
          .toList();
    } catch (e) {
      AppLogger.error(
        'Error fetching active savings goals',
        e,
        StackTrace.current,
      );
      rethrow;
    }
  }

  // Metadata edits cannot alter the financially-backed currentAmount.
  Future<SavingsGoalModel> update(SavingsGoalModel goal) async {
    try {
      final response = await _apiClient.put(
        '/savings-goals/${goal.id}',
        data: {
          'name': goal.name,
          'description': goal.description,
          'targetAmount': goal.targetAmount,
          'deadline': goal.deadline.toIso8601String(),
          'icon': goal.icon,
          'color': goal.color,
          'sourceAccountIds': goal.sourceAccountIds,
          'targetAccountId': goal.targetAccountId,
        },
        options: await _authorizedOptions(
          'savings-goal-update-${goal.id}-${goal.updatedAt.microsecondsSinceEpoch}',
        ),
      );
      return SavingsGoalModel.fromJson(_responseData(response));
    } catch (e) {
      AppLogger.error('Error updating savings goal', e, StackTrace.current);
      rethrow;
    }
  }

  // A non-empty goal cannot be deleted independently of its contributions.
  Future<void> delete(String userId, String goalId) async {
    try {
      await _apiClient.delete(
        '/savings-goals/$goalId',
        options: await _authorizedOptions(
          'savings-goal-delete-$userId-$goalId',
        ),
      );
    } catch (e) {
      AppLogger.error('Error deleting savings goal', e, StackTrace.current);
      rethrow;
    }
  }

  Stream<List<SavingsGoalModel>> streamByUserId(String userId) {
    return _goals(userId)
        .orderBy('deadline')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (doc) =>
                    SavingsGoalModel.fromJson({...doc.data(), 'id': doc.id}),
              )
              .toList(),
        );
  }

  Future<SavingsGoalModel> contribute({
    required String userId,
    required String goalId,
    required String sourceAccountId,
    required SavingsGoalSourceAccountType sourceType,
    required double amount,
    required String contributionId,
    DateTime? contributionDate,
  }) async {
    // Backend failures propagate as DioException. Its response payload uses
    // the shared `{ error: { code, message } }` envelope.
    if (sourceAccountId.trim().isEmpty ||
        contributionId.trim().isEmpty ||
        !amount.isFinite ||
        amount <= 0) {
      throw ArgumentError('Données de contribution invalides');
    }
    final response = await _apiClient.post(
      '/savings-goals/$goalId/contributions',
      data: {
        'sourceAccountId': sourceAccountId,
        'sourceType': sourceType.name,
        'amount': amount,
        'contributionId': contributionId,
        'contributionDate': contributionDate?.toIso8601String(),
      },
      options: await _authorizedOptions(
        'savings-contribution-create-$contributionId',
      ),
    );
    return SavingsGoalModel.fromJson(_responseData(response));
  }

  // Contribution mutations are handled atomically by the backend. These
  // legacy helpers intentionally no longer contain a Firestore write path.

  // Mobile Money contributions use the same backend contract as bank
  // contributions. No provider call or client-side Firestore write is made.

  Future<SavingsGoalModel> updateContribution({
    required String userId,
    required String contributionId,
    required SavingsGoalSourceAccountType sourceType,
    required double newAmount,
  }) async {
    if (!newAmount.isFinite || newAmount <= 0) {
      throw ArgumentError.value(newAmount, 'newAmount');
    }
    final response = await _apiClient.put(
      '/savings-goals/contributions/$contributionId',
      data: {'sourceType': sourceType.name, 'newAmount': newAmount},
      options: await _authorizedOptions(
        'savings-contribution-update-$userId-$contributionId-$newAmount',
      ),
    );
    return SavingsGoalModel.fromJson(_responseData(response));
  }

  Future<SavingsGoalModel> deleteContribution({
    required String userId,
    required String contributionId,
    required SavingsGoalSourceAccountType sourceType,
  }) async {
    final response = await _apiClient.delete(
      '/savings-goals/contributions/$contributionId',
      data: {'sourceType': sourceType.name},
      options: await _authorizedOptions(
        'savings-contribution-delete-$userId-$contributionId',
      ),
    );
    return SavingsGoalModel.fromJson(_responseData(response));
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:fin_trace/data/services/firebase_service.dart';
import 'package:fin_trace/data/models/mobile_money_transaction.dart';
import 'package:fin_trace/data/models/transaction_model.dart';
import 'package:fin_trace/core/utils/app_logger.dart';
import 'package:fin_trace/data/services/api_client.dart';

class MobileMoneyTransactionRepository {
  final FirebaseService _firebaseService = FirebaseService();
  final ApiClient _apiClient = ApiClient();

  Future<Options> _authorizedOptions() => _apiClient.authenticatedOptions();

  MobileMoneyTransaction _responseTransaction(Response<dynamic> response) {
    final body = response.data;
    if (body is Map && body['success'] == true && body['data'] is Map) {
      return MobileMoneyTransaction.fromJson(
        Map<String, dynamic>.from(body['data'] as Map),
      );
    }
    throw StateError('Réponse Mobile Money backend invalide.');
  }

  Map<String, dynamic> _apiPayload(
    MobileMoneyTransaction transaction, {
    required String idempotencyKey,
  }) {
    return {
      'id': transaction.id,
      'accountType': transaction.accountType.wireValue,
      'mobileMoneyAccountId': transaction.mobileMoneyAccountId,
      'provider': transaction.provider.code,
      'externalId': transaction.externalId,
      'type': transaction.type.name,
      'status': transaction.status.name,
      'amount': transaction.amount,
      'currency': transaction.currency,
      'description': transaction.description,
      'counterparty': transaction.counterparty,
      'transactionDate': transaction.transactionDate.toIso8601String(),
      'imported': transaction.imported,
      'importedTransactionId': transaction.importedTransactionId,
      'rawData': transaction.rawData,
      'idempotencyKey': idempotencyKey,
    };
  }

  Future<MobileMoneyTransaction> createTransaction(
    MobileMoneyTransaction transaction,
  ) async {
    try {
      final newTransaction = transaction.copyWith(
        id: transaction.id.isEmpty
            ? '${transaction.userId}-${DateTime.now().microsecondsSinceEpoch}'
            : transaction.id,
        createdAt: DateTime.now(),
      );
      final response = await _apiClient.post(
        '/transactions',
        data: _apiPayload(
          newTransaction,
          idempotencyKey: 'mobile-money-create-${newTransaction.id}',
        ),
        options: await _authorizedOptions(),
      );
      final created = _responseTransaction(response);
      AppLogger.info(
        'Transaction Mobile Money créée via backend: ${created.id}',
      );
      return created;
    } catch (e, st) {
      AppLogger.error('Erreur création transaction Mobile Money', e, st);
      rethrow;
    }
  }

  Future<void> updateTransaction(MobileMoneyTransaction transaction) async {
    try {
      await _apiClient.put(
        '/transactions/${transaction.id}',
        data: _apiPayload(
          transaction,
          idempotencyKey:
              'mobile-money-update-${transaction.id}-${transaction.transactionDate.microsecondsSinceEpoch}',
        ),
        options: await _authorizedOptions(),
      );

      AppLogger.info('Transaction Mobile Money mise à jour: ${transaction.id}');
    } catch (e, st) {
      AppLogger.error('Erreur mise à jour transaction Mobile Money', e, st);
      rethrow;
    }
  }

  Future<void> deleteTransaction(String userId, String transactionId) async {
    try {
      await _apiClient.delete(
        '/transactions/$transactionId',
        data: {
          'accountType': TransactionAccountType.mobileMoney.wireValue,
          'idempotencyKey': 'mobile-money-delete-$transactionId',
        },
        options: await _authorizedOptions(),
      );

      AppLogger.info('Transaction Mobile Money supprimée: $transactionId');
    } catch (e, st) {
      AppLogger.error('Erreur suppression transaction Mobile Money', e, st);
      rethrow;
    }
  }

  Future<MobileMoneyTransaction?> getTransaction(
    String userId,
    String transactionId,
  ) async {
    try {
      final doc = await _firebaseService.firestore
          .collection('users')
          .doc(userId)
          .collection('mobileMoneyTransactions')
          .doc(transactionId)
          .get();

      if (!doc.exists) return null;

      return MobileMoneyTransaction.fromJson(doc.data()!);
    } catch (e, st) {
      AppLogger.error('Erreur récupération transaction Mobile Money', e, st);
      rethrow;
    }
  }

  Future<MobileMoneyTransaction?> getTransactionByExternalId(
    String userId,
    String externalId,
  ) async {
    try {
      final snapshot = await _firebaseService.firestore
          .collection('users')
          .doc(userId)
          .collection('mobileMoneyTransactions')
          .where('externalId', isEqualTo: externalId)
          .limit(1)
          .get();

      if (snapshot.docs.isEmpty) return null;

      return MobileMoneyTransaction.fromJson(snapshot.docs.first.data());
    } catch (e, st) {
      AppLogger.error('Erreur récupération transaction par externalId', e, st);
      rethrow;
    }
  }

  Stream<List<MobileMoneyTransaction>> watchTransactions({
    required String userId,
    String? mobileMoneyAccountId,
    bool? imported,
    DateTime? startDate,
    DateTime? endDate,
    int limit = 100,
  }) {
    try {
      Query<Map<String, dynamic>> query = _firebaseService.firestore
          .collection('users')
          .doc(userId)
          .collection('mobileMoneyTransactions');

      if (mobileMoneyAccountId != null) {
        query = query.where(
          'mobileMoneyAccountId',
          isEqualTo: mobileMoneyAccountId,
        );
      }

      if (imported != null) {
        query = query.where('imported', isEqualTo: imported);
      }

      query = query.orderBy('transactionDate', descending: true).limit(limit);

      AppLogger.info(
        '📱 MM Repository: Configuration stream pour userId=$userId, accountId=$mobileMoneyAccountId',
      );

      return query.snapshots().map((snapshot) {
        AppLogger.info(
          '📱 MM Repository: Stream reçu ${snapshot.docs.length} documents',
        );
        var transactions = snapshot.docs
            .map((doc) => MobileMoneyTransaction.fromJson(doc.data()))
            .toList();

        if (startDate != null) {
          transactions = transactions
              .where(
                (t) =>
                    t.transactionDate.isAfter(startDate) ||
                    t.transactionDate.isAtSameMomentAs(startDate),
              )
              .toList();
        }

        if (endDate != null) {
          transactions = transactions
              .where(
                (t) =>
                    t.transactionDate.isBefore(endDate) ||
                    t.transactionDate.isAtSameMomentAs(endDate),
              )
              .toList();
        }

        return transactions;
      });
    } catch (e, st) {
      AppLogger.error('Erreur stream transactions Mobile Money', e, st);
      rethrow;
    }
  }

  Future<List<MobileMoneyTransaction>> getTransactions({
    required String userId,
    String? mobileMoneyAccountId,
    bool? imported,
    DateTime? startDate,
    DateTime? endDate,
    int limit = 100,
  }) async {
    try {
      Query<Map<String, dynamic>> query = _firebaseService.firestore
          .collection('users')
          .doc(userId)
          .collection('mobileMoneyTransactions');

      if (mobileMoneyAccountId != null) {
        query = query.where(
          'mobileMoneyAccountId',
          isEqualTo: mobileMoneyAccountId,
        );
      }

      if (imported != null) {
        query = query.where('imported', isEqualTo: imported);
      }

      query = query.orderBy('transactionDate', descending: true).limit(limit);

      final snapshot = await query.get();

      var transactions = snapshot.docs
          .map((doc) => MobileMoneyTransaction.fromJson(doc.data()))
          .toList();

      if (startDate != null) {
        transactions = transactions
            .where(
              (t) =>
                  t.transactionDate.isAfter(startDate) ||
                  t.transactionDate.isAtSameMomentAs(startDate),
            )
            .toList();
      }

      if (endDate != null) {
        transactions = transactions
            .where(
              (t) =>
                  t.transactionDate.isBefore(endDate) ||
                  t.transactionDate.isAtSameMomentAs(endDate),
            )
            .toList();
      }

      return transactions;
    } catch (e, st) {
      AppLogger.error('Erreur récupération transactions Mobile Money', e, st);
      rethrow;
    }
  }

  Future<void> markAsImported(
    String userId,
    String transactionId,
    String importedTransactionId,
  ) async {
    try {
      final existing = await getTransaction(userId, transactionId);
      if (existing == null) {
        throw StateError(
          'Transaction Mobile Money introuvable: $transactionId',
        );
      }
      await updateTransaction(
        existing.copyWith(
          imported: true,
          importedTransactionId: importedTransactionId,
        ),
      );

      AppLogger.info('Transaction marquée comme importée: $transactionId');
    } catch (e, st) {
      AppLogger.error('Erreur marquage transaction importée', e, st);
      rethrow;
    }
  }

  Future<int> getUnimportedCount(String userId) async {
    try {
      final snapshot = await _firebaseService.firestore
          .collection('users')
          .doc(userId)
          .collection('mobileMoneyTransactions')
          .where('imported', isEqualTo: false)
          .count()
          .get();

      return snapshot.count ?? 0;
    } catch (e, st) {
      AppLogger.error('Erreur comptage transactions non importées', e, st);
      return 0;
    }
  }
}

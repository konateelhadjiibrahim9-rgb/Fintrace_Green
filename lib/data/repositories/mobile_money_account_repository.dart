import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:fin_trace/data/services/firebase_service.dart';
import 'package:fin_trace/data/models/mobile_money_account.dart';
import 'package:fin_trace/core/utils/app_logger.dart';
import 'package:fin_trace/data/services/api_client.dart';

class MobileMoneyAccountRepository {
  final FirebaseService _firebaseService = FirebaseService();
  final ApiClient _apiClient = ApiClient();

  Future<Options> _authorizedOptions() => _apiClient.authenticatedOptions();

  Map<String, dynamic> _responseData(Response<dynamic> response) {
    final body = response.data;
    if (body is Map && body['success'] == true && body['data'] is Map) {
      return Map<String, dynamic>.from(body['data'] as Map);
    }
    throw StateError('Réponse compte Mobile Money backend invalide.');
  }

  Future<MobileMoneyAccount> createAccount(MobileMoneyAccount account) async {
    try {
      final accountId = account.id.trim().isEmpty
          ? 'mm-${DateTime.now().microsecondsSinceEpoch}'
          : account.id;
      final response = await _apiClient.post(
        '/accounts/me',
        data: {
          'id': accountId,
          'accountType': 'mobileMoney',
          'provider': account.provider.code,
          'phoneNumber': account.phoneNumber,
          'accountName': account.accountName,
          'initialBalance': account.currentBalance,
          'currency': account.currency,
          'isActive': account.isActive,
          'isDefault': account.isDefault,
          'color': account.color,
          'icon': account.icon,
        },
        options: Options(
          headers: {
            ...(await _authorizedOptions()).headers ?? {},
            'Idempotency-Key': 'account-create-$accountId',
          },
        ),
      );
      return MobileMoneyAccount.fromJson(_responseData(response));
    } catch (e, st) {
      AppLogger.error('Erreur création compte Mobile Money', e, st);
      rethrow;
    }
  }

  Future<void> updateAccount(MobileMoneyAccount account) async {
    try {
      await _apiClient.put(
        '/accounts/me/${account.id}',
        data: {
          'accountName': account.accountName,
          'provider': account.provider.code,
          'phoneNumber': account.phoneNumber,
          'isActive': account.isActive,
          'currency': account.currency,
          'isDefault': account.isDefault,
          'color': account.color,
          'icon': account.icon,
        },
        options: Options(
          headers: {
            ...(await _authorizedOptions()).headers ?? {},
            'Idempotency-Key':
                'account-update-${account.id}-${account.updatedAt.microsecondsSinceEpoch}',
          },
        ),
      );

      AppLogger.info('Compte Mobile Money mis à jour: ${account.id}');
    } catch (e, st) {
      AppLogger.error('Erreur mise à jour compte Mobile Money', e, st);
      rethrow;
    }
  }

  Future<void> deleteAccount(String userId, String accountId) async {
    try {
      await _apiClient.delete(
        '/accounts/me/$accountId',
        options: Options(
          headers: {
            ...(await _authorizedOptions()).headers ?? {},
            'Idempotency-Key': 'account-delete-$userId-$accountId',
          },
        ),
      );

      AppLogger.info('Compte Mobile Money supprimé: $accountId');
    } catch (e, st) {
      AppLogger.error('Erreur suppression compte Mobile Money', e, st);
      rethrow;
    }
  }

  Future<MobileMoneyAccount?> getAccount(
    String userId,
    String accountId,
  ) async {
    try {
      final doc = await _firebaseService.firestore
          .collection('users')
          .doc(userId)
          .collection('mobileMoneyAccounts')
          .doc(accountId)
          .get();

      if (!doc.exists) return null;

      return MobileMoneyAccount.fromJson(doc.data()!);
    } catch (e, st) {
      AppLogger.error('Erreur récupération compte Mobile Money', e, st);
      rethrow;
    }
  }

  Stream<List<MobileMoneyAccount>> watchAccounts(String userId) {
    try {
      AppLogger.info('🔍 watchAccounts appelé pour userId: $userId');
      return _firebaseService.firestore
          .collection('users')
          .doc(userId)
          .collection('mobileMoneyAccounts')
          .orderBy('createdAt', descending: true)
          .snapshots()
          .map((snapshot) {
            AppLogger.info(
              '📊 Snapshot reçu avec ${snapshot.docs.length} documents',
            );
            final accounts = snapshot.docs.map((doc) {
              AppLogger.info('📄 Traitement document: ${doc.id}');
              AppLogger.info('📄 Données brutes: ${doc.data()}');
              try {
                final account = MobileMoneyAccount.fromJson(doc.data());
                AppLogger.info('✅ Compte désérialisé: ${account.accountName}');
                return account;
              } catch (e) {
                AppLogger.error('❌ Erreur désérialisation: $e');
                rethrow;
              }
            }).toList();
            AppLogger.info(
              '🎉 Retour de ${accounts.length} comptes Mobile Money',
            );
            return accounts;
          });
    } catch (e, st) {
      AppLogger.error('Erreur stream comptes Mobile Money', e, st);
      rethrow;
    }
  }

  Future<List<MobileMoneyAccount>> getAccounts(String userId) async {
    try {
      final snapshot = await _firebaseService.firestore
          .collection('users')
          .doc(userId)
          .collection('mobileMoneyAccounts')
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => MobileMoneyAccount.fromJson(doc.data()))
          .toList();
    } catch (e, st) {
      AppLogger.error('Erreur récupération comptes Mobile Money', e, st);
      rethrow;
    }
  }

  Future<void> updateSyncStatus({
    required String userId,
    required String accountId,
    DateTime? lastSyncDate,
    String? lastSyncError,
  }) async {
    try {
      final updates = <String, dynamic>{
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      };

      if (lastSyncDate != null) {
        updates['lastSyncDate'] = lastSyncDate.toIso8601String();
      }

      if (lastSyncError != null) {
        updates['lastSyncError'] = lastSyncError;
      } else {
        updates['lastSyncError'] = null;
      }

      await _apiClient.put(
        '/accounts/me/$accountId',
        data: updates,
        options: Options(
          headers: {
            ...(await _authorizedOptions()).headers ?? {},
            'Idempotency-Key':
                'account-sync-$accountId-${lastSyncDate?.microsecondsSinceEpoch ?? 'clear'}',
          },
        ),
      );

      AppLogger.info('Statut sync mis à jour pour compte: $accountId');
    } catch (e, st) {
      AppLogger.error('Erreur mise à jour statut sync', e, st);
      rethrow;
    }
  }
}

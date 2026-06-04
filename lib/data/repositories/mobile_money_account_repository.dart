import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fin_trace/data/services/firebase_service.dart';
import 'package:fin_trace/data/models/mobile_money_account.dart';
import 'package:fin_trace/core/utils/app_logger.dart';

class MobileMoneyAccountRepository {
  final FirebaseService _firebaseService = FirebaseService();

  Future<MobileMoneyAccount> createAccount(MobileMoneyAccount account) async {
    try {
      final docRef = _firebaseService.firestore
          .collection('users')
          .doc(account.userId)
          .collection('mobileMoneyAccounts')
          .doc();

      final now = DateTime.now();
      final newAccount = account.copyWith(
        id: docRef.id,
        createdAt: now,
        updatedAt: now,
      );

      await docRef.set(newAccount.toJson());
      AppLogger.info('Compte Mobile Money créé: ${newAccount.id}');
      return newAccount;
    } catch (e, st) {
      AppLogger.error('Erreur création compte Mobile Money', e, st);
      rethrow;
    }
  }

  Future<void> updateAccount(MobileMoneyAccount account) async {
    try {
      final updatedAccount = account.copyWith(updatedAt: DateTime.now());

      await _firebaseService.firestore
          .collection('users')
          .doc(account.userId)
          .collection('mobileMoneyAccounts')
          .doc(account.id)
          .update(updatedAccount.toJson());

      AppLogger.info('Compte Mobile Money mis à jour: ${account.id}');
    } catch (e, st) {
      AppLogger.error('Erreur mise à jour compte Mobile Money', e, st);
      rethrow;
    }
  }

  Future<void> deleteAccount(String userId, String accountId) async {
    try {
      await _firebaseService.firestore
          .collection('users')
          .doc(userId)
          .collection('mobileMoneyAccounts')
          .doc(accountId)
          .delete();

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
        updates['lastSyncDate'] = Timestamp.fromDate(lastSyncDate);
      }

      if (lastSyncError != null) {
        updates['lastSyncError'] = lastSyncError;
      } else {
        updates['lastSyncError'] = null;
      }

      await _firebaseService.firestore
          .collection('users')
          .doc(userId)
          .collection('mobileMoneyAccounts')
          .doc(accountId)
          .update(updates);

      AppLogger.info('Statut sync mis à jour pour compte: $accountId');
    } catch (e, st) {
      AppLogger.error('Erreur mise à jour statut sync', e, st);
      rethrow;
    }
  }
}

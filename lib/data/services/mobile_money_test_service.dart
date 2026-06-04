import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fin_trace/data/models/mobile_money_account.dart';
import 'package:fin_trace/data/models/mobile_money_provider.dart';
import 'package:fin_trace/data/models/mobile_money_transaction.dart';
import 'package:fin_trace/core/utils/app_logger.dart';

/// Service pour créer des comptes Mobile Money de test
class MobileMoneyTestService {
  static const String _collectionName = 'mobileMoneyAccounts';

  /// Crée des comptes Mobile Money de test pour un utilisateur
  static Future<void> createTestAccounts(String userId) async {
    try {
      final firestore = FirebaseFirestore.instance;
      final now = DateTime.now();

      // Liste des comptes de test à créer
      final testAccounts = [
        MobileMoneyAccount(
          id: '', // Sera généré par Firestore
          userId: userId,
          provider: MobileMoneyProvider.orangeMoney,
          phoneNumber: '+2250789654123',
          accountName: 'Orange Money Principal',
          isActive: true,
          createdAt: now,
          updatedAt: now,
          currentBalance: 50000.0,
          currency: 'XOF',
          isDefault: true,
          color: '#FF7900',
          icon: '🟠',
        ),
        MobileMoneyAccount(
          id: '', // Sera généré par Firestore
          userId: userId,
          provider: MobileMoneyProvider.mtnMoney,
          phoneNumber: '+2250745632145',
          accountName: 'MTN Mobile Money',
          isActive: true,
          createdAt: now,
          updatedAt: now,
          currentBalance: 75000.0,
          currency: 'XOF',
          isDefault: false,
          color: '#FFCC00',
          icon: '🟡',
        ),
        MobileMoneyAccount(
          id: '', // Sera généré par Firestore
          userId: userId,
          provider: MobileMoneyProvider.wave,
          phoneNumber: '+2250156789456',
          accountName: 'Wave Compte',
          isActive: true,
          createdAt: now,
          updatedAt: now,
          currentBalance: 120000.0,
          currency: 'XOF',
          isDefault: false,
          color: '#00D9A5',
          icon: '🌊',
        ),
        MobileMoneyAccount(
          id: '', // Sera généré par Firestore
          userId: userId,
          provider: MobileMoneyProvider.moovMoney,
          phoneNumber: '+2250547896321',
          accountName: 'Moov Money',
          isActive: true,
          createdAt: now,
          updatedAt: now,
          currentBalance: 35000.0,
          currency: 'XOF',
          isDefault: false,
          color: '#009FE3',
          icon: '🟢',
        ),
      ];

      // Créer chaque compte dans Firestore
      for (final account in testAccounts) {
        final docRef = firestore
            .collection('users')
            .doc(userId)
            .collection(_collectionName)
            .doc();

        final newAccount = account.copyWith(
          id: docRef.id,
          createdAt: now,
          updatedAt: now,
        );

        await docRef.set(newAccount.toJson());

        // Créer une transaction "Solde initial" pour le compte
        final transactionRef = firestore
            .collection('users')
            .doc(userId)
            .collection('mobileMoneyTransactions')
            .doc();

        final initialTransaction = MobileMoneyTransaction(
          id: transactionRef.id,
          userId: userId,
          mobileMoneyAccountId: newAccount.id,
          provider: newAccount.provider,
          externalId: 'INITIAL_${newAccount.id}',
          type: MobileMoneyTransactionType.deposit,
          status: MobileMoneyTransactionStatus.completed,
          amount: newAccount.currentBalance,
          currency: newAccount.currency,
          description: 'Solde initial',
          counterparty: 'Création du compte',
          transactionDate: now,
          imported: false,
          createdAt: now,
        );

        await transactionRef.set(initialTransaction.toJson());

        AppLogger.info(
          '✅ Compte ${newAccount.provider.displayName} créé avec solde initial: ${newAccount.currentBalance} FCFA',
        );
      }

      AppLogger.info('✅ Comptes Mobile Money de test créés avec succès!');
    } catch (e) {
      AppLogger.info('❌ Erreur création comptes de test: $e');
      rethrow;
    }
  }

  /// Vérifie si l'utilisateur a déjà des comptes Mobile Money
  static Future<bool> hasAccounts(String userId) async {
    try {
      final firestore = FirebaseFirestore.instance;
      final snapshot = await firestore
          .collection('users')
          .doc(userId)
          .collection(_collectionName)
          .limit(1)
          .get();

      return snapshot.docs.isNotEmpty;
    } catch (e) {
      AppLogger.info('❌ Erreur vérification comptes: $e');
      return false;
    }
  }
}

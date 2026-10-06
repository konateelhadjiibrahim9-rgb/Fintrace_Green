import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:fin_trace/data/models/transaction_model.dart';
import 'package:fin_trace/data/models/account_model.dart';
import 'package:fin_trace/data/repositories/account_repository.dart';
import 'package:fin_trace/data/repositories/firebase_transaction_repository.dart';

/// Script pour initialiser les comptes de test dans Firebase
/// Exécuter depuis: flutter run lib/scripts/setup_test_accounts.dart

class TestAccountSetup {
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final AccountRepository _accountRepository = AccountRepository();
  static final FirebaseTransactionRepository _transactionRepository =
      FirebaseTransactionRepository();

  // Comptes de test
  static const String testEmail1 = 'test@fintrace.ci';
  static const String testPassword1 = 'Test@123456';

  static const String testEmail2 = 'demo@fintrace.ci';
  static const String testPassword2 = 'Demo@123456';

  /// Créer les deux comptes de test
  static Future<void> setupTestAccounts() async {
    debugPrint('🚀 Création des comptes de test...\n');

    try {
      // Créer compte 1 avec données
      debugPrint('📝 Création compte 1: $testEmail1');
      await _createAccount(testEmail1, testPassword1, withTransactions: true);
      debugPrint('✅ Compte 1 créé\n');

      // Créer compte 2 vierge
      debugPrint('📝 Création compte 2: $testEmail2');
      await _createAccount(testEmail2, testPassword2, withTransactions: false);
      debugPrint('✅ Compte 2 créé\n');

      debugPrint('🎉 Tous les comptes de test sont prêts!');
      debugPrint('   test@fintrace.ci / Test@123456 (avec 10 transactions)');
      debugPrint('   demo@fintrace.ci / Demo@123456 (vierge)');
    } catch (e) {
      debugPrint('❌ Erreur: $e');
    }
  }

  /// Créer un compte utilisateur
  static Future<void> _createAccount(
    String email,
    String password, {
    required bool withTransactions,
  }) async {
    try {
      // Créer utilisateur Firebase Auth
      UserCredential userCredential = await _auth
          .createUserWithEmailAndPassword(email: email, password: password);

      String uid = userCredential.user!.uid;

      // Créer profil utilisateur dans Firestore
      await _firestore.collection('users').doc(uid).set({
        'uid': uid,
        'email': email,
        'displayName': email.split('@')[0],
        'photoUrl': null,
        'currency': 'FCFA',
        'language': 'fr',
        'notificationsEnabled': true,
        'createdAt': DateTime.now(),
        'updatedAt': DateTime.now(),
      });

      debugPrint('  ✅ Utilisateur créé: $uid');

      // Ajouter transactions si nécessaire
      if (withTransactions) {
        await _addTestTransactions(uid);
      }
    } catch (e) {
      debugPrint('  ❌ Erreur création: $e');
      rethrow;
    }
  }

  /// Ajouter les 10 transactions de test
  static Future<void> _addTestTransactions(String userId) async {
    final transactions = [
      {
        'title': 'Salaire',
        'description': 'Salaire mensuel',
        'amount': 500000.0,
        'type': TransactionType.income,
        'category': 'Revenus Salaires',
        'source': 'Employeur',
        'date': DateTime(2026, 1, 20, 8, 0),
      },
      {
        'title': 'Épicerie',
        'description': 'Marché local',
        'amount': 25000.0,
        'type': TransactionType.expense,
        'category': 'Nourriture',
        'date': DateTime(2026, 1, 19, 15, 30),
      },
      {
        'title': 'Essence',
        'description': 'Station service',
        'amount': 8500.0,
        'type': TransactionType.expense,
        'category': 'Transport',
        'date': DateTime(2026, 1, 18, 14, 0),
      },
      {
        'title': 'Divertissement',
        'description': 'Cinéma',
        'amount': 15000.0,
        'type': TransactionType.expense,
        'category': 'Divertissement',
        'date': DateTime(2026, 1, 17, 19, 0),
      },
      {
        'title': 'Loyer',
        'description': 'Loyer mensuel janvier',
        'amount': 150000.0,
        'type': TransactionType.expense,
        'category': 'Logement',
        'date': DateTime(2026, 1, 16, 10, 0),
      },
      {
        'title': 'Bonus',
        'description': 'Bonus performance',
        'amount': 100000.0,
        'type': TransactionType.income,
        'category': 'Revenus Salaires',
        'source': 'Employeur',
        'date': DateTime(2026, 1, 15, 8, 0),
      },
      {
        'title': 'Courses',
        'description': 'Supermarché',
        'amount': 35000.0,
        'type': TransactionType.expense,
        'category': 'Nourriture',
        'date': DateTime(2026, 1, 14, 17, 0),
      },
      {
        'title': 'Transport',
        'description': 'Taxi domicile',
        'amount': 5000.0,
        'type': TransactionType.expense,
        'category': 'Transport',
        'date': DateTime(2026, 1, 13, 22, 0),
      },
      {
        'title': 'Santé',
        'description': 'Consultation médecin',
        'amount': 30000.0,
        'type': TransactionType.expense,
        'category': 'Santé',
        'date': DateTime(2026, 1, 12, 11, 0),
      },
      {
        'title': 'Épargne',
        'description': 'Transfert épargne',
        'amount': 200000.0,
        'type': TransactionType.transfer,
        'category': 'Épargne',
        'source': 'Portefeuille',
        'date': DateTime(2026, 1, 11, 9, 0),
      },
    ];

    try {
      final now = DateTime.now();
      final mainAccount = await _accountRepository.createAccount(
        AccountModel(
          id: 'setup-main-$userId',
          userId: userId,
          name: 'Compte de test',
          type: 'CHECKING',
          initialBalance: 0,
          currentBalance: 0,
          currency: 'XOF',
          isDefault: true,
          color: '#1F77F2',
          icon: '💰',
          createdAt: now,
          updatedAt: now,
        ),
      );
      final savingsAccount = await _accountRepository.createAccount(
        AccountModel(
          id: 'setup-savings-$userId',
          userId: userId,
          name: 'Épargne de test',
          type: 'SAVINGS',
          initialBalance: 0,
          currentBalance: 0,
          currency: 'XOF',
          isDefault: false,
          color: '#2CA02C',
          icon: '🏦',
          createdAt: now,
          updatedAt: now,
        ),
      );

      for (var i = 0; i < transactions.length; i++) {
        final trans = transactions[i];
        final type = trans['type'] as TransactionType;
        await _transactionRepository.createTransaction(
          userId: userId,
          accountId: mainAccount.id,
          toAccountId: type == TransactionType.transfer
              ? savingsAccount.id
              : null,
          title: trans['title'] as String,
          description: trans['description'] as String,
          amount: (trans['amount'] as num).toDouble(),
          type: type,
          category: trans['category'] as String,
          source: trans['source'] as String?,
          date: trans['date'] as DateTime,
          idempotencyKey: 'setup-$userId-$i',
        );

        debugPrint('  ✅ Transaction ${i + 1}/10: ${trans['title']}');
      }

      debugPrint('  ✅ 10 transactions créées via le backend');
    } catch (e) {
      debugPrint('  ❌ Erreur ajout transactions: $e');
      rethrow;
    }
  }

  /// Supprimer les comptes de test (utile pour réinitialiser)
  static Future<void> deleteTestAccounts() async {
    debugPrint('⚠️  Suppression des comptes de test...\n');

    try {
      // Supprimer compte 1
      await _deleteAccount(testEmail1, testPassword1);
      debugPrint('✅ Compte 1 supprimé\n');

      // Supprimer compte 2
      await _deleteAccount(testEmail2, testPassword2);
      debugPrint('✅ Compte 2 supprimé\n');

      debugPrint('🎉 Comptes de test supprimés!');
    } catch (e) {
      debugPrint('❌ Erreur: $e');
    }
  }

  /// Supprimer un compte spécifique
  static Future<void> _deleteAccount(String email, String password) async {
    try {
      // Se connecter
      UserCredential userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      String uid = userCredential.user!.uid;

      // Supprimer documents Firestore
      await _firestore.collection('users').doc(uid).delete();

      // Supprimer utilisateur Firebase Auth
      await _auth.currentUser!.delete();

      debugPrint('  ✅ Compte supprimé: $email');
    } catch (e) {
      debugPrint('  ❌ Erreur suppression: $e');
      rethrow;
    }
  }
}

/// Point d'entrée principal
Future<void> main() async {
  debugPrint('''
╔════════════════════════════════════════════════╗
║   FinTrace - Setup Comptes de Test Firebase    ║
╚════════════════════════════════════════════════╝
  ''');

  // Appeler setup
  await TestAccountSetup.setupTestAccounts();

  // Si besoin de supprimer:
  // await TestAccountSetup.deleteTestAccounts();

  debugPrint('\n✅ Script terminé');
}

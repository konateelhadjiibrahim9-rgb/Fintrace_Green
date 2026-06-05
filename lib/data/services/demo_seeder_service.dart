import '../../core/utils/app_logger.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Service de peuplement démo pour générer instantanément un historique de transactions
/// Permet de créer des données de démonstration pour illustrer la puissance de l'IA et de l'interface ESG
class DemoSeederService {
  static final DemoSeederService _instance = DemoSeederService._internal();
  factory DemoSeederService() => _instance;
  DemoSeederService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Génère 10 transactions variées pour la démo
  /// Transactions "vertes", "neutres" et "à risque" avec valeurs ESG calculées
  Future<bool> seedDemoTransactions() async {
    try {
      AppLogger.info('🌱 Démarrage peuplement démo...');

      final currentUser = _auth.currentUser;
      if (currentUser == null) {
        AppLogger.error('❌ Utilisateur non connecté');
        return false;
      }

      final userId = currentUser.uid;
      final now = DateTime.now();

      // Transactions variées avec valeurs ESG calculées
      final transactions = _generateDemoTransactions(userId, now);

      // Injection en batch pour performance
      final batch = _firestore.batch();
      
      for (final transaction in transactions) {
        final docRef = _firestore.collection('transactions').doc();
        batch.set(docRef, transaction);
      }

      await batch.commit();

      AppLogger.info('✅ ${transactions.length} transactions démo injectées avec succès');
      return true;
    } catch (e) {
      AppLogger.error('❌ Erreur peuplement démo: $e');
      return false;
    }
  }

  /// Génère 10 transactions variées pour la démo
  List<Map<String, dynamic>> _generateDemoTransactions(String userId, DateTime now) {
    return [
      // Transaction 1: Carburant (à risque)
      {
        'userId': userId,
        'amount': 15000.0,
        'currency': 'XOF',
        'category': 'Transport',
        'description': 'Carburant essence',
        'date': Timestamp.fromDate(now.subtract(const Duration(days: 1))),
        'paymentMethod': 'Espèces',
        'esgScore': 15.0,
        'carbonFootprint': 2.5,
        'isEcoFriendly': false,
        'esgCategory': 'transport',
        'createdAt': Timestamp.fromDate(now.subtract(const Duration(days: 1))),
      },
      // Transaction 2: Électricité (neutre)
      {
        'userId': userId,
        'amount': 25000.0,
        'currency': 'XOF',
        'category': 'Énergie',
        'description': 'Facture électricité',
        'date': Timestamp.fromDate(now.subtract(const Duration(days: 2))),
        'paymentMethod': 'Mobile Money',
        'esgScore': 45.0,
        'carbonFootprint': 1.8,
        'isEcoFriendly': false,
        'esgCategory': 'energy',
        'createdAt': Timestamp.fromDate(now.subtract(const Duration(days: 2))),
      },
      // Transaction 3: Vélo (verte)
      {
        'userId': userId,
        'amount': 5000.0,
        'currency': 'XOF',
        'category': 'Transport',
        'description': 'Location vélo',
        'date': Timestamp.fromDate(now.subtract(const Duration(days: 3))),
        'paymentMethod': 'Espèces',
        'esgScore': 85.0,
        'carbonFootprint': 0.1,
        'isEcoFriendly': true,
        'esgCategory': 'transport',
        'createdAt': Timestamp.fromDate(now.subtract(const Duration(days: 3))),
      },
      // Transaction 4: Marché Bio (verte)
      {
        'userId': userId,
        'amount': 12000.0,
        'currency': 'XOF',
        'category': 'Alimentation',
        'description': 'Courses marché bio',
        'date': Timestamp.fromDate(now.subtract(const Duration(days: 4))),
        'paymentMethod': 'Carte Bancaire',
        'esgScore': 78.0,
        'carbonFootprint': 0.5,
        'isEcoFriendly': true,
        'esgCategory': 'food',
        'createdAt': Timestamp.fromDate(now.subtract(const Duration(days: 4))),
      },
      // Transaction 5: Paiement Loyer (neutre)
      {
        'userId': userId,
        'amount': 150000.0,
        'currency': 'XOF',
        'category': 'Logement',
        'description': 'Loyer mensuel',
        'date': Timestamp.fromDate(now.subtract(const Duration(days: 5))),
        'paymentMethod': 'Virement',
        'esgScore': 50.0,
        'carbonFootprint': 1.0,
        'isEcoFriendly': false,
        'esgCategory': 'housing',
        'createdAt': Timestamp.fromDate(now.subtract(const Duration(days: 5))),
      },
      // Transaction 6: Panneaux solaires (verte)
      {
        'userId': userId,
        'amount': 45000.0,
        'currency': 'XOF',
        'category': 'Énergie',
        'description': 'Installation panneaux solaires',
        'date': Timestamp.fromDate(now.subtract(const Duration(days: 6))),
        'paymentMethod': 'Mobile Money',
        'esgScore': 92.0,
        'carbonFootprint': -2.0,
        'isEcoFriendly': true,
        'esgCategory': 'energy',
        'createdAt': Timestamp.fromDate(now.subtract(const Duration(days: 6))),
      },
      // Transaction 7: Transport en commun (verte)
      {
        'userId': userId,
        'amount': 800.0,
        'currency': 'XOF',
        'category': 'Transport',
        'description': 'Bus SOTRA',
        'date': Timestamp.fromDate(now.subtract(const Duration(days: 7))),
        'paymentMethod': 'Espèces',
        'esgScore': 72.0,
        'carbonFootprint': 0.3,
        'isEcoFriendly': true,
        'esgCategory': 'transport',
        'createdAt': Timestamp.fromDate(now.subtract(const Duration(days: 7))),
      },
      // Transaction 8: Shopping (à risque)
      {
        'userId': userId,
        'amount': 35000.0,
        'currency': 'XOF',
        'category': 'Shopping',
        'description': 'Achat vêtements fast fashion',
        'date': Timestamp.fromDate(now.subtract(const Duration(days: 8))),
        'paymentMethod': 'Carte Bancaire',
        'esgScore': 25.0,
        'carbonFootprint': 3.2,
        'isEcoFriendly': false,
        'esgCategory': 'shopping',
        'createdAt': Timestamp.fromDate(now.subtract(const Duration(days: 8))),
      },
      // Transaction 9: Restaurant local (verte)
      {
        'userId': userId,
        'amount': 8000.0,
        'currency': 'XOF',
        'category': 'Alimentation',
        'description': 'Restaurant local',
        'date': Timestamp.fromDate(now.subtract(const Duration(days: 9))),
        'paymentMethod': 'Espèces',
        'esgScore': 65.0,
        'carbonFootprint': 0.8,
        'isEcoFriendly': true,
        'esgCategory': 'food',
        'createdAt': Timestamp.fromDate(now.subtract(const Duration(days: 9))),
      },
      // Transaction 10: Vêtements seconde main (verte)
      {
        'userId': userId,
        'amount': 15000.0,
        'currency': 'XOF',
        'category': 'Shopping',
        'description': 'Vêtements seconde main',
        'date': Timestamp.fromDate(now.subtract(const Duration(days: 10))),
        'paymentMethod': 'Espèces',
        'esgScore': 80.0,
        'carbonFootprint': 0.4,
        'isEcoFriendly': true,
        'esgCategory': 'shopping',
        'createdAt': Timestamp.fromDate(now.subtract(const Duration(days: 10))),
      },
    ];
  }

  /// Nettoie les transactions démo
  Future<bool> clearDemoTransactions() async {
    try {
      AppLogger.info('🧹 Nettoyage transactions démo...');

      final currentUser = _auth.currentUser;
      if (currentUser == null) {
        AppLogger.error('❌ Utilisateur non connecté');
        return false;
      }

      final snapshot = await _firestore
          .collection('transactions')
          .where('userId', isEqualTo: currentUser.uid)
          .get();

      final batch = _firestore.batch();
      
      for (final doc in snapshot.docs) {
        batch.delete(doc.reference);
      }

      await batch.commit();

      AppLogger.info('✅ ${snapshot.docs.length} transactions supprimées');
      return true;
    } catch (e) {
      AppLogger.error('❌ Erreur nettoyage démo: $e');
      return false;
    }
  }

  /// Vérifie si des transactions démo existent déjà
  Future<bool> hasDemoTransactions() async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) return false;

      final snapshot = await _firestore
          .collection('transactions')
          .where('userId', isEqualTo: currentUser.uid)
          .limit(1)
          .get();

      return snapshot.docs.isNotEmpty;
    } catch (e) {
      AppLogger.error('❌ Erreur vérification démo: $e');
      return false;
    }
  }
}

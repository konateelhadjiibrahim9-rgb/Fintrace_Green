import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Script de test pour basculement dynamique du flag isPremium
/// Valide la logique de segmentation Gratuit/Premium
class PremiumTestScript {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Bascule le statut Premium d'un utilisateur de test
  Future<bool> togglePremiumStatus(String userId, bool isPremium) async {
    try {
      await _firestore.collection('users').doc(userId).update({
        'isPremium': isPremium,
        'premiumUpdatedAt': FieldValue.serverTimestamp(),
      });
      return true;
    } catch (e) {
      print('Erreur basculement Premium: $e');
      return false;
    }
  }

  /// Crée un utilisateur de test avec statut Premium
  Future<String> createTestUser({bool isPremium = false}) async {
    try {
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: 'test${DateTime.now().millisecondsSinceEpoch}@example.com',
        password: 'test123456',
      );

      final userId = userCredential.user!.uid;

      await _firestore.collection('users').doc(userId).set({
        'email': userCredential.user!.email,
        'isPremium': isPremium,
        'createdAt': FieldValue.serverTimestamp(),
        'premiumUpdatedAt': isPremium ? FieldValue.serverTimestamp() : null,
      });

      return userId;
    } catch (e) {
      print('Erreur création utilisateur test: $e');
      return '';
    }
  }

  /// Supprime un utilisateur de test
  Future<void> deleteTestUser(String userId) async {
    try {
      await _firestore.collection('users').doc(userId).delete();
      await _auth.currentUser?.delete();
    } catch (e) {
      print('Erreur suppression utilisateur test: $e');
    }
  }

  /// Vérifie que les fonctionnalités Premium sont bloquées en mode Gratuit
  Future<bool> verifyPremiumBlocked(String userId) async {
    try {
      final userDoc = await _firestore.collection('users').doc(userId).get();
      final isPremium = userDoc.data()?['isPremium'] as bool? ?? false;

      // En mode Gratuit, certaines fonctionnalités doivent être bloquées
      if (!isPremium) {
        // Vérifier que l'utilisateur n'a pas accès aux widgets Premium
        final premiumAccess = userDoc.data()?['premiumAccess'] as bool? ?? false;
        return !premiumAccess;
      }

      return true;
    } catch (e) {
      print('Erreur vérification Premium bloqué: $e');
      return false;
    }
  }

  /// Vérifie que les fonctionnalités Premium sont débloquées en mode Premium
  Future<bool> verifyPremiumUnlocked(String userId) async {
    try {
      final userDoc = await _firestore.collection('users').doc(userId).get();
      final isPremium = userDoc.data()?['isPremium'] as bool? ?? false;

      // En mode Premium, les fonctionnalités doivent être débloquées
      if (isPremium) {
        final premiumAccess = userDoc.data()?['premiumAccess'] as bool? ?? false;
        return premiumAccess;
      }

      return false;
    } catch (e) {
      print('Erreur vérification Premium débloqué: $e');
      return false;
    }
  }
}

/// Tests unitaires pour le script de basculement Premium
void main() {
  group('Premium Test Script', () {
    late PremiumTestScript script;

    setUp(() {
      script = PremiumTestScript();
    });

    test('Créer utilisateur test Gratuit', () async {
      final userId = await script.createTestUser(isPremium: false);
      expect(userId, isNotEmpty);
      await script.deleteTestUser(userId);
    });

    test('Créer utilisateur test Premium', () async {
      final userId = await script.createTestUser(isPremium: true);
      expect(userId, isNotEmpty);
      await script.deleteTestUser(userId);
    });

    test('Basculer Gratuit vers Premium', () async {
      final userId = await script.createTestUser(isPremium: false);
      final success = await script.togglePremiumStatus(userId, true);
      expect(success, true);
      await script.deleteTestUser(userId);
    });

    test('Basculer Premium vers Gratuit', () async {
      final userId = await script.createTestUser(isPremium: true);
      final success = await script.togglePremiumStatus(userId, false);
      expect(success, true);
      await script.deleteTestUser(userId);
    });

    test('Vérifier Premium bloqué en mode Gratuit', () async {
      final userId = await script.createTestUser(isPremium: false);
      final blocked = await script.verifyPremiumBlocked(userId);
      expect(blocked, true);
      await script.deleteTestUser(userId);
    });

    test('Vérifier Premium débloqué en mode Premium', () async {
      final userId = await script.createTestUser(isPremium: true);
      final unlocked = await script.verifyPremiumUnlocked(userId);
      expect(unlocked, true);
      await script.deleteTestUser(userId);
    });
  });
}

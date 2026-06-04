import 'package:fin_trace/core/utils/app_logger.dart';
import 'package:fin_trace/data/models/budget_model.dart';
import 'package:fin_trace/data/services/firebase_service.dart';

class FirebaseBudgetRepository {
  final FirebaseService _firebaseService = FirebaseService();

  Future<void> createBudget(BudgetModel budget) async {
    try {
      AppLogger.info('📊 Création budget ${budget.category}');
      await _firebaseService.firestore
          .collection('users')
          .doc(budget.userId)
          .collection('budgets')
          .doc(budget.id)
          .set(budget.toJson());
      AppLogger.info('✅ Budget créé: ${budget.id}');
    } catch (e, st) {
      AppLogger.error('❌ Erreur création budget', e, st);
      rethrow;
    }
  }

  Future<void> updateBudget(BudgetModel budget) async {
    try {
      AppLogger.info('📊 Mise à jour budget ${budget.id}');
      await _firebaseService.firestore
          .collection('users')
          .doc(budget.userId)
          .collection('budgets')
          .doc(budget.id)
          .update(budget.toJson());
      AppLogger.info('✅ Budget mis à jour');
    } catch (e, st) {
      AppLogger.error('❌ Erreur mise à jour budget', e, st);
      rethrow;
    }
  }

  Future<void> deleteBudget(String userId, String budgetId) async {
    try {
      AppLogger.info('📊 Suppression budget $budgetId');
      await _firebaseService.firestore
          .collection('users')
          .doc(userId)
          .collection('budgets')
          .doc(budgetId)
          .delete();
      AppLogger.info('✅ Budget supprimé');
    } catch (e, st) {
      AppLogger.error('❌ Erreur suppression budget', e, st);
      rethrow;
    }
  }

  Future<List<BudgetModel>> getBudgetsByUserId(String userId) async {
    try {
      AppLogger.info('📊 Récupération budgets pour $userId');
      final snapshot = await _firebaseService.firestore
          .collection('users')
          .doc(userId)
          .collection('budgets')
          .get();

      final budgets = snapshot.docs
          .map((doc) => BudgetModel.fromJson(doc.data()))
          .toList();

      AppLogger.info('✅ ${budgets.length} budgets récupérés');
      return budgets;
    } catch (e, st) {
      AppLogger.error('❌ Erreur récupération budgets', e, st);
      rethrow;
    }
  }

  Stream<List<BudgetModel>> watchBudgetsByUserId(String userId) {
    return _firebaseService.firestore
        .collection('users')
        .doc(userId)
        .collection('budgets')
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => BudgetModel.fromJson(doc.data()))
              .toList();
        });
  }

  Future<BudgetModel?> getBudgetByCategory(
    String userId,
    String category,
  ) async {
    try {
      final snapshot = await _firebaseService.firestore
          .collection('users')
          .doc(userId)
          .collection('budgets')
          .where('category', isEqualTo: category)
          .limit(1)
          .get();

      if (snapshot.docs.isEmpty) return null;
      return BudgetModel.fromJson(snapshot.docs.first.data());
    } catch (e, st) {
      AppLogger.error('❌ Erreur récupération budget par catégorie', e, st);
      rethrow;
    }
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fin_trace/data/services/api_client.dart';
import '../models/transaction_rule_model.dart';

/// Repository pour gérer les règles de transactions dans Firestore
class FirebaseTransactionRuleRepository {
  final FirebaseFirestore _firestore;
  final ApiClient _apiClient = ApiClient();

  FirebaseTransactionRuleRepository(this._firestore);

  String _rulesCollectionPath(String userId) =>
      'users/$userId/transactionRules';

  Map<String, dynamic> _metadataPayload(TransactionRuleModel rule) {
    return {
      'id': rule.id,
      'userId': rule.userId,
      'name': rule.name,
      'description': rule.description,
      'targetField': rule.targetField,
      'condition': rule.condition.name,
      'conditionValue': rule.conditionValue,
      'transactionType': rule.transactionType.name,
      'targetCategory': rule.targetCategory,
      'targetTags': rule.targetTags,
      'action': rule.action.name,
      'priority': rule.priority,
      'isActive': rule.isActive,
      'notes': rule.notes,
      'createdAt': Timestamp.fromDate(rule.createdAt),
      'updatedAt': Timestamp.fromDate(rule.updatedAt),
    };
  }

  /// Créer une nouvelle règle de transaction
  Future<String> createRule(TransactionRuleModel rule) async {
    try {
      final docRef = await _firestore
          .collection(_rulesCollectionPath(rule.userId))
          .add(_metadataPayload(rule));
      return docRef.id;
    } catch (e) {
      throw Exception('Erreur création règle: $e');
    }
  }

  /// Récupérer une règle spécifique
  Future<TransactionRuleModel?> getRuleById(
    String userId,
    String ruleId,
  ) async {
    try {
      final doc = await _firestore
          .collection(_rulesCollectionPath(userId))
          .doc(ruleId)
          .get();
      if (!doc.exists) return null;
      return TransactionRuleModel.fromJson(doc.data()!);
    } catch (e) {
      throw Exception('Erreur récupération règle: $e');
    }
  }

  /// Récupérer toutes les règles actives d'un utilisateur
  Future<List<TransactionRuleModel>> getActiveRules(String userId) async {
    try {
      final snapshot = await _firestore
          .collection(_rulesCollectionPath(userId))
          .where('isActive', isEqualTo: true)
          .orderBy('priority', descending: true)
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs
          .map(
            (doc) =>
                TransactionRuleModel.fromJson({...doc.data(), 'id': doc.id}),
          )
          .toList();
    } catch (e) {
      throw Exception('Erreur récupération règles actives: $e');
    }
  }

  /// Récupérer toutes les règles d'un utilisateur
  Future<List<TransactionRuleModel>> getAllRules(String userId) async {
    try {
      final snapshot = await _firestore
          .collection(_rulesCollectionPath(userId))
          .orderBy('priority', descending: true)
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs
          .map(
            (doc) =>
                TransactionRuleModel.fromJson({...doc.data(), 'id': doc.id}),
          )
          .toList();
    } catch (e) {
      throw Exception('Erreur récupération toutes les règles: $e');
    }
  }

  /// Stream pour surveiller les règles actives en temps réel
  Stream<List<TransactionRuleModel>> watchActiveRules(String userId) {
    try {
      return _firestore
          .collection(_rulesCollectionPath(userId))
          .where('isActive', isEqualTo: true)
          .orderBy('priority', descending: true)
          .orderBy('createdAt', descending: true)
          .snapshots()
          .map(
            (snapshot) => snapshot.docs
                .map(
                  (doc) => TransactionRuleModel.fromJson({
                    ...doc.data(),
                    'id': doc.id,
                  }),
                )
                .toList(),
          );
    } catch (e) {
      throw Exception('Erreur surveillance règles: $e');
    }
  }

  /// Mettre à jour une règle de transaction
  Future<void> updateRule(TransactionRuleModel rule) async {
    try {
      final payload = _metadataPayload(rule)
        ..remove('id')
        ..remove('userId')
        ..remove('createdAt');
      await _firestore
          .collection(_rulesCollectionPath(rule.userId))
          .doc(rule.id)
          .update(payload);
    } catch (e) {
      throw Exception('Erreur mise à jour règle: $e');
    }
  }

  /// Supprimer une règle de transaction
  Future<void> deleteRule(String userId, String ruleId) async {
    try {
      await _firestore
          .collection(_rulesCollectionPath(userId))
          .doc(ruleId)
          .delete();
    } catch (e) {
      throw Exception('Erreur suppression règle: $e');
    }
  }

  /// Incrémenter le compteur d'exécution d'une règle
  Future<void> incrementExecutionCount(String userId, String ruleId) async {
    try {
      await _apiClient.post(
        '/transaction-rules/$ruleId/execution',
        options: await _apiClient.authenticatedOptions(),
      );
    } catch (e) {
      throw Exception('Erreur incrémentation exécutions: $e');
    }
  }

  /// Basculer l'état actif/inactif d'une règle
  Future<void> toggleRuleStatus(
    String userId,
    String ruleId,
    bool isActive,
  ) async {
    try {
      await _firestore
          .collection(_rulesCollectionPath(userId))
          .doc(ruleId)
          .update({'isActive': isActive, 'updatedAt': Timestamp.now()});
    } catch (e) {
      throw Exception('Erreur basculement état règle: $e');
    }
  }

  /// Réordonner les priorités des règles
  Future<void> reorderRules(
    String userId,
    List<MapEntry<String, int>> ruleIdPriorities,
  ) async {
    try {
      final batch = _firestore.batch();
      for (final entry in ruleIdPriorities) {
        batch.update(
          _firestore.collection(_rulesCollectionPath(userId)).doc(entry.key),
          {'priority': entry.value, 'updatedAt': Timestamp.now()},
        );
      }
      await batch.commit();
    } catch (e) {
      throw Exception('Erreur réorganisation priorités: $e');
    }
  }
}

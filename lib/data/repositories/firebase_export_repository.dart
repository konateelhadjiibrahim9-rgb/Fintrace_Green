import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/export_model.dart';

/// Repository pour la gestion des exports de données
class FirebaseExportRepository {
  final FirebaseFirestore _firestore;

  FirebaseExportRepository({required FirebaseFirestore firestore})
    : _firestore = firestore;

  /// Récupère les exports pour un utilisateur avec une limite
  Stream<List<ExportModel>> watchExports(String userId, {required int limit}) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('exports')
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            return ExportModel.fromJson(doc.data(), doc.id);
          }).toList();
        });
  }

  /// Récupère les statistiques d'export
  Future<Map<String, dynamic>> getExportStats(String userId) async {
    final snapshot = await _firestore
        .collection('users')
        .doc(userId)
        .collection('exports')
        .get();

    final totalExports = snapshot.docs.length;
    final successfulExports = snapshot.docs.where((doc) {
      return doc.data()['status'] == 'completed';
    }).length;
    final failedExports = snapshot.docs.where((doc) {
      return doc.data()['status'] == 'failed';
    }).length;

    return {
      'total': totalExports,
      'successful': successfulExports,
      'failed': failedExports,
    };
  }

  /// Récupère les exports par format
  Future<List<ExportModel>> getExportsByFormat(
    String userId,
    ExportFormat format, {
    required int limit,
  }) async {
    final snapshot = await _firestore
        .collection('users')
        .doc(userId)
        .collection('exports')
        .where('format', isEqualTo: format.toString())
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .get();

    return snapshot.docs.map((doc) {
      return ExportModel.fromJson(doc.data(), doc.id);
    }).toList();
  }

  /// Crée un nouvel export et retourne l'ID
  Future<String> createExport(String userId, ExportModel export) async {
    final docRef = _firestore
        .collection('users')
        .doc(userId)
        .collection('exports')
        .doc();

    await docRef.set(export.copyWith(id: docRef.id).toJson());
    return docRef.id;
  }

  /// Met à jour un export
  Future<void> updateExport(
    String userId,
    String exportId,
    Map<String, dynamic> updates,
  ) async {
    await _firestore
        .collection('users')
        .doc(userId)
        .collection('exports')
        .doc(exportId)
        .update(updates);
  }

  /// Supprime un export
  Future<void> deleteExport(String userId, String exportId) async {
    await _firestore
        .collection('users')
        .doc(userId)
        .collection('exports')
        .doc(exportId)
        .delete();
  }
}

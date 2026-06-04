import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fin_trace/core/utils/app_logger.dart';
import 'package:fin_trace/data/models/invoice_model.dart';

class InvoiceRepository {
  final FirebaseFirestore _firestore;

  InvoiceRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  // Create invoice
  Future<InvoiceModel> create(InvoiceModel invoice) async {
    try {
      await _firestore
          .collection('users')
          .doc(invoice.userId)
          .collection('invoices')
          .doc(invoice.id)
          .set(invoice.toJson());
      AppLogger.info('Invoice created: ${invoice.id}');
      return invoice;
    } catch (e) {
      AppLogger.error('Error creating invoice', e, StackTrace.current);
      rethrow;
    }
  }

  // Get all invoices for user
  Future<List<InvoiceModel>> getByUserId(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('invoices')
          .orderBy('dueDate')
          .get();

      return snapshot.docs
          .map((doc) => InvoiceModel.fromJson({...doc.data(), 'id': doc.id}))
          .toList();
    } catch (e) {
      AppLogger.error('Error fetching invoices', e, StackTrace.current);
      rethrow;
    }
  }

  // Get pending invoices
  Future<List<InvoiceModel>> getPendingByUserId(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('invoices')
          .where('status', isEqualTo: 'PENDING')
          .orderBy('dueDate')
          .get();

      return snapshot.docs
          .map((doc) => InvoiceModel.fromJson({...doc.data(), 'id': doc.id}))
          .toList();
    } catch (e) {
      AppLogger.error('Error fetching pending invoices', e, StackTrace.current);
      rethrow;
    }
  }

  // Get overdue invoices
  Future<List<InvoiceModel>> getOverdueByUserId(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('invoices')
          .get();

      return snapshot.docs
          .map((doc) => InvoiceModel.fromJson({...doc.data(), 'id': doc.id}))
          .where((invoice) => invoice.isOverdue)
          .toList();
    } catch (e) {
      AppLogger.error('Error fetching overdue invoices', e, StackTrace.current);
      rethrow;
    }
  }

  // Update invoice
  Future<InvoiceModel> update(InvoiceModel invoice) async {
    try {
      await _firestore
          .collection('users')
          .doc(invoice.userId)
          .collection('invoices')
          .doc(invoice.id)
          .update(invoice.toJson());
      AppLogger.info('Invoice updated: ${invoice.id}');
      return invoice;
    } catch (e) {
      AppLogger.error('Error updating invoice', e, StackTrace.current);
      rethrow;
    }
  }

  // Mark as paid
  Future<void> markAsPaid(
    String userId,
    String invoiceId,
    String? paymentNote,
  ) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('invoices')
          .doc(invoiceId)
          .update({
            'status': 'PAID',
            'paidAt': DateTime.now(),
            'paymentNote': paymentNote,
          });
      AppLogger.info('Invoice marked as paid: $invoiceId');
    } catch (e) {
      AppLogger.error('Error marking invoice as paid', e, StackTrace.current);
      rethrow;
    }
  }

  // Delete invoice
  Future<void> delete(String userId, String invoiceId) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('invoices')
          .doc(invoiceId)
          .delete();
      AppLogger.info('Invoice deleted: $invoiceId');
    } catch (e) {
      AppLogger.error('Error deleting invoice', e, StackTrace.current);
      rethrow;
    }
  }

  // Stream invoices
  Stream<List<InvoiceModel>> streamByUserId(String userId) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('invoices')
        .orderBy('dueDate')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (doc) => InvoiceModel.fromJson({...doc.data(), 'id': doc.id}),
              )
              .toList(),
        );
  }
}

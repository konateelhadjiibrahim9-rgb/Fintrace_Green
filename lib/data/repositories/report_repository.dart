import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fin_trace/core/utils/app_logger.dart';
import 'package:fin_trace/data/models/report_model.dart';
import 'package:fin_trace/data/models/transaction_model.dart';

class ReportRepository {
  final FirebaseFirestore _firestore;

  ReportRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  /// Generate report for period
  Future<ReportModel> generateReport(
    String userId,
    DateTime startDate,
    DateTime endDate,
    ReportType type,
  ) async {
    try {
      AppLogger.info(
        'Generating report for $userId from $startDate to $endDate',
      );

      // Fetch transactions for period
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('transactions')
          .where('date', isGreaterThanOrEqualTo: startDate)
          .where('date', isLessThanOrEqualTo: endDate)
          .get();

      final transactions = snapshot.docs
          .map(
            (doc) => TransactionModel.fromJson({...doc.data(), 'id': doc.id}),
          )
          .toList();

      // Calculate totals
      double totalIncome = 0;
      double totalExpense = 0;
      final expenseByCategory = <String, double>{};
      final incomeByCategory = <String, double>{};

      for (var tx in transactions) {
        if (tx.type == TransactionType.income) {
          totalIncome += tx.amount;
          incomeByCategory[tx.category] =
              (incomeByCategory[tx.category] ?? 0) + tx.amount;
        } else {
          totalExpense += tx.amount;
          expenseByCategory[tx.category] =
              (expenseByCategory[tx.category] ?? 0) + tx.amount;
        }
      }

      final balance = totalIncome - totalExpense;
      final title = '${type.label} - ${startDate.month}/${startDate.year}';

      final report = ReportModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        userId: userId,
        title: title,
        type: type,
        startDate: startDate,
        endDate: endDate,
        totalIncome: totalIncome,
        totalExpense: totalExpense,
        balance: balance,
        expenseByCategory: expenseByCategory,
        incomeByCategory: incomeByCategory,
        generatedAt: DateTime.now(),
      );

      AppLogger.info('✅ Report generated: $title');
      return report;
    } catch (e) {
      AppLogger.error('Error generating report', e, StackTrace.current);
      rethrow;
    }
  }

  /// Save report to Firestore
  Future<void> saveReport(ReportModel report) async {
    try {
      await _firestore
          .collection('users')
          .doc(report.userId)
          .collection('reports')
          .doc(report.id)
          .set(report.toJson());
      AppLogger.info('Report saved: ${report.id}');
    } catch (e) {
      AppLogger.error('Error saving report', e, StackTrace.current);
      rethrow;
    }
  }

  /// Get all reports for user
  Future<List<ReportModel>> getReportsByUserId(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('reports')
          .orderBy('generatedAt', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => ReportModel.fromJson({...doc.data(), 'id': doc.id}))
          .toList();
    } catch (e) {
      AppLogger.error('Error fetching reports', e, StackTrace.current);
      rethrow;
    }
  }

  /// Get report by ID
  Future<ReportModel?> getReportById(String userId, String reportId) async {
    try {
      final doc = await _firestore
          .collection('users')
          .doc(userId)
          .collection('reports')
          .doc(reportId)
          .get();

      if (doc.exists) {
        return ReportModel.fromJson({...doc.data()!, 'id': doc.id});
      }
      return null;
    } catch (e) {
      AppLogger.error('Error fetching report', e, StackTrace.current);
      rethrow;
    }
  }

  /// Delete report
  Future<void> deleteReport(String userId, String reportId) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('reports')
          .doc(reportId)
          .delete();
      AppLogger.info('Report deleted: $reportId');
    } catch (e) {
      AppLogger.error('Error deleting report', e, StackTrace.current);
      rethrow;
    }
  }

  /// Stream reports for user
  Stream<List<ReportModel>> streamReportsByUserId(String userId) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('reports')
        .orderBy('generatedAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => ReportModel.fromJson({...doc.data(), 'id': doc.id}))
              .toList(),
        );
  }
}

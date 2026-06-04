import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:intl/intl.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:open_filex/open_filex.dart';
import 'dart:convert';
import '../models/transaction_model.dart';
import '../../core/utils/app_logger.dart';

/// Service pour exporter les données financières en PDF et CSV
class ExportService {
  static final ExportService _instance = ExportService._internal();

  factory ExportService() {
    return _instance;
  }

  ExportService._internal();

  final DateFormat _dateFormat = DateFormat('dd/MM/yyyy');
  final DateFormat _monthFormat = DateFormat('MMMM yyyy', 'fr_FR');
  final NumberFormat _currencyFormat = NumberFormat('#,##0.00', 'fr_FR');

  /// Exporter les transactions en PDF
  Future<File?> exportTransactionsToPDF({
    required String userEmail,
    required List<TransactionModel> transactions,
    required String month, // Format: "2026-01"
  }) async {
    try {
      final pdf = pw.Document();

      // Calculs
      double totalIncome = 0;
      double totalExpense = 0;
      final Map<String, double> byCategory = {};

      for (final tx in transactions) {
        if (tx.type == TransactionType.income) {
          totalIncome += tx.amount;
        } else if (tx.type == TransactionType.expense) {
          totalExpense += tx.amount;
        }

        final category = tx.category;
        byCategory[category] = (byCategory[category] ?? 0) + tx.amount.abs();
      }

      final solde = totalIncome - totalExpense;

      // Page titre
      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          build: (pw.Context context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'FinTrace - Rapport Financier',
                  style: pw.TextStyle(
                    fontSize: 24,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 10),
                pw.Text(
                  'Utilisateur: $userEmail',
                  style: const pw.TextStyle(fontSize: 12),
                ),
                pw.Text(
                  'Période: ${_monthFormat.format(DateTime.parse('$month-01'))}',
                  style: const pw.TextStyle(fontSize: 12),
                ),
                pw.Text(
                  'Généré: ${_dateFormat.format(DateTime.now())}',
                  style: const pw.TextStyle(fontSize: 12),
                ),
                pw.SizedBox(height: 20),
                pw.Divider(),
                pw.SizedBox(height: 20),
                // Résumé
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'Revenus',
                          style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                        ),
                        pw.Text(
                          '${_currencyFormat.format(totalIncome)} FCFA',
                          style: const pw.TextStyle(fontSize: 14),
                        ),
                      ],
                    ),
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'Dépenses',
                          style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                        ),
                        pw.Text(
                          '${_currencyFormat.format(totalExpense)} FCFA',
                          style: const pw.TextStyle(fontSize: 14),
                        ),
                      ],
                    ),
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'Solde',
                          style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                        ),
                        pw.Text(
                          '${_currencyFormat.format(solde)} FCFA',
                          style: const pw.TextStyle(fontSize: 14),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      );

      // Page détail des transactions
      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          build: (pw.Context context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'Détail des Transactions',
                  style: pw.TextStyle(
                    fontSize: 18,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 10),
                pw.Table(
                  border: pw.TableBorder.all(),
                  columnWidths: {
                    0: const pw.FlexColumnWidth(2),
                    1: const pw.FlexColumnWidth(2),
                    2: const pw.FlexColumnWidth(2),
                    3: const pw.FlexColumnWidth(2),
                    4: const pw.FlexColumnWidth(1),
                  },
                  children: [
                    // En-têtes
                    pw.TableRow(
                      decoration: const pw.BoxDecoration(
                        color: PdfColors.grey300,
                      ),
                      children: [
                        pw.Text(
                          'Date',
                          style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                        ),
                        pw.Text(
                          'Description',
                          style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                        ),
                        pw.Text(
                          'Catégorie',
                          style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                        ),
                        pw.Text(
                          'Type',
                          style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                        ),
                        pw.Text(
                          'Montant',
                          style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                        ),
                      ],
                    ),
                    // Données
                    ...transactions.map(
                      (tx) => pw.TableRow(
                        children: [
                          pw.Text(_dateFormat.format(tx.date.toDate())),
                          pw.Text(tx.title),
                          pw.Text(tx.category),
                          pw.Text(tx.type.name),
                          pw.Text(
                            '${_currencyFormat.format(tx.amount)} FCFA',
                            textAlign: pw.TextAlign.right,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      );

      // Sauvegarder dans le stockage privé de l'app
      final directory = await getApplicationDocumentsDirectory();
      final file = File(
        '${directory.path}/FinTrace_${month}_${DateTime.now().millisecondsSinceEpoch}.pdf',
      );
      await file.writeAsBytes(await pdf.save());

      // Sauvegarder aussi dans Downloads pour un accès facile
      final publicFile = await _saveToDownloads(file, 'pdf');

      AppLogger.info('PDF exported: ${file.path}');
      AppLogger.info(
        'PDF also saved to Downloads: ${publicFile?.path ?? "N/A"}',
      );
      return publicFile ?? file;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to export transactions to PDF', e, stackTrace);
      return null;
    }
  }

  /// Exporter les transactions en CSV
  Future<File?> exportTransactionsToCSV({
    required String userEmail,
    required List<TransactionModel> transactions,
    required String month,
  }) async {
    try {
      final buffer = StringBuffer();

      // En-têtes CSV
      buffer.writeln('Date,Description,Catégorie,Type,Montant,Devise');

      // Données
      for (final tx in transactions) {
        final date = _dateFormat.format(tx.date.toDate());
        final title = _escapeCsv(tx.title);
        final category = _escapeCsv(tx.category);
        final type = tx.type;
        final amount = _currencyFormat.format(tx.amount);

        buffer.writeln('$date,$title,$category,$type,$amount,FCFA');
      }

      // Sauvegarder dans le stockage privé de l'app
      final directory = await getApplicationDocumentsDirectory();
      final file = File(
        '${directory.path}/FinTrace_${month}_${DateTime.now().millisecondsSinceEpoch}.csv',
      );
      await file.writeAsString(buffer.toString());

      // Sauvegarder aussi dans Downloads pour un accès facile
      final publicFile = await _saveToDownloads(file, 'csv');

      AppLogger.info('CSV exported: ${file.path}');
      AppLogger.info(
        'CSV also saved to Downloads: ${publicFile?.path ?? "N/A"}',
      );
      return publicFile ?? file;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to export transactions to CSV', e, stackTrace);
      return null;
    }
  }

  /// Exporter en JSON (pour backup)
  Future<File?> exportTransactionsToJSON({
    required String userEmail,
    required List<TransactionModel> transactions,
  }) async {
    try {
      final data = {
        'user': userEmail,
        'exportDate': DateTime.now().toIso8601String(),
        'transactions': transactions.map((tx) => tx.toJson()).toList(),
        'summary': {
          'totalTransactions': transactions.length,
          'totalIncome': transactions
              .where((tx) => tx.type == TransactionType.income)
              .fold(0.0, (sum, tx) => sum + tx.amount),
          'totalExpense': transactions
              .where((tx) => tx.type == TransactionType.expense)
              .fold(0.0, (sum, tx) => sum + tx.amount),
        },
      };

      final json = jsonEncode(data);
      final directory = await getApplicationDocumentsDirectory();
      final file = File(
        '${directory.path}/FinTrace_backup_${DateTime.now().millisecondsSinceEpoch}.json',
      );
      await file.writeAsString(json);

      // Sauvegarder aussi dans Downloads pour un accès facile
      final publicFile = await _saveToDownloads(file, 'json');

      AppLogger.info('JSON backup exported: ${file.path}');
      AppLogger.info(
        'JSON also saved to Downloads: ${publicFile?.path ?? "N/A"}',
      );
      return publicFile ?? file;
    } catch (e, stackTrace) {
      AppLogger.error('Failed to export transactions to JSON', e, stackTrace);
      return null;
    }
  }

  /// Helper: Échapper les caractères CSV
  String _escapeCsv(String value) {
    if (value.contains(',') || value.contains('"') || value.contains('\n')) {
      return '"${value.replaceAll('"', '""')}"';
    }
    return value;
  }

  /// Sauvegarder une copie dans le dossier Downloads
  Future<File?> _saveToDownloads(File originalFile, String extension) async {
    try {
      // Obtenir le dossier Downloads
      final downloadsDir = Directory('/storage/emulated/0/Download');
      if (!await downloadsDir.exists()) {
        AppLogger.warning('Downloads directory not found');
        return null;
      }

      final fileName = originalFile.path.split('/').last;
      final publicFile = File('${downloadsDir.path}/$fileName');

      // Copier le fichier
      await originalFile.copy(publicFile.path);

      AppLogger.info('✅ File copied to Downloads: ${publicFile.path}');
      return publicFile;
    } catch (e) {
      AppLogger.error('❌ Failed to copy to Downloads', e);
      return null;
    }
  }

  /// Ouvrir un fichier exporté
  Future<void> openExportedFile(File file) async {
    try {
      final result = await OpenFilex.open(file.path);
      AppLogger.info('📂 Open file result: ${result.message}');
    } catch (e) {
      AppLogger.error('❌ Failed to open file', e);
    }
  }
}

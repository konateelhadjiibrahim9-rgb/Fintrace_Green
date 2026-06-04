import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:fin_trace/core/utils/app_logger.dart';
import 'package:fin_trace/data/models/export_model.dart';
import 'package:fin_trace/data/models/transaction_model.dart';
import 'package:fin_trace/data/repositories/firebase_export_repository.dart';
import 'package:intl/intl.dart';

class DataExportService {
  final FirebaseExportRepository _repository;
  final Dio _dio;
  final FirebaseStorage _storage;

  DataExportService({
    required FirebaseExportRepository repository,
    required Dio dio,
    FirebaseStorage? storage,
  }) : _repository = repository,
       _dio = dio,
       _storage = storage ?? FirebaseStorage.instance;

  // Generate PDF export
  Future<String> generatePdfExport(
    String userId,
    List<TransactionModel> transactions,
    ExportModel export,
  ) async {
    try {
      AppLogger.info('Génération export PDF');

      final fileName =
          'transactions_${DateTime.now().millisecondsSinceEpoch}.pdf';

      final pdfContent = _buildPdfContent(export, transactions);

      final fileUrl = await _uploadFile(
        userId,
        fileName,
        pdfContent,
        'application/pdf',
      );

      await _repository.updateExport(userId, export.id, {
        'fileUrl': fileUrl,
        'completedAt': DateTime.now().toIso8601String(),
      });

      AppLogger.info('Export PDF généré: $fileUrl');
      return fileUrl;
    } catch (e, stackTrace) {
      AppLogger.error('Erreur génération PDF', e, stackTrace);
      rethrow;
    }
  }

  // Generate CSV export
  Future<String> generateCsvExport(
    String userId,
    List<TransactionModel> transactions,
    ExportModel export,
  ) async {
    try {
      AppLogger.info('Génération export CSV');

      final fileName =
          'transactions_${DateTime.now().millisecondsSinceEpoch}.csv';

      final csvContent = _buildCsvContent(transactions);

      final fileUrl = await _uploadFile(
        userId,
        fileName,
        csvContent,
        'text/csv',
      );

      await _repository.updateExport(userId, export.id, {
        'fileUrl': fileUrl,
        'completedAt': DateTime.now().toIso8601String(),
      });

      AppLogger.info('Export CSV généré: $fileUrl');
      return fileUrl;
    } catch (e, stackTrace) {
      AppLogger.error('Erreur génération CSV', e, stackTrace);
      rethrow;
    }
  }

  // Generate JSON export
  Future<String> generateJsonExport(
    String userId,
    List<TransactionModel> transactions,
    ExportModel export,
  ) async {
    try {
      AppLogger.info('Génération export JSON');

      final fileName =
          'transactions_${DateTime.now().millisecondsSinceEpoch}.json';

      final jsonContent = _buildJsonContent(export, transactions);

      final fileUrl = await _uploadFile(
        userId,
        fileName,
        jsonContent,
        'application/json',
      );

      await _repository.updateExport(userId, export.id, {
        'fileUrl': fileUrl,
        'completedAt': DateTime.now().toIso8601String(),
      });

      AppLogger.info('Export JSON généré: $fileUrl');
      return fileUrl;
    } catch (e, stackTrace) {
      AppLogger.error('Erreur génération JSON', e, stackTrace);
      rethrow;
    }
  }

  // Build PDF content
  String _buildPdfContent(
    ExportModel export,
    List<TransactionModel> transactions,
  ) {
    final buffer = StringBuffer();
    final formatter = DateFormat('dd/MM/yyyy', 'fr_FR');

    buffer.writeln('=== EXPORT DE TRANSACTIONS ===');
    buffer.writeln('Période: ${export.getDateRange()}');
    buffer.writeln('Format: ${export.getFormatLabel()}');
    buffer.writeln('Date de création: ${formatter.format(export.createdAt)}');
    buffer.writeln('');
    buffer.writeln('Résumé:');
    buffer.writeln('Nombre de transactions: ${export.transactionCount}');
    buffer.writeln(
      'Montant total: ${export.totalAmount.toStringAsFixed(2)} XOF',
    );
    buffer.writeln('');
    buffer.writeln('--- TRANSACTIONS ---');

    for (final tx in transactions) {
      buffer.writeln('');
      buffer.writeln('Date: ${formatter.format(tx.date.toDate())}');
      buffer.writeln('Description: ${tx.description}');
      buffer.writeln('Catégorie: ${tx.category}');
      buffer.writeln('Montant: ${tx.amount.toStringAsFixed(2)} XOF');
      buffer.writeln('Type: ${tx.type}');
    }

    return buffer.toString();
  }

  // Build CSV content
  String _buildCsvContent(List<TransactionModel> transactions) {
    final buffer = StringBuffer();
    final formatter = DateFormat('dd/MM/yyyy', 'fr_FR');

    buffer.writeln('Date,Description,Catégorie,Montant,Type');

    for (final tx in transactions) {
      buffer.writeln(
        '${formatter.format(tx.date.toDate())},${tx.description},${tx.category},${tx.amount.toStringAsFixed(2)},${tx.type}',
      );
    }

    return buffer.toString();
  }

  // Build JSON content
  String _buildJsonContent(
    ExportModel export,
    List<TransactionModel> transactions,
  ) {
    final data = {
      'export': export.toJson(),
      'transactions': transactions.map((tx) => tx.toJson()).toList(),
      'metadata': {
        'totalCount': transactions.length,
        'totalAmount': transactions.fold<double>(
          0,
          (sum, tx) =>
              sum +
              (tx.type == TransactionType.income ? tx.amount : -tx.amount),
        ),
      },
    };

    return _jsonEncode(data);
  }

  // Upload file to Firebase Storage
  Future<String> _uploadFile(
    String userId,
    String fileName,
    String content,
    String contentType,
  ) async {
    try {
      AppLogger.info('Upload du fichier: $fileName');

      final ref = _storage.ref().child('exports/$userId/$fileName');
      final uploadTask = ref.putString(content, format: PutStringFormat.raw);

      await uploadTask;
      final downloadUrl = await ref.getDownloadURL();

      AppLogger.info('✅ Fichier uploadé: $downloadUrl');
      return downloadUrl;
    } catch (e, stackTrace) {
      AppLogger.error('❌ Erreur upload fichier', e, stackTrace);
      rethrow;
    }
  }

  // JSON encode helper
  String _jsonEncode(Map<String, dynamic> data) {
    return jsonEncode(data);
  }

  // Export to email
  Future<void> shareViaEmail(
    String email,
    ExportModel export,
    String fileUrl,
  ) async {
    try {
      AppLogger.info('Envoi email avec export');

      await _dio.post(
        '/api/export/share-email',
        data: {
          'email': email,
          'exportId': export.id,
          'fileUrl': fileUrl,
          'format': export.format.name,
          'period': export.period.name,
        },
      );

      AppLogger.info('Email envoyé à: $email');
    } catch (e, stackTrace) {
      AppLogger.error('Erreur envoi email', e, stackTrace);
      rethrow;
    }
  }

  // Share via WhatsApp
  Future<void> shareViaWhatsapp(String phoneNumber, ExportModel export) async {
    try {
      AppLogger.info('Partage WhatsApp');

      final message =
          'Voici mon export de transactions (${export.getFormatLabel()}) '
          'pour la période ${export.getDateRange()}. '
          'Montant total: ${export.totalAmount.toStringAsFixed(2)} XOF';

      final whatsappUrl =
          'https://wa.me/$phoneNumber?text=${Uri.encodeComponent(message)}';

      AppLogger.info('WhatsApp URL: $whatsappUrl');
    } catch (e, stackTrace) {
      AppLogger.error('Erreur partage WhatsApp', e, stackTrace);
      rethrow;
    }
  }
}

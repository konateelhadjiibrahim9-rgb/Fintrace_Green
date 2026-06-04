import 'package:fin_trace/core/utils/app_logger.dart';
import 'package:fin_trace/data/models/report_model.dart';
import 'package:intl/intl.dart';

class ReportExportService {
  /// Export report to CSV format
  static String exportToCSV(ReportModel report) {
    try {
      final buffer = StringBuffer();

      // Header
      buffer.writeln('FinTrace - Rapport ${report.title}');
      buffer.writeln(
        'Généré le: ${DateFormat('dd/MM/yyyy HH:mm').format(report.generatedAt)}',
      );
      buffer.writeln(
        'Période: ${DateFormat('dd/MM/yyyy').format(report.startDate)} - ${DateFormat('dd/MM/yyyy').format(report.endDate)}',
      );
      buffer.writeln('');

      // Résumé
      buffer.writeln('RÉSUMÉ');
      buffer.writeln('Total Revenus,${report.totalIncome}');
      buffer.writeln('Total Dépenses,${report.totalExpense}');
      buffer.writeln('Solde Net,${report.balance}');
      buffer.writeln('');

      // Dépenses par catégorie
      buffer.writeln('DÉPENSES PAR CATÉGORIE');
      buffer.writeln('Catégorie,Montant');
      for (var entry in report.expenseByCategory.entries) {
        buffer.writeln('${entry.key},${entry.value}');
      }
      buffer.writeln('');

      // Revenus par catégorie
      buffer.writeln('REVENUS PAR CATÉGORIE');
      buffer.writeln('Catégorie,Montant');
      for (var entry in report.incomeByCategory.entries) {
        buffer.writeln('${entry.key},${entry.value}');
      }

      AppLogger.info('✅ Report exported to CSV');
      return buffer.toString();
    } catch (e) {
      AppLogger.error('Error exporting to CSV', e, StackTrace.current);
      rethrow;
    }
  }

  /// Export report to JSON format
  static String exportToJSON(ReportModel report) {
    try {
      final json = report.toJson();
      AppLogger.info('✅ Report exported to JSON');
      return _prettyJson(json);
    } catch (e) {
      AppLogger.error('Error exporting to JSON', e, StackTrace.current);
      rethrow;
    }
  }

  /// Pretty print JSON
  static String _prettyJson(Map<String, dynamic> json) {
    final buffer = StringBuffer();
    _printJsonValue(buffer, json, 0);
    return buffer.toString();
  }

  static void _printJsonValue(StringBuffer buffer, dynamic value, int indent) {
    final indentStr = '  ' * indent;

    if (value is Map) {
      buffer.write('{\n');
      final entries = value.entries.toList();
      for (int i = 0; i < entries.length; i++) {
        final entry = entries[i];
        buffer.write('$indentStr  "${entry.key}": ');
        _printJsonValue(buffer, entry.value, indent + 1);
        if (i < entries.length - 1) buffer.write(',');
        buffer.write('\n');
      }
      buffer.write('$indentStr}');
    } else if (value is List) {
      buffer.write('[\n');
      for (int i = 0; i < value.length; i++) {
        buffer.write('$indentStr  ');
        _printJsonValue(buffer, value[i], indent + 1);
        if (i < value.length - 1) buffer.write(',');
        buffer.write('\n');
      }
      buffer.write('$indentStr]');
    } else if (value is String) {
      buffer.write('"$value"');
    } else {
      buffer.write(value);
    }
  }

  /// Generate PDF filename
  static String generatePDFFilename(ReportModel report) {
    final dateStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    return 'rapport_${report.type.name}_$dateStr.pdf';
  }

  /// Generate CSV filename
  static String generateCSVFilename(ReportModel report) {
    final dateStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    return 'rapport_${report.type.name}_$dateStr.csv';
  }

  /// Generate JSON filename
  static String generateJSONFilename(ReportModel report) {
    final dateStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    return 'rapport_${report.type.name}_$dateStr.json';
  }
}

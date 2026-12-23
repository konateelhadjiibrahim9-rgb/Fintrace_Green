import '../../core/utils/app_logger.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'package:intl/intl.dart';
import 'package:http/http.dart' as http;
import 'package:share_plus/share_plus.dart';

double pdfScoreOrDefault(Object? value, double fallback) =>
    value is num ? value.toDouble() : fallback;

/// Service de génération de documents PDF
/// Génère des rapports financiers et ESG avec mise en forme professionnelle
class PdfExportService {
  static final PdfExportService _instance = PdfExportService._internal();
  factory PdfExportService() => _instance;
  PdfExportService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  /// Génère un relevé mensuel
  Future<String> generateMonthlyReport(String userId, DateTime month) async {
    try {
      AppLogger.info(
        '📄 Génération relevé mensuel pour $userId - ${DateFormat('yyyy-MM').format(month)}',
      );

      // Récupérer les données
      final userDoc = await _firestore.collection('users').doc(userId).get();
      final userData = userDoc.data() ?? {};

      final transactionsQuery = await _firestore
          .collection('transactions')
          .where('userId', isEqualTo: userId)
          .where(
            'date',
            isGreaterThanOrEqualTo: DateTime(month.year, month.month, 1),
          )
          .where('date', isLessThan: DateTime(month.year, month.month + 1, 1))
          .get();
      final transactions = transactionsQuery.docs
          .map((doc) => doc.data())
          .toList();

      final budgetsQuery = await _firestore
          .collection('users')
          .doc(userId)
          .collection('budgets')
          .get();
      final budgets = budgetsQuery.docs.map((doc) => doc.data()).toList();

      final pdf = pw.Document();

      // Définir le style de la page
      final pageFormat = PdfPageFormat.a4;
      final pageTheme = pw.PageTheme(
        pageFormat: pageFormat,
        margin: const pw.EdgeInsets.all(32),
      );

      // Ajouter la page
      pdf.addPage(
        pw.Page(
          pageTheme: pageTheme,
          build: (pw.Context context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                _buildHeader(
                  'Relevé Mensuel',
                  DateFormat('MMMM yyyy', 'fr_FR').format(month),
                ),
                pw.SizedBox(height: 24),
                _buildUserInfo(userData),
                pw.SizedBox(height: 24),
                _buildMonthlySummary(transactions),
                pw.SizedBox(height: 24),
                _buildTransactionsTable(transactions),
                pw.SizedBox(height: 24),
                _buildBudgetAnalysis(budgets),
                pw.SizedBox(height: 24),
                _buildFooter(),
              ],
            );
          },
        ),
      );

      // Sauvegarder le PDF
      final filename =
          'rele_mensuel_${DateFormat('yyyy-MM').format(month)}.pdf';
      final filePath = await _savePdf(pdf, filename);

      // Stocker dans Firebase Storage
      final url = await _uploadToStorage(userId, filePath, 'monthly/$filename');

      AppLogger.info('✅ Relevé mensuel généré: $url');
      return url;
    } catch (e) {
      AppLogger.error('❌ Erreur génération relevé mensuel: $e');
      rethrow;
    }
  }

  /// Génère un bilan carbone
  Future<String> generateCarbonReport(
    String userId,
    DateTime startDate,
    DateTime endDate,
  ) async {
    try {
      AppLogger.info('📄 Génération bilan carbone pour $userId');

      // Récupérer les données
      final userDoc = await _firestore.collection('users').doc(userId).get();
      final userData = userDoc.data() ?? {};
      final esgScore = userData['esgScore'] as Map<String, dynamic>? ?? {};
      final carbonScore = pdfScoreOrDefault(esgScore['carbon'], 50.0);

      final transactionsQuery = await _firestore
          .collection('transactions')
          .where('userId', isEqualTo: userId)
          .where('date', isGreaterThanOrEqualTo: startDate)
          .where('date', isLessThan: endDate)
          .get();
      final transactions = transactionsQuery.docs
          .map((doc) => doc.data())
          .toList();

      final categoryImpact = <String, double>{};
      final monthlyData = <String, double>{};

      for (final data in transactions) {
        final category = data['category'] as String? ?? 'Autre';
        final amount = (data['amount'] as num?)?.toDouble() ?? 0;
        categoryImpact[category] = (categoryImpact[category] ?? 0) + amount;

        final date = (data['date'] as Timestamp?)?.toDate() ?? DateTime.now();
        final monthKey = DateFormat('yyyy-MM').format(date);
        monthlyData[monthKey] = (monthlyData[monthKey] ?? 0) + amount;
      }

      final pdf = pw.Document();

      final pageFormat = PdfPageFormat.a4;
      final pageTheme = pw.PageTheme(
        pageFormat: pageFormat,
        margin: const pw.EdgeInsets.all(32),
      );

      pdf.addPage(
        pw.Page(
          pageTheme: pageTheme,
          build: (pw.Context context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                _buildHeader('Bilan Carbone', 'Impact Écologique'),
                pw.SizedBox(height: 24),
                _buildUserInfo(userData),
                pw.SizedBox(height: 24),
                _buildCarbonScore(carbonScore),
                pw.SizedBox(height: 24),
                _buildCarbonImpactByCategory(categoryImpact),
                pw.SizedBox(height: 24),
                _buildCarbonTrends(monthlyData),
                pw.SizedBox(height: 24),
                _buildCarbonRecommendations(),
                pw.SizedBox(height: 24),
                _buildFooter(),
              ],
            );
          },
        ),
      );

      final filename =
          'bilan_carbone_${DateFormat('yyyy-MM-dd').format(startDate)}.pdf';
      final filePath = await _savePdf(pdf, filename);
      final url = await _uploadToStorage(userId, filePath, 'carbon/$filename');

      AppLogger.info('✅ Bilan carbone généré: $url');
      return url;
    } catch (e) {
      AppLogger.error('❌ Erreur génération bilan carbone: $e');
      rethrow;
    }
  }

  /// Génère un rapport ESG complet
  Future<String> generateEsgReport(String userId) async {
    try {
      AppLogger.info('📄 Génération rapport ESG complet pour $userId');

      // Récupérer les données
      final userDoc = await _firestore.collection('users').doc(userId).get();
      final userData = userDoc.data() ?? {};
      final esgScore = userData['esgScore'] as Map<String, dynamic>? ?? {};

      final transactionsQuery = await _firestore
          .collection('transactions')
          .where('userId', isEqualTo: userId)
          .orderBy('date', descending: true)
          .limit(30)
          .get();
      final transactions = transactionsQuery.docs
          .map((doc) => doc.data())
          .toList();

      double totalRevenus = 0;
      double totalDepenses = 0;

      for (final data in transactions) {
        final amount = (data['amount'] as num?)?.toDouble() ?? 0;
        final type = data['type'] as String? ?? 'expense';

        if (type == 'income') {
          totalRevenus += amount;
        } else {
          totalDepenses += amount;
        }
      }

      final carbonScore = pdfScoreOrDefault(esgScore['carbon'], 50.0);
      final socialScore = pdfScoreOrDefault(esgScore['social'], 50.0);
      final governanceScore = pdfScoreOrDefault(esgScore['governance'], 50.0);

      final pdf = pw.Document();

      final pageFormat = PdfPageFormat.a4;
      final pageTheme = pw.PageTheme(
        pageFormat: pageFormat,
        margin: const pw.EdgeInsets.all(32),
      );

      pdf.addPage(
        pw.Page(
          pageTheme: pageTheme,
          build: (pw.Context context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                _buildHeader('Rapport ESG Complet', 'Finance & Impact'),
                pw.SizedBox(height: 24),
                _buildUserInfo(userData),
                pw.SizedBox(height: 24),
                _buildEsgScoreOverview(esgScore),
                pw.SizedBox(height: 24),
                _buildFinancialSummary(totalRevenus, totalDepenses),
                pw.SizedBox(height: 24),
                _buildEnvironmentalImpact(carbonScore),
                pw.SizedBox(height: 24),
                _buildSocialImpact(socialScore),
                pw.SizedBox(height: 24),
                _buildGovernanceImpact(governanceScore),
                pw.SizedBox(height: 24),
                _buildFooter(),
              ],
            );
          },
        ),
      );

      final filename =
          'rapport_esg_${DateFormat('yyyy-MM-dd').format(DateTime.now())}.pdf';
      final filePath = await _savePdf(pdf, filename);
      final url = await _uploadToStorage(userId, filePath, 'esg/$filename');

      AppLogger.info('✅ Rapport ESG généré: $url');
      return url;
    } catch (e) {
      AppLogger.error('❌ Erreur génération rapport ESG: $e');
      rethrow;
    }
  }

  /// Construit l'en-tête du document
  pw.Widget _buildHeader(String title, String subtitle) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 16),
      decoration: pw.BoxDecoration(
        border: pw.Border(
          bottom: pw.BorderSide(width: 2, color: PdfColors.green),
        ),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'FinTrace Green',
            style: pw.TextStyle(
              fontSize: 24,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.green,
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Text(
            title,
            style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
          ),
          pw.Text(
            subtitle,
            style: pw.TextStyle(fontSize: 14, color: PdfColors.grey),
          ),
        ],
      ),
    );
  }

  /// Construit le pied de page du document
  pw.Widget _buildFooter() {
    return pw.Container(
      padding: const pw.EdgeInsets.only(top: 16),
      decoration: pw.BoxDecoration(
        border: pw.Border(top: pw.BorderSide(width: 1, color: PdfColors.grey)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.Text(
            'FinTrace Green - Gestion Financière Écologique',
            style: pw.TextStyle(fontSize: 10, color: PdfColors.grey),
          ),
          pw.Text(
            'Généré le ${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now())}',
            style: pw.TextStyle(fontSize: 10, color: PdfColors.grey),
          ),
        ],
      ),
    );
  }

  /// Construit les informations utilisateur
  pw.Widget _buildUserInfo(Map<String, dynamic> userData) {
    final email = userData['email'] as String? ?? 'Utilisateur';
    final name = userData['name'] as String? ?? '';

    return pw.Container(
      padding: const pw.EdgeInsets.all(16),
      decoration: pw.BoxDecoration(
        color: PdfColors.green100,
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            name.isNotEmpty ? name : email,
            style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
          ),
          pw.Text(
            email,
            style: pw.TextStyle(fontSize: 12, color: PdfColors.grey),
          ),
        ],
      ),
    );
  }

  /// Construit le résumé mensuel
  pw.Widget _buildMonthlySummary(List<Map<String, dynamic>> transactions) {
    if (transactions.isEmpty) {
      return pw.Text('Aucune transaction ce mois');
    }

    double totalDepenses = 0;
    double totalRevenus = 0;

    for (final data in transactions) {
      final amount = (data['amount'] as num?)?.toDouble() ?? 0;
      final type = data['type'] as String? ?? 'expense';

      if (type == 'expense') {
        totalDepenses += amount;
      } else {
        totalRevenus += amount;
      }
    }

    return pw.Container(
      padding: const pw.EdgeInsets.all(16),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey),
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Résumé du mois',
            style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 12),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text('Total Revenus:'),
              pw.Text(
                '${NumberFormat.currency(locale: 'fr_FR', symbol: 'FCFA').format(totalRevenus)}',
                style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.green,
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 8),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text('Total Dépenses:'),
              pw.Text(
                '${NumberFormat.currency(locale: 'fr_FR', symbol: 'FCFA').format(totalDepenses)}',
                style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.red,
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 8),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text('Solde:'),
              pw.Text(
                '${NumberFormat.currency(locale: 'fr_FR', symbol: 'FCFA').format(totalRevenus - totalDepenses)}',
                style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  color: (totalRevenus - totalDepenses) >= 0
                      ? PdfColors.green
                      : PdfColors.red,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Construit le tableau des transactions
  pw.Widget _buildTransactionsTable(List<Map<String, dynamic>> transactions) {
    if (transactions.isEmpty) {
      return pw.Text('Aucune transaction');
    }

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'Transactions',
          style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 12),
        pw.Table.fromTextArray(
          data: List<List<String>>.generate(transactions.length, (index) {
            final data = transactions[index];
            final date =
                (data['date'] as Timestamp?)?.toDate() ?? DateTime.now();
            final description = data['description'] as String? ?? '';
            final category = data['category'] as String? ?? '';
            final amount = (data['amount'] as num?)?.toDouble() ?? 0;

            return [
              DateFormat('dd/MM/yyyy').format(date),
              description,
              category,
              '${NumberFormat.currency(locale: 'fr_FR', symbol: 'FCFA').format(amount)}',
            ];
          }),
          headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
          headerDecoration: pw.BoxDecoration(color: PdfColors.green100),
          cellAlignment: pw.Alignment.centerLeft,
          cellAlignments: {0: pw.Alignment.center, 3: pw.Alignment.centerRight},
        ),
      ],
    );
  }

  /// Construit l'analyse budgétaire
  pw.Widget _buildBudgetAnalysis(List<Map<String, dynamic>> budgets) {
    if (budgets.isEmpty) {
      return pw.Text('Aucun budget défini');
    }

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'Analyse Budgétaire',
          style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 12),
        ...budgets.map((data) {
          final category = data['category'] as String? ?? '';
          final limit = (data['limitAmount'] as num?)?.toDouble() ?? 0;
          final spent = (data['spentAmount'] as num?)?.toDouble() ?? 0;
          final percentage = limit > 0 ? (spent / limit * 100) : 0;

          return pw.Container(
            margin: const pw.EdgeInsets.only(bottom: 8),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(category),
                    pw.Text('${percentage.toStringAsFixed(1)}%'),
                  ],
                ),
                pw.SizedBox(height: 4),
                pw.Container(
                  width: double.infinity,
                  height: 8,
                  decoration: pw.BoxDecoration(
                    color: PdfColors.grey200,
                    borderRadius: pw.BorderRadius.circular(4),
                  ),
                  child: pw.Flexible(
                    child: pw.Container(
                      decoration: pw.BoxDecoration(
                        color: percentage > 90
                            ? PdfColors.red
                            : PdfColors.green,
                        borderRadius: pw.BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  /// Construit le score carbone
  pw.Widget _buildCarbonScore(double carbonScore) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(16),
      decoration: pw.BoxDecoration(
        color: PdfColors.green100,
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.Text(
            'Score Carbone',
            style: pw.TextStyle(fontSize: 14, color: PdfColors.grey),
          ),
          pw.SizedBox(height: 8),
          pw.Text(
            carbonScore.toStringAsFixed(0),
            style: pw.TextStyle(
              fontSize: 48,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.green,
            ),
          ),
          pw.Text(
            '/ 100',
            style: pw.TextStyle(fontSize: 14, color: PdfColors.grey),
          ),
        ],
      ),
    );
  }

  /// Construit l'impact par catégorie
  pw.Widget _buildCarbonImpactByCategory(Map<String, double> categoryImpact) {
    if (categoryImpact.isEmpty) {
      return pw.Text('Aucune donnée d\'impact');
    }

    final maxImpact = categoryImpact.values.isEmpty
        ? 1
        : categoryImpact.values.reduce((a, b) => a > b ? a : b);

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'Impact par Catégorie',
          style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 12),
        pw.Container(
          height: 200,
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: PdfColors.grey),
            borderRadius: pw.BorderRadius.circular(8),
          ),
          child: pw.Padding(
            padding: const pw.EdgeInsets.all(16),
            child: pw.Column(
              children: categoryImpact.entries.map((entry) {
                final percentage = maxImpact > 0
                    ? (entry.value / maxImpact)
                    : 0;
                return pw.Container(
                  margin: const pw.EdgeInsets.only(bottom: 8),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text(entry.key),
                          pw.Text(
                            '${NumberFormat.currency(locale: 'fr_FR', symbol: 'FCFA').format(entry.value)}',
                          ),
                        ],
                      ),
                      pw.SizedBox(height: 4),
                      pw.Container(
                        height: 8,
                        decoration: pw.BoxDecoration(
                          color: PdfColors.green,
                          borderRadius: pw.BorderRadius.circular(4),
                        ),
                        child: pw.Flex(
                          direction: pw.Axis.horizontal,
                          children: [
                            pw.Expanded(
                              flex: (percentage * 100).toInt(),
                              child: pw.Container(
                                decoration: pw.BoxDecoration(
                                  color: PdfColors.green,
                                  borderRadius: pw.BorderRadius.circular(4),
                                ),
                              ),
                            ),
                            pw.Expanded(
                              flex: 100 - (percentage * 100).toInt(),
                              child: pw.Container(
                                decoration: pw.BoxDecoration(
                                  color: PdfColors.grey200,
                                  borderRadius: pw.BorderRadius.circular(4),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }

  /// Construit les tendances carbone
  pw.Widget _buildCarbonTrends(Map<String, double> monthlyData) {
    if (monthlyData.isEmpty) {
      return pw.Text('Aucune donnée de tendance');
    }

    final maxValue = monthlyData.values.isEmpty
        ? 1
        : monthlyData.values.reduce((a, b) => a > b ? a : b);

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'Tendances',
          style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 12),
        pw.Container(
          height: 200,
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: PdfColors.grey),
            borderRadius: pw.BorderRadius.circular(8),
          ),
          child: pw.Padding(
            padding: const pw.EdgeInsets.all(16),
            child: pw.Column(
              children: monthlyData.entries.map((entry) {
                final percentage = maxValue > 0 ? (entry.value / maxValue) : 0;
                return pw.Container(
                  margin: const pw.EdgeInsets.only(bottom: 8),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text(entry.key),
                          pw.Text(
                            '${NumberFormat.currency(locale: 'fr_FR', symbol: 'FCFA').format(entry.value)}',
                          ),
                        ],
                      ),
                      pw.SizedBox(height: 4),
                      pw.Container(
                        height: 8,
                        decoration: pw.BoxDecoration(
                          color: PdfColors.green,
                          borderRadius: pw.BorderRadius.circular(4),
                        ),
                        child: pw.Flex(
                          direction: pw.Axis.horizontal,
                          children: [
                            pw.Expanded(
                              flex: (percentage * 100).toInt(),
                              child: pw.Container(
                                decoration: pw.BoxDecoration(
                                  color: PdfColors.green,
                                  borderRadius: pw.BorderRadius.circular(4),
                                ),
                              ),
                            ),
                            pw.Expanded(
                              flex: 100 - (percentage * 100).toInt(),
                              child: pw.Container(
                                decoration: pw.BoxDecoration(
                                  color: PdfColors.grey200,
                                  borderRadius: pw.BorderRadius.circular(4),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }

  /// Construit les recommandations carbone
  pw.Widget _buildCarbonRecommendations() {
    final recommendations = <String>[
      '🌱 Réduisez votre consommation d\'énergie.',
      '♻️ Privilégiez les produits locaux.',
      '📈 Continuez vos efforts pour un impact positif.',
    ];

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'Recommandations',
          style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 12),
        ...recommendations
            .map(
              (rec) => pw.Container(
                margin: const pw.EdgeInsets.only(bottom: 8),
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  color: PdfColors.green50,
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Text(rec),
              ),
            )
            .toList(),
      ],
    );
  }

  /// Construit l'aperçu du score ESG
  pw.Widget _buildEsgScoreOverview(Map<String, dynamic> esgScore) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(16),
      decoration: pw.BoxDecoration(
        color: PdfColors.green100,
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.Text(
            'Score ESG Global',
            style: pw.TextStyle(fontSize: 14, color: PdfColors.grey),
          ),
          pw.SizedBox(height: 8),
          pw.Text(
            pdfScoreOrDefault(esgScore['total'], 50.0).toStringAsFixed(0),
            style: pw.TextStyle(
              fontSize: 48,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.green,
            ),
          ),
          pw.SizedBox(height: 16),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
            children: [
              pw.Column(
                children: [
                  pw.Text('Carbone'),
                  pw.Text(
                    pdfScoreOrDefault(esgScore['carbon'], 0).toStringAsFixed(0),
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                ],
              ),
              pw.Column(
                children: [
                  pw.Text('Social'),
                  pw.Text(
                    pdfScoreOrDefault(esgScore['social'], 0).toStringAsFixed(0),
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                ],
              ),
              pw.Column(
                children: [
                  pw.Text('Gouvernance'),
                  pw.Text(
                    pdfScoreOrDefault(
                      esgScore['governance'],
                      0,
                    ).toStringAsFixed(0),
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Construit le résumé financier
  pw.Widget _buildFinancialSummary(double totalRevenus, double totalDepenses) {
    final total = totalRevenus + totalDepenses;
    final revenuPercentage = total > 0 ? (totalRevenus / total * 100) : 0;
    final depensePercentage = total > 0 ? (totalDepenses / total * 100) : 0;

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'Résumé Financier',
          style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 12),
        pw.Container(
          height: 200,
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: PdfColors.grey),
            borderRadius: pw.BorderRadius.circular(8),
          ),
          child: pw.Padding(
            padding: const pw.EdgeInsets.all(16),
            child: pw.Column(
              mainAxisAlignment: pw.MainAxisAlignment.center,
              children: [
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
                  children: [
                    pw.Column(
                      children: [
                        pw.Text('Revenus'),
                        pw.SizedBox(height: 8),
                        pw.Container(
                          width: 100,
                          height: 20,
                          decoration: pw.BoxDecoration(
                            color: PdfColors.green,
                            borderRadius: pw.BorderRadius.circular(4),
                          ),
                          child: pw.Flex(
                            direction: pw.Axis.horizontal,
                            children: [
                              pw.Expanded(
                                flex: revenuPercentage.toInt(),
                                child: pw.Container(
                                  decoration: pw.BoxDecoration(
                                    color: PdfColors.green,
                                    borderRadius: pw.BorderRadius.circular(4),
                                  ),
                                ),
                              ),
                              pw.Expanded(
                                flex: 100 - revenuPercentage.toInt(),
                                child: pw.Container(
                                  decoration: pw.BoxDecoration(
                                    color: PdfColors.grey200,
                                    borderRadius: pw.BorderRadius.circular(4),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          '${NumberFormat.currency(locale: 'fr_FR', symbol: 'FCFA').format(totalRevenus)}',
                          style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                        ),
                      ],
                    ),
                    pw.Column(
                      children: [
                        pw.Text('Dépenses'),
                        pw.SizedBox(height: 8),
                        pw.Container(
                          width: 100,
                          height: 20,
                          decoration: pw.BoxDecoration(
                            color: PdfColors.red,
                            borderRadius: pw.BorderRadius.circular(4),
                          ),
                          child: pw.Flex(
                            direction: pw.Axis.horizontal,
                            children: [
                              pw.Expanded(
                                flex: depensePercentage.toInt(),
                                child: pw.Container(
                                  decoration: pw.BoxDecoration(
                                    color: PdfColors.red,
                                    borderRadius: pw.BorderRadius.circular(4),
                                  ),
                                ),
                              ),
                              pw.Expanded(
                                flex: 100 - depensePercentage.toInt(),
                                child: pw.Container(
                                  decoration: pw.BoxDecoration(
                                    color: PdfColors.grey200,
                                    borderRadius: pw.BorderRadius.circular(4),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          '${NumberFormat.currency(locale: 'fr_FR', symbol: 'FCFA').format(totalDepenses)}',
                          style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Construit l'impact environnemental
  pw.Widget _buildEnvironmentalImpact(double carbonScore) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'Impact Environnemental',
          style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 12),
        pw.Container(
          height: 200,
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: PdfColors.grey),
            borderRadius: pw.BorderRadius.circular(8),
          ),
          child: pw.Padding(
            padding: const pw.EdgeInsets.all(16),
            child: pw.Column(
              mainAxisAlignment: pw.MainAxisAlignment.center,
              children: [
                pw.Text(
                  'Score Carbone',
                  style: pw.TextStyle(fontSize: 14, color: PdfColors.grey),
                ),
                pw.SizedBox(height: 16),
                pw.Container(
                  width: 200,
                  height: 20,
                  decoration: pw.BoxDecoration(
                    color: PdfColors.grey200,
                    borderRadius: pw.BorderRadius.circular(10),
                  ),
                  child: pw.Flex(
                    direction: pw.Axis.horizontal,
                    children: [
                      pw.Expanded(
                        flex: carbonScore.toInt(),
                        child: pw.Container(
                          decoration: pw.BoxDecoration(
                            color: carbonScore > 70
                                ? PdfColors.green
                                : (carbonScore > 40
                                      ? PdfColors.orange
                                      : PdfColors.red),
                            borderRadius: pw.BorderRadius.circular(10),
                          ),
                        ),
                      ),
                      pw.Expanded(
                        flex: 100 - carbonScore.toInt(),
                        child: pw.Container(
                          decoration: pw.BoxDecoration(
                            color: PdfColors.grey200,
                            borderRadius: pw.BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(height: 8),
                pw.Text(
                  '${carbonScore.toStringAsFixed(0)}/100',
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Construit l'impact social
  pw.Widget _buildSocialImpact(double socialScore) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'Impact Social',
          style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 12),
        pw.Container(
          height: 200,
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: PdfColors.grey),
            borderRadius: pw.BorderRadius.circular(8),
          ),
          child: pw.Padding(
            padding: const pw.EdgeInsets.all(16),
            child: pw.Column(
              mainAxisAlignment: pw.MainAxisAlignment.center,
              children: [
                pw.Text(
                  'Score Social',
                  style: pw.TextStyle(fontSize: 14, color: PdfColors.grey),
                ),
                pw.SizedBox(height: 16),
                pw.Container(
                  width: 200,
                  height: 20,
                  decoration: pw.BoxDecoration(
                    color: PdfColors.grey200,
                    borderRadius: pw.BorderRadius.circular(10),
                  ),
                  child: pw.Flex(
                    direction: pw.Axis.horizontal,
                    children: [
                      pw.Expanded(
                        flex: socialScore.toInt(),
                        child: pw.Container(
                          decoration: pw.BoxDecoration(
                            color: socialScore > 70
                                ? PdfColors.green
                                : (socialScore > 40
                                      ? PdfColors.orange
                                      : PdfColors.red),
                            borderRadius: pw.BorderRadius.circular(10),
                          ),
                        ),
                      ),
                      pw.Expanded(
                        flex: 100 - socialScore.toInt(),
                        child: pw.Container(
                          decoration: pw.BoxDecoration(
                            color: PdfColors.grey200,
                            borderRadius: pw.BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(height: 8),
                pw.Text(
                  '${socialScore.toStringAsFixed(0)}/100',
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Construit l'impact de gouvernance
  pw.Widget _buildGovernanceImpact(double governanceScore) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'Impact Gouvernance',
          style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 12),
        pw.Container(
          height: 200,
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: PdfColors.grey),
            borderRadius: pw.BorderRadius.circular(8),
          ),
          child: pw.Padding(
            padding: const pw.EdgeInsets.all(16),
            child: pw.Column(
              mainAxisAlignment: pw.MainAxisAlignment.center,
              children: [
                pw.Text(
                  'Score Gouvernance',
                  style: pw.TextStyle(fontSize: 14, color: PdfColors.grey),
                ),
                pw.SizedBox(height: 16),
                pw.Container(
                  width: 200,
                  height: 20,
                  decoration: pw.BoxDecoration(
                    color: PdfColors.grey200,
                    borderRadius: pw.BorderRadius.circular(10),
                  ),
                  child: pw.Flex(
                    direction: pw.Axis.horizontal,
                    children: [
                      pw.Expanded(
                        flex: governanceScore.toInt(),
                        child: pw.Container(
                          decoration: pw.BoxDecoration(
                            color: governanceScore > 70
                                ? PdfColors.green
                                : (governanceScore > 40
                                      ? PdfColors.orange
                                      : PdfColors.red),
                            borderRadius: pw.BorderRadius.circular(10),
                          ),
                        ),
                      ),
                      pw.Expanded(
                        flex: 100 - governanceScore.toInt(),
                        child: pw.Container(
                          decoration: pw.BoxDecoration(
                            color: PdfColors.grey200,
                            borderRadius: pw.BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(height: 8),
                pw.Text(
                  '${governanceScore.toStringAsFixed(0)}/100',
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Sauvegarde le PDF localement
  Future<String> _savePdf(pw.Document pdf, String filename) async {
    try {
      final directory = await getTemporaryDirectory();
      final filePath = '${directory.path}/$filename';
      final file = File(filePath);
      await file.writeAsBytes(await pdf.save());
      return filePath;
    } catch (e) {
      AppLogger.error('❌ Erreur sauvegarde PDF: $e');
      rethrow;
    }
  }

  /// Upload le PDF vers Firebase Storage
  Future<String> _uploadToStorage(
    String userId,
    String filePath,
    String storagePath,
  ) async {
    try {
      final file = File(filePath);
      final ref = _storage.ref().child('reports/$userId/$storagePath');
      await ref.putFile(file);
      final url = await ref.getDownloadURL();
      return url;
    } catch (e) {
      AppLogger.error('❌ Erreur upload PDF: $e');
      rethrow;
    }
  }

  /// Télécharge un PDF
  Future<String> downloadPdf(String url) async {
    try {
      AppLogger.info('📥 Téléchargement PDF: $url');

      // Télécharger le PDF depuis l'URL
      final response = await http.get(Uri.parse(url));
      if (response.statusCode != 200) {
        throw Exception('Erreur téléchargement PDF: ${response.statusCode}');
      }

      // Sauvegarder dans le répertoire de téléchargement
      final directory = await getDownloadsDirectory();
      final filename = url.split('/').last;
      final filePath = '${directory?.path}/$filename';
      final file = File(filePath);
      await file.writeAsBytes(response.bodyBytes);

      AppLogger.info('✅ PDF téléchargé: $filePath');
      return filePath;
    } catch (e) {
      AppLogger.error('❌ Erreur téléchargement PDF: $e');
      rethrow;
    }
  }

  /// Partage un PDF
  Future<void> sharePdf(String url) async {
    try {
      AppLogger.info('📤 Partage PDF: $url');

      // Télécharger le PDF
      final filePath = await downloadPdf(url);

      // Partager le fichier
      await Share.shareXFiles([
        XFile(filePath),
      ], subject: 'Rapport FinTrace Green');

      AppLogger.info('✅ PDF partagé');
    } catch (e) {
      AppLogger.error('❌ Erreur partage PDF: $e');
      rethrow;
    }
  }
}

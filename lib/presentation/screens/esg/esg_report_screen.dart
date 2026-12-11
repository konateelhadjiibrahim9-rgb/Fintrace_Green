import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import '../../../data/models/esg_score_model.dart';
import '../../providers/firebase_auth_provider.dart';
import '../../providers/esg_provider.dart';
import '../../widgets/common/loading_widget.dart';
import '../../widgets/premium_aware_widget.dart';
import '../../providers/subscription_provider.dart';
import 'premium_esg_load_gate.dart';

/// Écran de rapport ESG détaillé avec export
class ESGReportScreen extends ConsumerWidget {
  const ESGReportScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(isPremiumUserProvider)) {
      return const PremiumOnlyFeature(
        featureName: 'Rapports ESG',
        child: SizedBox.shrink(),
      );
    }
    final authState = ref.watch(firebaseAuthProvider);
    final user = authState.value;
    final esgState = ref.watch(esgProvider);

    if (user == null) {
      return const Scaffold(
        body: Center(
          child: Text('Veuillez vous connecter pour accéder aux rapports ESG'),
        ),
      );
    }

    // Charger les données ESG au démarrage
    if (esgState.categoryFootprints.isEmpty && !esgState.isLoading) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        runPremiumESGDataLoad(
          hasPremiumAccess: ref.read(isPremiumUserProvider),
          load: () => ref.read(esgProvider.notifier).refreshAllData(user.uid),
        );
      });
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFB),
      appBar: AppBar(
        title: const Text(
          'Rapports ESG',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: const Color(0xFF2E7D32),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.share, color: Colors.white),
            onPressed: esgState.score != null
                ? () => _exportReport(context, esgState.score!)
                : null,
          ),
        ],
      ),
      body: esgState.isLoading
          ? const LoadingWidget()
          : _buildReportContent(context, esgState),
    );
  }

  Widget _buildReportContent(BuildContext context, ESGState state) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // En-tête du rapport
          _buildReportHeader(state),
          const SizedBox(height: 24),

          // Score ESG détaillé
          if (state.score != null) _buildDetailedScoreCard(state.score!),
          const SizedBox(height: 16),

          // Empreinte carbone par catégorie
          if (state.categoryFootprints.isNotEmpty)
            _buildCategoryBreakdown(state.categoryFootprints),
          const SizedBox(height: 16),

          // Recommandations détaillées
          if (state.recommendations.isNotEmpty)
            _buildDetailedRecommendations(state.recommendations),
          const SizedBox(height: 16),

          // Objectifs
          if (state.ecoGoals.isNotEmpty) _buildDetailedGoals(state.ecoGoals),
        ],
      ),
    );
  }

  Widget _buildReportHeader(ESGState state) {
    return Card(
      elevation: 4,
      color: const Color(0xFF2E7D32),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'RAPPORT ESG',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Colors.white70,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'FinTrace Green',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Généré le ${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}',
              style: const TextStyle(fontSize: 14, color: Colors.white70),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailedScoreCard(ESGScore score) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Score ESG Détaillé',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2E7D32),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildScoreItem('Global', score.overallScore, Colors.green),
                _buildScoreItem(
                  'Environnement',
                  score.environmentalScore,
                  Colors.blue,
                ),
                _buildScoreItem('Social', score.socialScore, Colors.orange),
                _buildScoreItem(
                  'Gouvernance',
                  score.governanceScore,
                  Colors.purple,
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              'Note: ${score.grade}',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2E7D32),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              score.scoreDescription,
              style: TextStyle(fontSize: 14, color: Colors.grey[600]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScoreItem(String label, double score, Color color) {
    return Column(
      children: [
        Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color.withValues(alpha: 0.2),
          ),
          child: Center(
            child: Text(
              score.toStringAsFixed(0),
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }

  Widget _buildCategoryBreakdown(Map<String, double> footprints) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Empreinte Carbone par Catégorie',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2E7D32),
              ),
            ),
            const SizedBox(height: 16),
            ...footprints.entries.map((entry) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: Text(
                        _capitalizeFirst(entry.key),
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                    Expanded(
                      flex: 3,
                      child: LinearProgressIndicator(
                        value: (entry.value / 100).clamp(0.0, 1.0),
                        backgroundColor: Colors.grey[200],
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          Color(0xFF4CAF50),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      '${entry.value.toStringAsFixed(1)} kg CO2e',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailedRecommendations(List<String> recommendations) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Recommandations Personnalisées',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2E7D32),
              ),
            ),
            const SizedBox(height: 16),
            ...recommendations.asMap().entries.map((entry) {
              final index = entry.key + 1;
              final rec = entry.value;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      decoration: const BoxDecoration(
                        color: Color(0xFF4CAF50),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          '$index',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(rec, style: const TextStyle(fontSize: 14)),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailedGoals(Map<String, double> goals) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Objectifs Écologiques',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2E7D32),
              ),
            ),
            const SizedBox(height: 16),
            ...goals.entries.map((entry) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    const Icon(
                      Icons.check_circle,
                      color: Color(0xFF4CAF50),
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Réduire ${_capitalizeFirst(entry.key)}',
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F5E9),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '-${entry.value.toStringAsFixed(0)}%',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF2E7D32),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  String _capitalizeFirst(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1);
  }

  void _exportReport(BuildContext context, ESGScore score) {
    final reportContent =
        '''
RAPPORT ESG - FinTrace Green

Date: ${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}

SCORE ESG:
- Score Global: ${score.overallScore.toStringAsFixed(0)}/100
- Score Environnemental: ${score.environmentalScore.toStringAsFixed(0)}/100
- Score Social: ${score.socialScore.toStringAsFixed(0)}/100
- Score Gouvernance: ${score.governanceScore.toStringAsFixed(0)}/100
- Note: ${score.grade}

Empreinte Carbone Totale: ${score.totalCarbonFootprint.toStringAsFixed(2)} kg CO2e

${score.scoreDescription}

''';
    Share.share(reportContent, subject: 'Rapport ESG FinTrace Green');
  }
}

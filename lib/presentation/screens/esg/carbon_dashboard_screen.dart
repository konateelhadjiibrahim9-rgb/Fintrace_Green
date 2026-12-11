import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/models/esg_score_model.dart';
import '../../providers/firebase_auth_provider.dart';
import '../../providers/esg_provider.dart';
import '../../widgets/common/loading_widget.dart';
import '../../widgets/premium_aware_widget.dart';
import '../../providers/subscription_provider.dart';
import 'premium_esg_load_gate.dart';

/// Dashboard principal ESG avec visualisations complètes
class CarbonDashboardScreen extends ConsumerStatefulWidget {
  const CarbonDashboardScreen({super.key});

  @override
  ConsumerState<CarbonDashboardScreen> createState() =>
      _CarbonDashboardScreenState();
}

class _CarbonDashboardScreenState extends ConsumerState<CarbonDashboardScreen> {
  bool _hasLoadedData = false;
  bool _loadScheduled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scheduleLoadIfNeeded();
  }

  void _scheduleLoadIfNeeded() {
    if (_loadScheduled) return;
    _loadScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadScheduled = false;
      if (!mounted) return;
      _loadDataIfNeeded();
    });
  }

  void _loadDataIfNeeded() {
    runPremiumESGDataLoad(
      hasPremiumAccess: ref.read(isPremiumUserProvider),
      load: _loadDataForPremiumUser,
    );
  }

  void _loadDataForPremiumUser() {
    final authState = ref.read(firebaseAuthProvider);
    final user = authState.value;
    final esgState = ref.read(esgProvider);

    if (user == null) return;
    if (_hasLoadedData) return;
    if (esgState.isLoading) return;
    if (esgState.categoryFootprints.isNotEmpty) {
      _hasLoadedData = true;
      return;
    }

    // Marquer comme chargé immédiatement pour éviter les appels multiples
    _hasLoadedData = true;

    // Charger les données ESG
    ref.read(esgProvider.notifier).refreshAllData(user.uid);
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(isPremiumUserProvider)) {
      return const PremiumOnlyFeature(
        featureName: 'Empreinte carbone et ESG',
        child: SizedBox.shrink(),
      );
    }
    // Le provider d'abonnement peut terminer son chargement après le premier
    // didChangeDependencies. Planifier aussi depuis build couvre ce passage
    // de l'écran verrouillé à l'accès Premium.
    _scheduleLoadIfNeeded();

    final authState = ref.watch(firebaseAuthProvider);
    final user = authState.value;
    final esgState = ref.watch(esgProvider);

    if (user == null) {
      return const Scaffold(
        body: Center(
          child: Text('Veuillez vous connecter pour accéder au dashboard ESG'),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFB),
      appBar: AppBar(
        title: const Text(
          'Dashboard ESG',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: const Color(0xFF2E7D32),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: () {
              setState(() {
                _hasLoadedData = false;
              });
              _loadDataIfNeeded();
            },
          ),
        ],
      ),
      body: esgState.isLoading
          ? const LoadingWidget()
          : _buildDashboard(context, esgState),
    );
  }

  Widget _buildDashboard(BuildContext context, ESGState state) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Score ESG Card
          if (state.score != null) _buildScoreCard(state.score!),
          const SizedBox(height: 16),

          // Empreinte par catégorie
          if (state.categoryFootprints.isNotEmpty)
            _buildCategoryFootprintsCard(state.categoryFootprints),
          const SizedBox(height: 16),

          // Recommandations
          if (state.recommendations.isNotEmpty)
            _buildRecommendationsCard(state.recommendations),
          const SizedBox(height: 16),

          // Objectifs écologiques
          if (state.ecoGoals.isNotEmpty) _buildGoalsCard(state.ecoGoals),
        ],
      ),
    );
  }

  Widget _buildScoreCard(ESGScore score) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF2E7D32), Color(0xFF4CAF50)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            const Text(
              'Score ESG',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              '${score.overallScore.toStringAsFixed(0)}/100',
              style: const TextStyle(
                fontSize: 48,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              score.grade,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w600,
                color: Colors.white70,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryFootprintsCard(Map<String, double> footprints) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Empreinte par catégorie',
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
                        entry.key,
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                    Expanded(
                      flex: 3,
                      child: LinearProgressIndicator(
                        value: entry.value / 100,
                        backgroundColor: Colors.grey[200],
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          Color(0xFF4CAF50),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${entry.value.toStringAsFixed(1)} kg',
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

  Widget _buildRecommendationsCard(List<String> recommendations) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Recommandations',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2E7D32),
              ),
            ),
            const SizedBox(height: 16),
            ...recommendations.take(5).map((rec) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.eco, color: Color(0xFF4CAF50), size: 20),
                    const SizedBox(width: 8),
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

  Widget _buildGoalsCard(Map<String, double> goals) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Objectifs écologiques',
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
                    Expanded(
                      child: Text(
                        'Réduire ${entry.key}',
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                    Text(
                      '-${entry.value.toStringAsFixed(0)}%',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF4CAF50),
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
}

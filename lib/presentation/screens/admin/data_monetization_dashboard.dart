import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../data/services/esg_pricing_service.dart';
import '../../../data/services/esg_data_api_service.dart';
import '../../widgets/common/loading_widget.dart';

// import '../widgets/error_widget.dart' as custom; // Widget non existant

/// Dashboard de monétisation des données ESG pour l'administrateur
class DataMonetizationDashboard extends StatefulWidget {
  const DataMonetizationDashboard({super.key});

  @override
  State<DataMonetizationDashboard> createState() =>
      _DataMonetizationDashboardState();
}

class _DataMonetizationDashboardState extends State<DataMonetizationDashboard>
    with TickerProviderStateMixin {
  final ESGPricingService _pricingService = ESGPricingService();

  MonetizationMetrics? _metrics;
  List<APISubscription> _subscriptions = [];
  Map<String, List<double>> _revenueTrends = {};
  bool _isLoading = true;
  String? _error;

  late TabController _tabController;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  String _selectedPeriod = '30j';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    _loadMonetizationData();
    _animationController.forward();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _loadMonetizationData() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      final futures = await Future.wait([
        _loadMonetizationMetrics(),
        _pricingService.getAllAPISubscriptions(),
        _loadRevenueTrends(),
      ]);

      setState(() {
        _metrics = futures[0] as MonetizationMetrics;
        _subscriptions = futures[1] as List<APISubscription>;
        _revenueTrends = futures[2] as Map<String, List<double>>;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<MonetizationMetrics> _loadMonetizationMetrics() async {
    // Simuler le chargement des métriques de monétisation
    await Future.delayed(const Duration(seconds: 1));

    final revenueMetrics = await _pricingService.getRevenueMetrics(days: 30);
    final mrr = await _pricingService.calculateMRR();

    return MonetizationMetrics(
      totalRevenue: revenueMetrics.totalRevenue,
      monthlyRecurringRevenue: mrr,
      revenueByPlan: revenueMetrics.revenueByPlan,
      newSubscriptions: revenueMetrics.newSubscriptions,
      churnedSubscriptions: revenueMetrics.churnedSubscriptions,
      averageRevenuePerSubscription:
          revenueMetrics.averageRevenuePerSubscription,
      totalAPIKeys: 250,
      activeAPIKeys: 180,
      totalRequests: 1500000,
      averageRequestsPerKey: 8333,
      topEndpoints: {
        'regional_data': 600000,
        'trends': 450000,
        'benchmarks': 300000,
        'market_data': 150000,
      },
      conversionRate: 15.5,
      customerAcquisitionCost: 25000,
      customerLifetimeValue: 180000,
      netPromoterScore: 72,
      updatedAt: DateTime.now(),
    );
  }

  Future<Map<String, List<double>>> _loadRevenueTrends() async {
    // Simuler les données de tendances de revenus
    await Future.delayed(const Duration(milliseconds: 500));

    final trends = <String, List<double>>{};
    final days = _getDaysFromPeriod(_selectedPeriod);

    // Revenus quotidiens
    trends['revenue'] = List.generate(days, (index) {
      return Random().nextDouble() * 50000 + 100000; // 100k-150k FCFA par jour
    });

    // Nouveaux abonnés
    trends['subscriptions'] = List.generate(days, (index) {
      return Random().nextDouble() * 5 + 2; // 2-7 nouveaux abonnés par jour
    });

    // Requêtes API
    trends['requests'] = List.generate(days, (index) {
      return Random().nextDouble() * 20000 + 30000; // 30k-50k requêtes par jour
    });

    return trends;
  }

  int _getDaysFromPeriod(String period) {
    switch (period) {
      case '7j':
        return 7;
      case '30j':
        return 30;
      case '90j':
        return 90;
      default:
        return 30;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFB),
      appBar: _buildAppBar(),
      body: _isLoading
          ? const LoadingWidget()
          : _error != null
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 64, color: Colors.red),
                  const SizedBox(height: 16),
                  Text(
                    'Erreur: $_error',
                    style: const TextStyle(fontSize: 16),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _loadMonetizationData,
                    child: const Text('Réessayer'),
                  ),
                ],
              ),
            )
          : FadeTransition(
              opacity: _fadeAnimation,
              child: Column(
                children: [
                  _buildHeader(),
                  _buildPeriodSelector(),
                  _buildTabBar(),
                  Expanded(
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        _buildOverviewTab(),
                        _buildRevenueTab(),
                        _buildSubscriptionsTab(),
                        _buildAnalyticsTab(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showExportOptions,
        backgroundColor: const Color(0xFF2E7D32),
        icon: const Icon(Icons.download),
        label: const Text('Exporter'),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      title: const Text(
        'Monétisation des Données',
        style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
      ),
      backgroundColor: const Color(0xFF2E7D32),
      elevation: 0,
      systemOverlayStyle: SystemUiOverlayStyle.light,
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh, color: Colors.white),
          onPressed: _loadMonetizationData,
        ),
        IconButton(
          icon: const Icon(Icons.notifications, color: Colors.white),
          onPressed: _showNotifications,
        ),
      ],
    );
  }

  Widget _buildHeader() {
    if (_metrics == null) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [const Color(0xFF2E7D32), const Color(0xFF43A047)],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.green.withValues(alpha: 0.3),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          const Text(
            'Dashboard de Monétisation',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildHeaderMetric(
                'Revenus Totaux',
                NumberFormat.currency(
                  locale: 'fr_FR',
                  symbol: 'FCFA',
                  decimalDigits: 0,
                ).format(_metrics!.totalRevenue),
                'MRR: ${NumberFormat.currency(locale: 'fr_FR', symbol: 'FCFA', decimalDigits: 0).format(_metrics!.monthlyRecurringRevenue)}',
                Icons.attach_money,
              ),
              _buildHeaderMetric(
                'Abonnements API',
                '${_metrics!.activeAPIKeys}/${_metrics!.totalAPIKeys}',
                'Nouveaux: ${_metrics!.newSubscriptions}',
                Icons.api,
              ),
              _buildHeaderMetric(
                'Requêtes API',
                NumberFormat.compact(
                  locale: 'fr_FR',
                ).format(_metrics!.totalRequests),
                'Moyenne: ${NumberFormat.compact(locale: 'fr_FR').format(_metrics!.averageRequestsPerKey)}',
                Icons.sync,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderMetric(
    String label,
    String value,
    String subtitle,
    IconData icon,
  ) {
    return Column(
      children: [
        Icon(icon, color: Colors.white, size: 28),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
        Text(
          subtitle,
          style: const TextStyle(color: Colors.white70, fontSize: 10),
        ),
      ],
    );
  }

  Widget _buildPeriodSelector() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          const Text('Période:', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(width: 16),
          Expanded(
            child: Row(
              children: ['7j', '30j', '90j'].map((period) {
                final isSelected = period == _selectedPeriod;
                return Expanded(
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedPeriod = period;
                      });
                      _loadMonetizationData();
                    },
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? const Color(0xFF2E7D32)
                            : Colors.grey[100],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        period,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: isSelected ? Colors.white : Colors.grey[600],
                          fontWeight: isSelected
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TabBar(
        controller: _tabController,
        indicator: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF2E7D32), Color(0xFF43A047)],
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        labelColor: Colors.white,
        unselectedLabelColor: Colors.grey[600],
        tabs: const [
          Tab(icon: Icon(Icons.dashboard), text: 'Aperçu'),
          Tab(icon: Icon(Icons.attach_money), text: 'Revenus'),
          Tab(icon: Icon(Icons.people), text: 'Abonnements'),
          Tab(icon: Icon(Icons.analytics), text: 'Analytics'),
        ],
      ),
    );
  }

  Widget _buildOverviewTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildKPIsGrid(),
          const SizedBox(height: 16),
          _buildRevenueChart(),
          const SizedBox(height: 16),
          _buildTopMetrics(),
        ],
      ),
    );
  }

  Widget _buildKPIsGrid() {
    if (_metrics == null) return const SizedBox.shrink();

    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      childAspectRatio: 1.2,
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      children: [
        _buildKPICard(
          'Taux de Conversion',
          '${_metrics!.conversionRate.toStringAsFixed(1)}%',
          'Visiteurs → Abonnés',
          Icons.trending_up,
          _metrics!.conversionRate > 10 ? Colors.green : Colors.orange,
        ),
        _buildKPICard(
          'CAC',
          NumberFormat.currency(
            locale: 'fr_FR',
            symbol: 'FCFA',
            decimalDigits: 0,
          ).format(_metrics!.customerAcquisitionCost),
          'Coût d\'acquisition client',
          Icons.person_add,
          Colors.blue,
        ),
        _buildKPICard(
          'LTV',
          NumberFormat.currency(
            locale: 'fr_FR',
            symbol: 'FCFA',
            decimalDigits: 0,
          ).format(_metrics!.customerLifetimeValue),
          'Valeur vie client',
          Icons.trending_up,
          Colors.purple,
        ),
        _buildKPICard(
          'NPS',
          '${_metrics!.netPromoterScore}',
          'Net Promoter Score',
          Icons.sentiment_satisfied,
          _metrics!.netPromoterScore > 70 ? Colors.green : Colors.orange,
        ),
      ],
    );
  }

  Widget _buildKPICard(
    String title,
    String value,
    String subtitle,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 32),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
          ),
          Text(
            subtitle,
            style: TextStyle(color: Colors.grey[600], fontSize: 10),
          ),
        ],
      ),
    );
  }

  Widget _buildRevenueChart() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Évolution des Revenus',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          SizedBox(height: 200, child: _buildRevenueLineChart()),
        ],
      ),
    );
  }

  Widget _buildRevenueLineChart() {
    if (_revenueTrends.isEmpty || !_revenueTrends.containsKey('revenue')) {
      return const Center(child: Text('Aucune donnée disponible'));
    }

    final revenueData = _revenueTrends['revenue']!;
    final spots = revenueData.asMap().entries.map((entry) {
      return FlSpot(entry.key.toDouble(), entry.value);
    }).toList();

    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: 50000,
        ),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 60,
              getTitlesWidget: (value, meta) {
                return Text(
                  '${(value / 1000).toStringAsFixed(0)}k',
                  style: const TextStyle(fontSize: 10),
                );
              },
            ),
          ),
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final day = value.toInt();
                if (day % 5 == 0 && day < revenueData.length) {
                  return Text('J$day');
                }
                return const Text('');
              },
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: const Color(0xFF2E7D32),
            barWidth: 3,
            dotData: FlDotData(show: true),
            belowBarData: BarAreaData(
              show: true,
              color: const Color(0xFF2E7D32).withValues(alpha: 0.1),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopMetrics() {
    if (_metrics == null) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Métriques Principales',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildMetricItem(
                  'Revenu par Abonné',
                  NumberFormat.currency(
                    locale: 'fr_FR',
                    symbol: 'FCFA',
                    decimalDigits: 0,
                  ).format(_metrics!.averageRevenuePerSubscription),
                  Icons.monetization_on,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildMetricItem(
                  'Requêtes par Clé',
                  _metrics!.averageRequestsPerKey.toString(),
                  Icons.vpn_key,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'Top Endpoints',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          ..._metrics!.topEndpoints.entries.map((entry) {
            return _buildEndpointMetric(entry.key, entry.value);
          }),
        ],
      ),
    );
  }

  Widget _buildMetricItem(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(icon, color: const Color(0xFF2E7D32), size: 24),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: Color(0xFF2E7D32),
            ),
          ),
          Text(
            label,
            style: TextStyle(color: Colors.grey[600], fontSize: 12),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildEndpointMetric(String endpoint, int requests) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(Icons.api, color: const Color(0xFF2E7D32), size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              endpoint,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Text(
            NumberFormat.compact(locale: 'fr_FR').format(requests),
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: Color(0xFF2E7D32),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRevenueTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildRevenueBreakdown(),
          const SizedBox(height: 16),
          _buildRevenueByPlan(),
          const SizedBox(height: 16),
          _buildRevenueForecast(),
        ],
      ),
    );
  }

  Widget _buildRevenueBreakdown() {
    if (_metrics == null) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Répartition des Revenus',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 200,
            child: PieChart(
              PieChartData(
                sections: _metrics!.revenueByPlan.entries.map((entry) {
                  final colors = {
                    APIPlan.free: Colors.grey,
                    APIPlan.basic: Colors.blue,
                    APIPlan.pro: Colors.orange,
                    APIPlan.enterprise: Colors.purple,
                  };
                  return PieChartSectionData(
                    value: entry.value,
                    title:
                        '${(entry.value / _metrics!.totalRevenue * 100).toStringAsFixed(1)}%',
                    color: colors[entry.key] ?? Colors.grey,
                    radius: 60,
                    titleStyle: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  );
                }).toList(),
                sectionsSpace: 2,
                centerSpaceRadius: 40,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: _metrics!.revenueByPlan.entries.map((entry) {
              final colors = {
                APIPlan.free: Colors.grey,
                APIPlan.basic: Colors.blue,
                APIPlan.pro: Colors.orange,
                APIPlan.enterprise: Colors.purple,
              };
              return _buildLegendItem(
                entry.key.name,
                colors[entry.key] ?? Colors.grey,
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildLegendItem(String label, Color color) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }

  Widget _buildRevenueByPlan() {
    if (_metrics == null) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Revenus par Plan',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          ..._metrics!.revenueByPlan.entries.map((entry) {
            return _buildPlanRevenueItem(entry.key, entry.value);
          }),
        ],
      ),
    );
  }

  Widget _buildPlanRevenueItem(APIPlan plan, double revenue) {
    final percentage = _metrics!.totalRevenue > 0
        ? (revenue / _metrics!.totalRevenue * 100)
        : 0.0;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                plan.name,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              Text(
                NumberFormat.currency(
                  locale: 'fr_FR',
                  symbol: 'FCFA',
                  decimalDigits: 0,
                ).format(revenue),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2E7D32),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          LinearProgressIndicator(
            value: percentage / 100,
            backgroundColor: Colors.grey[200],
            valueColor: AlwaysStoppedAnimation<Color>(const Color(0xFF2E7D32)),
          ),
          const SizedBox(height: 4),
          Text(
            '${percentage.toStringAsFixed(1)}% du total',
            style: TextStyle(color: Colors.grey[600], fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildRevenueForecast() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Prévisions de Revenus',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildForecastItem(
                  'Prochains 30 jours',
                  NumberFormat.currency(
                    locale: 'fr_FR',
                    symbol: 'FCFA',
                    decimalDigits: 0,
                  ).format(_metrics!.totalRevenue * 1.1),
                  '+10%',
                  Icons.trending_up,
                  Colors.green,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildForecastItem(
                  'Prochains 90 jours',
                  NumberFormat.currency(
                    locale: 'fr_FR',
                    symbol: 'FCFA',
                    decimalDigits: 0,
                  ).format(_metrics!.totalRevenue * 3.5),
                  '+16%',
                  Icons.trending_up,
                  Colors.blue,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildForecastItem(
    String period,
    String amount,
    String growth,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            amount,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(period, style: TextStyle(color: color, fontSize: 12)),
          Text(
            growth,
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubscriptionsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSubscriptionStats(),
          const SizedBox(height: 16),
          _buildSubscriptionList(),
        ],
      ),
    );
  }

  Widget _buildSubscriptionStats() {
    if (_metrics == null) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildStatCard(
              'Total Abonnements',
              _subscriptions.length.toString(),
              Icons.people,
              Colors.blue,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: _buildStatCard(
              'Nouveaux (30j)',
              _metrics!.newSubscriptions.toString(),
              Icons.person_add,
              Colors.green,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: _buildStatCard(
              'Résiliés (30j)',
              _metrics!.churnedSubscriptions.toString(),
              Icons.person_remove,
              Colors.red,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(label, style: TextStyle(color: color, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildSubscriptionList() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Abonnements Récents',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          ..._subscriptions.take(5).map((subscription) {
            return _buildSubscriptionItem(subscription);
          }),
        ],
      ),
    );
  }

  Widget _buildSubscriptionItem(APISubscription subscription) {
    final usagePercentage =
        subscription.usage.currentUsage / subscription.usage.quotaLimit;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                subscription.organizationName,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _getPlanColor(subscription.plan),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  subscription.plan.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Revenu: ${NumberFormat.currency(locale: 'fr_FR', symbol: 'FCFA', decimalDigits: 0).format(subscription.price)}/${subscription.isYearly ? 'an' : 'mois'}',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
              Text(
                'Utilisation: ${usagePercentage.toStringAsFixed(1)}%',
                style: TextStyle(
                  fontSize: 12,
                  color: usagePercentage > 0.8 ? Colors.red : Colors.green,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Color _getPlanColor(APIPlan plan) {
    switch (plan) {
      case APIPlan.free:
        return Colors.grey;
      case APIPlan.basic:
        return Colors.blue;
      case APIPlan.pro:
        return Colors.orange;
      case APIPlan.enterprise:
        return Colors.purple;
    }
  }

  Widget _buildAnalyticsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildUsageAnalytics(),
          const SizedBox(height: 16),
          _buildPerformanceMetrics(),
          const SizedBox(height: 16),
          _buildGrowthMetrics(),
        ],
      ),
    );
  }

  Widget _buildUsageAnalytics() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Analytics d\'Utilisation',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          SizedBox(height: 200, child: _buildUsageChart()),
        ],
      ),
    );
  }

  Widget _buildUsageChart() {
    if (_revenueTrends.isEmpty || !_revenueTrends.containsKey('requests')) {
      return const Center(child: Text('Aucune donnée disponible'));
    }

    final requestsData = _revenueTrends['requests']!;
    final spots = requestsData.asMap().entries.map((entry) {
      return FlSpot(entry.key.toDouble(), entry.value);
    }).toList();

    return LineChart(
      LineChartData(
        gridData: FlGridData(show: false),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                return Text(
                  '${(value / 1000).toStringAsFixed(0)}k',
                  style: const TextStyle(fontSize: 10),
                );
              },
            ),
          ),
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final day = value.toInt();
                if (day % 5 == 0 && day < requestsData.length) {
                  return Text('J$day');
                }
                return const Text('');
              },
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: Colors.blue,
            barWidth: 3,
            dotData: FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              color: Colors.blue.withValues(alpha: 0.1),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPerformanceMetrics() {
    if (_metrics == null) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Métriques de Performance',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildPerformanceCard(
                  'Taux de Conversion',
                  '${_metrics!.conversionRate.toStringAsFixed(1)}%',
                  Icons.trending_up,
                  Colors.green,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildPerformanceCard(
                  'CAC',
                  NumberFormat.currency(
                    locale: 'fr_FR',
                    symbol: 'FCFA',
                    decimalDigits: 0,
                  ).format(_metrics!.customerAcquisitionCost),
                  Icons.person_add,
                  Colors.blue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildPerformanceCard(
                  'LTV',
                  NumberFormat.currency(
                    locale: 'fr_FR',
                    symbol: 'FCFA',
                    decimalDigits: 0,
                  ).format(_metrics!.customerLifetimeValue),
                  Icons.trending_up,
                  Colors.purple,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildPerformanceCard(
                  'NPS',
                  '${_metrics!.netPromoterScore}',
                  Icons.sentiment_satisfied,
                  Colors.orange,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPerformanceCard(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(label, style: TextStyle(color: color, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildGrowthMetrics() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Métriques de Croissance',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          _buildGrowthItem(
            'Croissance des Abonnés',
            '+25%',
            'vs mois dernier',
            Icons.person_add,
            Colors.green,
          ),
          const SizedBox(height: 12),
          _buildGrowthItem(
            'Croissance des Revenus',
            '+32%',
            'vs mois dernier',
            Icons.attach_money,
            Colors.blue,
          ),
          const SizedBox(height: 12),
          _buildGrowthItem(
            'Croissance des Requêtes',
            '+18%',
            'vs mois dernier',
            Icons.sync,
            Colors.orange,
          ),
        ],
      ),
    );
  }

  Widget _buildGrowthItem(
    String label,
    String growth,
    String period,
    IconData icon,
    Color color,
  ) {
    return Row(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
              Text(
                period,
                style: TextStyle(color: Colors.grey[600], fontSize: 12),
              ),
            ],
          ),
        ),
        Text(
          growth,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: color,
            fontSize: 16,
          ),
        ),
      ],
    );
  }

  // Méthodes d'action

  void _showNotifications() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Notifications'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.trending_up, color: Colors.green),
              title: Text('Objectif de revenus atteint'),
              subtitle: Text('+15% vs le mois dernier'),
            ),
            ListTile(
              leading: Icon(Icons.person_add, color: Colors.blue),
              title: Text('Nouveau client Enterprise'),
              subtitle: Text('Orange Sénégal a rejoint le plan Enterprise'),
            ),
            ListTile(
              leading: Icon(Icons.warning, color: Colors.orange),
              title: Text('Quota API proche de la limite'),
              subtitle: Text('3 clients approchent de leur quota'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  void _showExportOptions() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Exporter les Données'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.attach_money),
              title: const Text('Revenus'),
              onTap: () => _exportData('revenue'),
            ),
            ListTile(
              leading: const Icon(Icons.people),
              title: const Text('Abonnements'),
              onTap: () => _exportData('subscriptions'),
            ),
            ListTile(
              leading: const Icon(Icons.analytics),
              title: const Text('Analytics'),
              onTap: () => _exportData('analytics'),
            ),
            ListTile(
              leading: const Icon(Icons.description),
              title: const Text('Rapport complet'),
              onTap: () => _exportData('full_report'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
        ],
      ),
    );
  }

  Future<void> _exportData(String dataType) async {
    try {
      Navigator.pop(context);

      // Simuler l'export
      await Future.delayed(const Duration(seconds: 1));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Données $dataType exportées avec succès !'),
            backgroundColor: const Color(0xFF2E7D32),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors de l\'export: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}

// Classes de données pour la monétisation

class MonetizationMetrics {
  final double totalRevenue;
  final double monthlyRecurringRevenue;
  final Map<APIPlan, double> revenueByPlan;
  final int newSubscriptions;
  final int churnedSubscriptions;
  final double averageRevenuePerSubscription;
  final int totalAPIKeys;
  final int activeAPIKeys;
  final int totalRequests;
  final double averageRequestsPerKey;
  final Map<String, int> topEndpoints;
  final double conversionRate;
  final double customerAcquisitionCost;
  final double customerLifetimeValue;
  final int netPromoterScore;
  final DateTime updatedAt;

  MonetizationMetrics({
    required this.totalRevenue,
    required this.monthlyRecurringRevenue,
    required this.revenueByPlan,
    required this.newSubscriptions,
    required this.churnedSubscriptions,
    required this.averageRevenuePerSubscription,
    required this.totalAPIKeys,
    required this.activeAPIKeys,
    required this.totalRequests,
    required this.averageRequestsPerKey,
    required this.topEndpoints,
    required this.conversionRate,
    required this.customerAcquisitionCost,
    required this.customerLifetimeValue,
    required this.netPromoterScore,
    required this.updatedAt,
  });
}

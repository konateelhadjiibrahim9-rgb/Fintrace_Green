import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../widgets/common/loading_widget.dart';

// import '../widgets/error_widget.dart' as custom; // Widget non existant

/// Écran de gestion des partenaires B2B pour l'administrateur
class GestionPartenairesScreen extends StatefulWidget {
  const GestionPartenairesScreen({super.key});

  @override
  State<GestionPartenairesScreen> createState() =>
      _GestionPartenairesScreenState();
}

class _GestionPartenairesScreenState extends State<GestionPartenairesScreen>
    with TickerProviderStateMixin {
  List<Partner> _partners = [];
  List<PartnerApplication> _applications = [];
  bool _isLoading = true;
  String? _error;

  late TabController _tabController;
  late AnimationController _animationController;
  late Animation<double> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _slideAnimation = Tween<double>(begin: 0.3, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutBack),
    );

    _loadPartnersData();
    _animationController.forward();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _loadPartnersData() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      // Simuler le chargement des données
      await Future.delayed(const Duration(seconds: 1));

      final partners = [
        Partner(
          id: '1',
          name: 'GreenTech Sénégal',
          email: 'contact@greentech.sn',
          phone: '+221 33 123 45 67',
          industry: 'Technologie Verte',
          status: PartnerStatus.active,
          joinDate: DateTime.now().subtract(const Duration(days: 45)),
          totalRevenue: 2500000.0,
          monthlyRevenue: 250000.0,
          userCount: 150,
          contractType: ContractType.premium,
          nextRenewal: DateTime.now().add(const Duration(days: 320)),
          contactPerson: 'Moussa Diop',
          description:
              'Leader des solutions technologiques écologiques au Sénégal',
        ),
        Partner(
          id: '2',
          name: 'EcoFinance Africa',
          email: 'partners@ecofinance.africa',
          phone: '+221 33 987 65 43',
          industry: 'Finance',
          status: PartnerStatus.active,
          joinDate: DateTime.now().subtract(const Duration(days: 90)),
          totalRevenue: 1800000.0,
          monthlyRevenue: 180000.0,
          userCount: 85,
          contractType: ContractType.enterprise,
          nextRenewal: DateTime.now().add(const Duration(days: 275)),
          contactPerson: 'Awa Bâ',
          description:
              'Institution financière spécialisée dans les investissements durables',
        ),
        Partner(
          id: '3',
          name: 'Solar Energy Dakar',
          email: 'info@solarenergy.sn',
          phone: '+221 76 555 44 33',
          industry: 'Énergie Solaire',
          status: PartnerStatus.pending,
          joinDate: DateTime.now().subtract(const Duration(days: 15)),
          totalRevenue: 0.0,
          monthlyRevenue: 0.0,
          userCount: 0,
          contractType: ContractType.trial,
          nextRenewal: DateTime.now().add(const Duration(days: 15)),
          contactPerson: 'Ibrahim Faye',
          description:
              'Fournisseur d\'équipements solaires pour les entreprises',
        ),
      ];

      final applications = [
        PartnerApplication(
          id: '1',
          companyName: 'AgriBio Solutions',
          email: 'contact@agribio.sn',
          phone: '+221 77 123 98 76',
          industry: 'Agriculture Biologique',
          contactPerson: 'Fatou Sow',
          description:
              'Entreprise spécialisée dans les solutions agricoles biologiques',
          submittedAt: DateTime.now().subtract(const Duration(days: 2)),
          status: ApplicationStatus.pending,
          expectedUsers: 50,
          proposedContract: ContractType.premium,
        ),
        PartnerApplication(
          id: '2',
          companyName: 'Transport Éco',
          email: 'info@transporteco.sn',
          phone: '+221 33 456 78 90',
          industry: 'Transport',
          contactPerson: 'Cheikh Tidiane',
          description:
              'Service de transport écologique avec véhicules électriques',
          submittedAt: DateTime.now().subtract(const Duration(days: 5)),
          status: ApplicationStatus.underReview,
          expectedUsers: 25,
          proposedContract: ContractType.standard,
        ),
      ];

      setState(() {
        _partners = partners;
        _applications = applications;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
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
                    onPressed: _loadPartnersData,
                    child: const Text('Réessayer'),
                  ),
                ],
              ),
            )
          : SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.3),
                end: Offset.zero,
              ).animate(_slideAnimation),
              child: FadeTransition(
                opacity: _slideAnimation,
                child: Column(
                  children: [
                    _buildHeader(),
                    _buildTabBar(),
                    Expanded(
                      child: TabBarView(
                        controller: _tabController,
                        children: [
                          _buildPartnersTab(),
                          _buildApplicationsTab(),
                          _buildAnalyticsTab(),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddPartnerDialog,
        backgroundColor: const Color(0xFF2E7D32),
        icon: const Icon(Icons.add),
        label: const Text('Ajouter Partenaire'),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      title: const Text(
        'Gestion Partenaires B2B',
        style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
      ),
      backgroundColor: const Color(0xFF2E7D32),
      elevation: 0,
      systemOverlayStyle: SystemUiOverlayStyle.light,
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh, color: Colors.white),
          onPressed: _loadPartnersData,
        ),
        IconButton(
          icon: const Icon(Icons.filter_list, color: Colors.white),
          onPressed: _showFilterDialog,
        ),
      ],
    );
  }

  Widget _buildHeader() {
    final activePartners = _partners
        .where((p) => p.status == PartnerStatus.active)
        .length;
    final totalRevenue = _partners.fold(
      0.0,
      (sum, p) => sum + p.monthlyRevenue,
    );
    final totalUsers = _partners.fold(0, (sum, p) => sum + p.userCount);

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
            'Vue d\'ensemble des Partenaires',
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
                'Partenaires Actifs',
                '$activePartners/${_partners.length}',
                Icons.business,
              ),
              _buildHeaderMetric(
                'Revenu Mensuel',
                NumberFormat.currency(
                  locale: 'fr_FR',
                  symbol: 'FCFA',
                ).format(totalRevenue),
                Icons.attach_money,
              ),
              _buildHeaderMetric(
                'Utilisateurs Totaux',
                '$totalUsers',
                Icons.people,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderMetric(String label, String value, IconData icon) {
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
      ],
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
          Tab(icon: Icon(Icons.business), text: 'Partenaires'),
          Tab(icon: Icon(Icons.description), text: 'Candidatures'),
          Tab(icon: Icon(Icons.analytics), text: 'Analytics'),
        ],
      ),
    );
  }

  Widget _buildPartnersTab() {
    return Column(
      children: [
        _buildPartnersFilter(),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: _partners.length,
            itemBuilder: (context, index) {
              return _buildPartnerCard(_partners[index]);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildPartnersFilter() {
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
          Expanded(
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Rechercher un partenaire...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFF2E7D32).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.filter_list,
                  color: const Color(0xFF2E7D32),
                  size: 20,
                ),
                const SizedBox(width: 4),
                Text(
                  'Filtrer',
                  style: TextStyle(
                    color: const Color(0xFF2E7D32),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPartnerCard(Partner partner) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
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
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _getPartnerStatusColor(
                    partner.status,
                  ).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  _getPartnerStatusIcon(partner.status),
                  color: _getPartnerStatusColor(partner.status),
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      partner.name,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      partner.industry,
                      style: TextStyle(color: Colors.grey[600], fontSize: 14),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: _getPartnerStatusColor(partner.status),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _getPartnerStatusLabel(partner.status),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            partner.description,
            style: TextStyle(color: Colors.grey[600], fontSize: 14),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildPartnerInfo(
                  'Contact',
                  partner.contactPerson,
                  Icons.person,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildPartnerInfo(
                  'Utilisateurs',
                  '${partner.userCount}',
                  Icons.people,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildPartnerInfo(
                  'Contrat',
                  _getContractTypeLabel(partner.contractType),
                  Icons.description,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildRevenueInfo(
                  'Revenu Mensuel',
                  NumberFormat.currency(
                    locale: 'fr_FR',
                    symbol: 'FCFA',
                  ).format(partner.monthlyRevenue),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildRevenueInfo(
                  'Total',
                  NumberFormat.currency(
                    locale: 'fr_FR',
                    symbol: 'FCFA',
                  ).format(partner.totalRevenue),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: () => _showPartnerDetails(partner),
                child: const Text('Voir détails'),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: () => _editPartner(partner),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2E7D32),
                  foregroundColor: Colors.white,
                ),
                child: const Text('Gérer'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPartnerInfo(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: const Color(0xFF2E7D32), size: 20),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
        ),
        Text(label, style: TextStyle(color: Colors.grey[600], fontSize: 12)),
      ],
    );
  }

  Widget _buildRevenueInfo(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: Colors.grey[600], fontSize: 12)),
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 14,
            color: Color(0xFF2E7D32),
          ),
        ),
      ],
    );
  }

  Widget _buildApplicationsTab() {
    return Column(
      children: [
        _buildApplicationsStats(),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: _applications.length,
            itemBuilder: (context, index) {
              return _buildApplicationCard(_applications[index]);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildApplicationsStats() {
    final pendingApplications = _applications
        .where((a) => a.status == ApplicationStatus.pending)
        .length;
    final underReviewApplications = _applications
        .where((a) => a.status == ApplicationStatus.underReview)
        .length;

    return Container(
      margin: const EdgeInsets.all(16),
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
            child: _buildApplicationStat(
              'En attente',
              pendingApplications.toString(),
              Icons.hourglass_empty,
              Colors.orange,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: _buildApplicationStat(
              'En révision',
              underReviewApplications.toString(),
              Icons.search,
              Colors.blue,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: _buildApplicationStat(
              'Total',
              _applications.length.toString(),
              Icons.description,
              const Color(0xFF2E7D32),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildApplicationStat(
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

  Widget _buildApplicationCard(PartnerApplication application) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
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
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _getApplicationStatusColor(
                    application.status,
                  ).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  _getApplicationStatusIcon(application.status),
                  color: _getApplicationStatusColor(application.status),
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      application.companyName,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      application.industry,
                      style: TextStyle(color: Colors.grey[600], fontSize: 14),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: _getApplicationStatusColor(application.status),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _getApplicationStatusLabel(application.status),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            application.description,
            style: TextStyle(color: Colors.grey[600], fontSize: 14),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildApplicationInfo(
                  'Contact',
                  application.contactPerson,
                  Icons.person,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildApplicationInfo(
                  'Utilisateurs',
                  '${application.expectedUsers}',
                  Icons.people,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildApplicationInfo(
                  'Contrat',
                  _getContractTypeLabel(application.proposedContract),
                  Icons.description,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Soumise le ${DateFormat('dd MMM yyyy', 'fr_FR').format(application.submittedAt)}',
                  style: TextStyle(color: Colors.grey[600], fontSize: 12),
                ),
              ),
              Row(
                children: [
                  TextButton(
                    onPressed: () => _rejectApplication(application),
                    style: TextButton.styleFrom(foregroundColor: Colors.red),
                    child: const Text('Rejeter'),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () => _approveApplication(application),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2E7D32),
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Approuver'),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildApplicationInfo(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: const Color(0xFF2E7D32), size: 20),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
        ),
        Text(label, style: TextStyle(color: Colors.grey[600], fontSize: 12)),
      ],
    );
  }

  Widget _buildAnalyticsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildRevenueChart(),
          const SizedBox(height: 16),
          _buildPartnerGrowthChart(),
          const SizedBox(height: 16),
          _buildIndustryBreakdown(),
          const SizedBox(height: 16),
          _buildTopPerformers(),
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
            'Évolution des Revenus Partenaires',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          SizedBox(height: 200, child: _buildRevenueLineChart()),
        ],
      ),
    );
  }

  Widget _buildRevenueLineChart() {
    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: 500000,
        ),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 60,
              getTitlesWidget: (value, meta) {
                return Text(
                  '${(value / 1000000).toStringAsFixed(1)}M',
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
                const months = ['Jan', 'Fév', 'Mar', 'Avr', 'Mai', 'Juin'];
                if (value.toInt() >= 0 && value.toInt() < months.length) {
                  return Text(months[value.toInt()]);
                }
                return const Text('');
              },
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: const [
              FlSpot(0, 800000),
              FlSpot(1, 1200000),
              FlSpot(2, 1800000),
              FlSpot(3, 2200000),
              FlSpot(4, 2800000),
              FlSpot(5, 4300000),
            ],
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

  Widget _buildPartnerGrowthChart() {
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
            'Croissance des Partenaires',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          SizedBox(height: 200, child: _buildGrowthBarChart()),
        ],
      ),
    );
  }

  Widget _buildGrowthBarChart() {
    return BarChart(
      BarChartData(
        gridData: FlGridData(show: false),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                const months = ['Jan', 'Fév', 'Mar', 'Avr', 'Mai', 'Juin'];
                if (value.toInt() >= 0 && value.toInt() < months.length) {
                  return Text(months[value.toInt()]);
                }
                return const Text('');
              },
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        barGroups: [
          BarChartGroupData(
            x: 0,
            barRods: [BarChartRodData(toY: 2, color: const Color(0xFF2E7D32))],
          ),
          BarChartGroupData(
            x: 1,
            barRods: [BarChartRodData(toY: 3, color: const Color(0xFF2E7D32))],
          ),
          BarChartGroupData(
            x: 2,
            barRods: [BarChartRodData(toY: 5, color: const Color(0xFF2E7D32))],
          ),
          BarChartGroupData(
            x: 3,
            barRods: [BarChartRodData(toY: 7, color: const Color(0xFF2E7D32))],
          ),
          BarChartGroupData(
            x: 4,
            barRods: [BarChartRodData(toY: 9, color: const Color(0xFF2E7D32))],
          ),
          BarChartGroupData(
            x: 5,
            barRods: [BarChartRodData(toY: 12, color: const Color(0xFF2E7D32))],
          ),
        ],
      ),
    );
  }

  Widget _buildIndustryBreakdown() {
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
            'Répartition par Secteur',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 200,
            child: PieChart(
              PieChartData(
                sections: [
                  PieChartSectionData(
                    value: 35,
                    title: '35%',
                    color: const Color(0xFF2E7D32),
                    radius: 60,
                    titleStyle: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  PieChartSectionData(
                    value: 25,
                    title: '25%',
                    color: const Color(0xFF2196F3),
                    radius: 60,
                    titleStyle: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  PieChartSectionData(
                    value: 20,
                    title: '20%',
                    color: const Color(0xFFFF9800),
                    radius: 60,
                    titleStyle: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  PieChartSectionData(
                    value: 20,
                    title: '20%',
                    color: const Color(0xFF9C27B0),
                    radius: 60,
                    titleStyle: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ],
                sectionsSpace: 2,
                centerSpaceRadius: 40,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildLegendItem('Technologie Verte', const Color(0xFF2E7D32)),
              _buildLegendItem('Finance', const Color(0xFF2196F3)),
              _buildLegendItem('Énergie', const Color(0xFFFF9800)),
              _buildLegendItem('Autres', const Color(0xFF9C27B0)),
            ],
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

  Widget _buildTopPerformers() {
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
            'Meilleurs Performeurs',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          ...List.generate(3, (index) {
            final partner = _partners[index];
            return _buildPerformerItem(index + 1, partner);
          }),
        ],
      ),
    );
  }

  Widget _buildPerformerItem(int rank, Partner partner) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: _getRankColor(rank),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Center(
              child: Text(
                '$rank',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  partner.name,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  '${partner.userCount} utilisateurs',
                  style: TextStyle(color: Colors.grey[600], fontSize: 12),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                NumberFormat.currency(
                  locale: 'fr_FR',
                  symbol: 'FCFA',
                ).format(partner.monthlyRevenue),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2E7D32),
                ),
              ),
              Text(
                '/mois',
                style: TextStyle(color: Colors.grey[600], fontSize: 10),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Méthodes utilitaires

  Color _getPartnerStatusColor(PartnerStatus status) {
    switch (status) {
      case PartnerStatus.active:
        return Colors.green;
      case PartnerStatus.inactive:
        return Colors.red;
      case PartnerStatus.pending:
        return Colors.orange;
      case PartnerStatus.suspended:
        return Colors.grey;
    }
  }

  IconData _getPartnerStatusIcon(PartnerStatus status) {
    switch (status) {
      case PartnerStatus.active:
        return Icons.check_circle;
      case PartnerStatus.inactive:
        return Icons.cancel;
      case PartnerStatus.pending:
        return Icons.hourglass_empty;
      case PartnerStatus.suspended:
        return Icons.block;
    }
  }

  String _getPartnerStatusLabel(PartnerStatus status) {
    switch (status) {
      case PartnerStatus.active:
        return 'Actif';
      case PartnerStatus.inactive:
        return 'Inactif';
      case PartnerStatus.pending:
        return 'En attente';
      case PartnerStatus.suspended:
        return 'Suspendu';
    }
  }

  Color _getApplicationStatusColor(ApplicationStatus status) {
    switch (status) {
      case ApplicationStatus.pending:
        return Colors.orange;
      case ApplicationStatus.underReview:
        return Colors.blue;
      case ApplicationStatus.approved:
        return Colors.green;
      case ApplicationStatus.rejected:
        return Colors.red;
    }
  }

  IconData _getApplicationStatusIcon(ApplicationStatus status) {
    switch (status) {
      case ApplicationStatus.pending:
        return Icons.hourglass_empty;
      case ApplicationStatus.underReview:
        return Icons.search;
      case ApplicationStatus.approved:
        return Icons.check_circle;
      case ApplicationStatus.rejected:
        return Icons.cancel;
    }
  }

  String _getApplicationStatusLabel(ApplicationStatus status) {
    switch (status) {
      case ApplicationStatus.pending:
        return 'En attente';
      case ApplicationStatus.underReview:
        return 'En révision';
      case ApplicationStatus.approved:
        return 'Approuvée';
      case ApplicationStatus.rejected:
        return 'Rejetée';
    }
  }

  String _getContractTypeLabel(ContractType type) {
    switch (type) {
      case ContractType.trial:
        return 'Essai';
      case ContractType.standard:
        return 'Standard';
      case ContractType.premium:
        return 'Premium';
      case ContractType.enterprise:
        return 'Enterprise';
    }
  }

  Color _getRankColor(int rank) {
    switch (rank) {
      case 1:
        return Colors.amber;
      case 2:
        return Colors.grey;
      case 3:
        return Colors.brown;
      default:
        return Colors.grey;
    }
  }

  // Méthodes d'action

  void _showFilterDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Filtrer les partenaires'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CheckboxListTile(
              title: const Text('Actifs'),
              value: true,
              onChanged: (value) {},
            ),
            CheckboxListTile(
              title: const Text('En attente'),
              value: false,
              onChanged: (value) {},
            ),
            CheckboxListTile(
              title: const Text('Inactifs'),
              value: false,
              onChanged: (value) {},
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2E7D32),
              foregroundColor: Colors.white,
            ),
            child: const Text('Appliquer'),
          ),
        ],
      ),
    );
  }

  void _showAddPartnerDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ajouter un Partenaire'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              decoration: InputDecoration(
                labelText: 'Nom de l\'entreprise',
                border: OutlineInputBorder(),
              ),
            ),
            SizedBox(height: 16),
            TextField(
              decoration: InputDecoration(
                labelText: 'Email',
                border: OutlineInputBorder(),
              ),
            ),
            SizedBox(height: 16),
            TextField(
              decoration: InputDecoration(
                labelText: 'Téléphone',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Partenaire ajouté avec succès !'),
                  backgroundColor: Color(0xFF2E7D32),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2E7D32),
              foregroundColor: Colors.white,
            ),
            child: const Text('Ajouter'),
          ),
        ],
      ),
    );
  }

  void _showPartnerDetails(Partner partner) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(partner.name),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Industrie: ${partner.industry}'),
              Text('Contact: ${partner.contactPerson}'),
              Text('Email: ${partner.email}'),
              Text('Téléphone: ${partner.phone}'),
              Text('Utilisateurs: ${partner.userCount}'),
              Text('Contrat: ${_getContractTypeLabel(partner.contractType)}'),
              Text(
                'Revenu mensuel: ${NumberFormat.currency(locale: 'fr_FR', symbol: 'FCFA').format(partner.monthlyRevenue)}',
              ),
              Text(
                'Revenu total: ${NumberFormat.currency(locale: 'fr_FR', symbol: 'FCFA').format(partner.totalRevenue)}',
              ),
              const SizedBox(height: 16),
              Text(
                partner.description,
                style: TextStyle(color: Colors.grey[600]),
              ),
            ],
          ),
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

  void _editPartner(Partner partner) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Édition du partenaire ${partner.name}...'),
        backgroundColor: const Color(0xFF2E7D32),
      ),
    );
  }

  void _approveApplication(PartnerApplication application) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Approuver la candidature'),
        content: Text(
          'Êtes-vous sûr de vouloir approuver la candidature de ${application.companyName} ?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                application.status = ApplicationStatus.approved;
              });
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Candidature approuvée avec succès !'),
                  backgroundColor: Color(0xFF2E7D32),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2E7D32),
              foregroundColor: Colors.white,
            ),
            child: const Text('Approuver'),
          ),
        ],
      ),
    );
  }

  void _rejectApplication(PartnerApplication application) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Rejeter la candidature'),
        content: Text(
          'Êtes-vous sûr de vouloir rejeter la candidature de ${application.companyName} ?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                application.status = ApplicationStatus.rejected;
              });
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Candidature rejetée'),
                  backgroundColor: Colors.red,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Rejeter'),
          ),
        ],
      ),
    );
  }
}

// Classes de données pour les partenaires

class Partner {
  final String id;
  final String name;
  final String email;
  final String phone;
  final String industry;
  final PartnerStatus status;
  final DateTime joinDate;
  final double totalRevenue;
  final double monthlyRevenue;
  final int userCount;
  final ContractType contractType;
  final DateTime nextRenewal;
  final String contactPerson;
  final String description;

  Partner({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.industry,
    required this.status,
    required this.joinDate,
    required this.totalRevenue,
    required this.monthlyRevenue,
    required this.userCount,
    required this.contractType,
    required this.nextRenewal,
    required this.contactPerson,
    required this.description,
  });
}

class PartnerApplication {
  final String id;
  final String companyName;
  final String email;
  final String phone;
  final String industry;
  final String contactPerson;
  final String description;
  final DateTime submittedAt;
  ApplicationStatus status;
  final int expectedUsers;
  final ContractType proposedContract;

  PartnerApplication({
    required this.id,
    required this.companyName,
    required this.email,
    required this.phone,
    required this.industry,
    required this.contactPerson,
    required this.description,
    required this.submittedAt,
    required this.status,
    required this.expectedUsers,
    required this.proposedContract,
  });
}

enum PartnerStatus { active, inactive, pending, suspended }

enum ApplicationStatus { pending, underReview, approved, rejected }

enum ContractType { trial, standard, premium, enterprise }

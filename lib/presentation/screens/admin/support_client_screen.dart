import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../widgets/common/loading_widget.dart';

// import '../widgets/error_widget.dart' as custom; // Widget non existant

/// Écran de support client intégré pour l'administrateur
class SupportClientScreen extends StatefulWidget {
  const SupportClientScreen({super.key});

  @override
  State<SupportClientScreen> createState() => _SupportClientScreenState();
}

class _SupportClientScreenState extends State<SupportClientScreen>
    with TickerProviderStateMixin {
  List<SupportTicket> _tickets = [];
  List<SupportAgent> _agents = [];
  SupportMetrics? _metrics;
  bool _isLoading = true;
  String? _error;

  late TabController _tabController;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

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

    _loadSupportData();
    _animationController.forward();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _loadSupportData() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      // Simuler le chargement des données
      await Future.delayed(const Duration(seconds: 1));

      final tickets = [
        SupportTicket(
          id: '1',
          userId: 'user123',
          userName: 'Moussa Diop',
          userEmail: 'moussa.diop@email.com',
          subject: 'Problème de paiement',
          description:
              'Je n\'arrive pas à finaliser mon paiement avec Orange Money. Le code OTP ne s\'affiche pas.',
          category: TicketCategory.payment,
          priority: TicketPriority.high,
          status: TicketStatus.open,
          createdAt: DateTime.now().subtract(const Duration(hours: 2)),
          updatedAt: DateTime.now().subtract(const Duration(hours: 2)),
          assignedAgentId: 'agent1',
          assignedAgentName: 'Awa Bâ',
          responses: [
            TicketResponse(
              id: '1',
              agentId: 'agent1',
              agentName: 'Awa Bâ',
              message:
                  'Bonjour Moussa, je comprends votre frustration. Pouvez-vous me confirmer que vous avez bien entré votre numéro Orange Money ?',
              timestamp: DateTime.now().subtract(
                const Duration(hours: 1, minutes: 30),
              ),
              isAgent: true,
            ),
            TicketResponse(
              id: '2',
              userId: 'user123',
              userName: 'Moussa Diop',
              message:
                  'Oui j\'ai bien entré le numéro, mais après validation, rien ne se passe.',
              timestamp: DateTime.now().subtract(const Duration(hours: 1)),
              isAgent: false,
            ),
          ],
          satisfactionScore: null,
          resolutionTime: null,
        ),
        SupportTicket(
          id: '2',
          userId: 'user456',
          userName: 'Fatou Sow',
          userEmail: 'fatou.sow@email.com',
          subject: 'Question sur l\'abonnement Premium',
          description:
              'Je voudrais savoir quelles sont les différences entre l\'abonnement Standard et Premium.',
          category: TicketCategory.subscription,
          priority: TicketPriority.medium,
          status: TicketStatus.inProgress,
          createdAt: DateTime.now().subtract(const Duration(hours: 4)),
          updatedAt: DateTime.now().subtract(const Duration(hours: 2)),
          assignedAgentId: 'agent2',
          assignedAgentName: 'Ibrahim Faye',
          responses: [
            TicketResponse(
              id: '3',
              agentId: 'agent2',
              agentName: 'Ibrahim Faye',
              message:
                  'Bonjour Fatou, l\'abonnement Premium vous donne accès à des analyses ESG avancées et des rapports personnalisés. Je vous envoie la documentation complète.',
              timestamp: DateTime.now().subtract(const Duration(hours: 3)),
              isAgent: true,
            ),
          ],
          satisfactionScore: null,
          resolutionTime: null,
        ),
        SupportTicket(
          id: '3',
          userId: 'user789',
          userName: 'Cheikh Tidiane',
          userEmail: 'cheikh.tidiane@email.com',
          subject: 'Erreur de calcul d\'empreinte carbone',
          description:
              'Le calcul de mon empreinte carbone semble incorrect. J\'ai fait 10km en vélo et ça m\'ajoute du CO2.',
          category: TicketCategory.technical,
          priority: TicketPriority.high,
          status: TicketStatus.resolved,
          createdAt: DateTime.now().subtract(const Duration(days: 1)),
          updatedAt: DateTime.now().subtract(const Duration(hours: 6)),
          assignedAgentId: 'agent1',
          assignedAgentName: 'Awa Bâ',
          responses: [
            TicketResponse(
              id: '4',
              agentId: 'agent1',
              agentName: 'Awa Bâ',
              message:
                  'Bonjour Cheikh, nous avons identifié et corrigé le bug. Le vélo est maintenant correctement comptabilisé comme transport à zéro émission.',
              timestamp: DateTime.now().subtract(const Duration(hours: 8)),
              isAgent: true,
            ),
            TicketResponse(
              id: '5',
              userId: 'user789',
              userName: 'Cheikh Tidiane',
              message: 'Merci beaucoup pour la correction rapide !',
              timestamp: DateTime.now().subtract(const Duration(hours: 6)),
              isAgent: false,
            ),
          ],
          satisfactionScore: 5,
          resolutionTime: const Duration(hours: 18),
        ),
      ];

      final agents = [
        SupportAgent(
          id: 'agent1',
          name: 'Awa Bâ',
          email: 'awa.ba@fintrace.sn',
          role: AgentRole.senior,
          status: AgentStatus.online,
          activeTickets: 3,
          totalTickets: 45,
          averageResponseTime: 1.2,
          satisfactionRate: 4.8,
          specialization: 'Paiements et facturation',
          joinDate: DateTime.now().subtract(const Duration(days: 180)),
        ),
        SupportAgent(
          id: 'agent2',
          name: 'Ibrahim Faye',
          email: 'ibrahim.faye@fintrace.sn',
          role: AgentRole.junior,
          status: AgentStatus.online,
          activeTickets: 2,
          totalTickets: 28,
          averageResponseTime: 2.5,
          satisfactionRate: 4.5,
          specialization: 'Support technique',
          joinDate: DateTime.now().subtract(const Duration(days: 90)),
        ),
        SupportAgent(
          id: 'agent3',
          name: 'Mariam Touré',
          email: 'mariam.toure@fintrace.sn',
          role: AgentRole.senior,
          status: AgentStatus.offline,
          activeTickets: 0,
          totalTickets: 62,
          averageResponseTime: 0.8,
          satisfactionRate: 4.9,
          specialization: 'ESG et analytics',
          joinDate: DateTime.now().subtract(const Duration(days: 365)),
        ),
      ];

      final metrics = SupportMetrics(
        totalTickets: tickets.length,
        ticketsByStatus: {
          'open': tickets.where((t) => t.status == TicketStatus.open).length,
          'inProgress': tickets
              .where((t) => t.status == TicketStatus.inProgress)
              .length,
          'resolved': tickets
              .where((t) => t.status == TicketStatus.resolved)
              .length,
          'closed': tickets
              .where((t) => t.status == TicketStatus.closed)
              .length,
        },
        ticketsByPriority: {
          'low': tickets.where((t) => t.priority == TicketPriority.low).length,
          'medium': tickets
              .where((t) => t.priority == TicketPriority.medium)
              .length,
          'high': tickets
              .where((t) => t.priority == TicketPriority.high)
              .length,
          'urgent': tickets
              .where((t) => t.priority == TicketPriority.urgent)
              .length,
        },
        resolutionRate: 85.0,
        averageResponseTime: 1.8,
        customerSatisfaction: 4.7,
      );

      setState(() {
        _tickets = tickets;
        _agents = agents;
        _metrics = metrics;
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
                    onPressed: _loadSupportData,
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
                  _buildTabBar(),
                  Expanded(
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        _buildTicketsTab(),
                        _buildAgentsTab(),
                        _buildAnalyticsTab(),
                        _buildSettingsTab(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showCreateTicketDialog,
        backgroundColor: const Color(0xFF2E7D32),
        icon: const Icon(Icons.add),
        label: const Text('Nouveau Ticket'),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      title: const Text(
        'Support Client',
        style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
      ),
      backgroundColor: const Color(0xFF2E7D32),
      elevation: 0,
      systemOverlayStyle: SystemUiOverlayStyle.light,
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh, color: Colors.white),
          onPressed: _loadSupportData,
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

    final onlineAgents = _agents
        .where((a) => a.status == AgentStatus.online)
        .length;
    final urgentTickets = _tickets
        .where((t) => t.priority == TicketPriority.urgent)
        .length;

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
            'Centre de Support',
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
                'Tickets Actifs',
                '${(_metrics!.ticketsByStatus['open'] ?? 0) + (_metrics!.ticketsByStatus['inProgress'] ?? 0)}',
                'Urgents: $urgentTickets',
                Icons.support_agent,
              ),
              _buildHeaderMetric(
                'Agents en ligne',
                '$onlineAgents/${_agents.length}',
                'Disponibles',
                Icons.people,
              ),
              _buildHeaderMetric(
                'Satisfaction',
                '${_metrics!.customerSatisfaction.toStringAsFixed(1)}/5',
                'Taux: ${_metrics!.resolutionRate.toStringAsFixed(1)}%',
                Icons.sentiment_satisfied,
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
          Tab(icon: Icon(Icons.support_agent), text: 'Tickets'),
          Tab(icon: Icon(Icons.people), text: 'Agents'),
          Tab(icon: Icon(Icons.analytics), text: 'Analytics'),
          Tab(icon: Icon(Icons.settings), text: 'Paramètres'),
        ],
      ),
    );
  }

  Widget _buildTicketsTab() {
    return Column(
      children: [
        _buildTicketsFilter(),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: _tickets.length,
            itemBuilder: (context, index) {
              return _buildTicketCard(_tickets[index]);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildTicketsFilter() {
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
                hintText: 'Rechercher un ticket...',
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

  Widget _buildTicketCard(SupportTicket ticket) {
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
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _getTicketStatusColor(
                    ticket.status,
                  ).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  _getTicketStatusIcon(ticket.status),
                  color: _getTicketStatusColor(ticket.status),
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ticket.subject,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '${ticket.userName} • ${ticket.userEmail}',
                      style: TextStyle(color: Colors.grey[600], fontSize: 12),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _getPriorityColor(ticket.priority),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _getPriorityLabel(ticket.priority),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            ticket.description,
            style: TextStyle(color: Colors.grey[700], fontSize: 14),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _buildTicketInfo(
                'Catégorie',
                _getCategoryLabel(ticket.category),
                Icons.category,
              ),
              const SizedBox(width: 16),
              _buildTicketInfo(
                'Agent',
                ticket.assignedAgentName ?? 'Non assigné',
                Icons.person,
              ),
              const SizedBox(width: 16),
              _buildTicketInfo(
                'Créé',
                DateFormat('dd/MM HH:mm', 'fr_FR').format(ticket.createdAt),
                Icons.access_time,
              ),
            ],
          ),
          if (ticket.responses.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(Icons.message, color: Colors.grey[600], size: 16),
                  const SizedBox(width: 4),
                  Text(
                    '${ticket.responses.length} réponses',
                    style: TextStyle(color: Colors.grey[600], fontSize: 12),
                  ),
                  const Spacer(),
                  if (ticket.responses.last.isAgent)
                    Text(
                      'Dernière réponse: ${DateFormat('HH:mm', 'fr_FR').format(ticket.responses.last.timestamp)}',
                      style: TextStyle(color: Colors.grey[600], fontSize: 12),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: () => _showTicketDetails(ticket),
                child: const Text('Voir détails'),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: () => _assignTicket(ticket),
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

  Widget _buildTicketInfo(String label, String value, IconData icon) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: const Color(0xFF2E7D32), size: 16),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(color: Colors.grey[600], fontSize: 10),
              ),
            ],
          ),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildAgentsTab() {
    return Column(
      children: [
        _buildAgentsStats(),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: _agents.length,
            itemBuilder: (context, index) {
              return _buildAgentCard(_agents[index]);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildAgentsStats() {
    final onlineAgents = _agents
        .where((a) => a.status == AgentStatus.online)
        .length;
    final busyAgents = _agents.where((a) => a.activeTickets > 0).length;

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
            child: _buildAgentStat(
              'En ligne',
              '$onlineAgents',
              Icons.online_prediction,
              Colors.green,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: _buildAgentStat(
              'Occupés',
              '$busyAgents',
              Icons.work,
              Colors.orange,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: _buildAgentStat(
              'Total',
              '${_agents.length}',
              Icons.people,
              const Color(0xFF2E7D32),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAgentStat(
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

  Widget _buildAgentCard(SupportAgent agent) {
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
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: _getAgentStatusColor(
                    agent.status,
                  ).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(25),
                ),
                child: Icon(
                  Icons.person,
                  color: _getAgentStatusColor(agent.status),
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      agent.name,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      _getRoleLabel(agent.role),
                      style: TextStyle(color: Colors.grey[600], fontSize: 14),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _getAgentStatusColor(agent.status),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _getAgentStatusLabel(agent.status),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Spécialisation: ${agent.specialization}',
            style: TextStyle(color: Colors.grey[600], fontSize: 14),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildAgentMetric(
                  'Tickets actifs',
                  '${agent.activeTickets}',
                  Icons.assignment,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildAgentMetric(
                  'Temps réponse',
                  '${agent.averageResponseTime}h',
                  Icons.access_time,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildAgentMetric(
                  'Satisfaction',
                  '${agent.satisfactionRate}/5',
                  Icons.star,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: () => _showAgentDetails(agent),
                child: const Text('Voir détails'),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: () => _assignTicketsToAgent(agent),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2E7D32),
                  foregroundColor: Colors.white,
                ),
                child: const Text('Assigner tickets'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAgentMetric(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: const Color(0xFF2E7D32), size: 20),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
        ),
        Text(label, style: TextStyle(color: Colors.grey[600], fontSize: 10)),
      ],
    );
  }

  Widget _buildAnalyticsTab() {
    if (_metrics == null) return const SizedBox.shrink();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildPerformanceMetrics(),
          const SizedBox(height: 16),
          _buildTicketsTrendChart(),
          const SizedBox(height: 16),
          _buildCategoryBreakdown(),
          const SizedBox(height: 16),
          _buildResponseTimeChart(),
        ],
      ),
    );
  }

  Widget _buildPerformanceMetrics() {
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
                  'Taux de résolution',
                  '${_metrics!.resolutionRate.toStringAsFixed(1)}%',
                  Icons.check_circle,
                  Colors.green,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildPerformanceCard(
                  'Temps réponse moyen',
                  '${_metrics!.averageResponseTime}h',
                  Icons.access_time,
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
                  'Satisfaction client',
                  '${_metrics!.customerSatisfaction}/5',
                  Icons.sentiment_satisfied,
                  Colors.orange,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildPerformanceCard(
                  'Tickets traités',
                  '${_metrics!.ticketsByStatus['resolved']}',
                  Icons.done_all,
                  const Color(0xFF2E7D32),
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
            label,
            style: TextStyle(color: color, fontSize: 12),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildTicketsTrendChart() {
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
            'Tendance des Tickets (7 derniers jours)',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          SizedBox(height: 200, child: _buildTrendLineChart()),
        ],
      ),
    );
  }

  Widget _buildTrendLineChart() {
    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: 5,
        ),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              getTitlesWidget: (value, meta) {
                return Text(
                  value.toInt().toString(),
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
                const days = ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'];
                if (value.toInt() >= 0 && value.toInt() < days.length) {
                  return Text(days[value.toInt()]);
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
              FlSpot(0, 12),
              FlSpot(1, 15),
              FlSpot(2, 18),
              FlSpot(3, 14),
              FlSpot(4, 20),
              FlSpot(5, 16),
              FlSpot(6, 22),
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

  Widget _buildCategoryBreakdown() {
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
            'Répartition par Catégorie',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 200,
            child: PieChart(
              PieChartData(
                sections: [
                  PieChartSectionData(
                    value: 40,
                    title: '40%',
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
                    value: 15,
                    title: '15%',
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
              _buildLegendItem('Paiements', const Color(0xFF2E7D32)),
              _buildLegendItem('Technique', const Color(0xFF2196F3)),
              _buildLegendItem('Abonnement', const Color(0xFFFF9800)),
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

  Widget _buildResponseTimeChart() {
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
            'Temps de Réponse par Agent',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 200,
            child: BarChart(
              BarChartData(
                gridData: FlGridData(show: false),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        return Text(
                          '${value.toInt()}h',
                          style: const TextStyle(fontSize: 10),
                        );
                      },
                    ),
                  ),
                  rightTitles: AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  topTitles: AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        if (value.toInt() < _agents.length) {
                          return Text(
                            _agents[value.toInt()].name.split(' ').first,
                            style: const TextStyle(fontSize: 10),
                          );
                        }
                        return const Text('');
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                barGroups: _agents.asMap().entries.map((entry) {
                  return BarChartGroupData(
                    x: entry.key,
                    barRods: [
                      BarChartRodData(
                        toY: entry.value.averageResponseTime,
                        color: _getAgentStatusColor(entry.value.status),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSettingsSection('Configuration du Support', [
            _buildSettingItem(
              'Temps de réponse cible',
              '2 heures',
              Icons.timer,
            ),
            _buildSettingItem(
              'Tickets par agent',
              '10 maximum',
              Icons.assignment,
            ),
            _buildSettingItem(
              'Notifications automatiques',
              'Activées',
              Icons.notifications,
            ),
          ]),
          const SizedBox(height: 16),
          _buildSettingsSection('Modèles de Réponse', [
            _buildSettingItem(
              'Réponse initiale',
              'Personnalisée',
              Icons.message,
            ),
            _buildSettingItem('Résolution', 'Template', Icons.check_circle),
            _buildSettingItem('Escalade', 'Automatique', Icons.arrow_upward),
          ]),
          const SizedBox(height: 16),
          _buildSettingsSection('Intégrations', [
            _buildSettingItem('Email', 'Configuré', Icons.email),
            _buildSettingItem('SMS', 'Orange Money', Icons.sms),
            _buildSettingItem('Slack', 'Activé', Icons.message),
          ]),
        ],
      ),
    );
  }

  Widget _buildSettingsSection(String title, List<Widget> items) {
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
          Text(
            title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          ...items,
        ],
      ),
    );
  }

  Widget _buildSettingItem(String label, String value, IconData icon) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF2E7D32), size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Text(
                  value,
                  style: TextStyle(color: Colors.grey[600], fontSize: 12),
                ),
              ],
            ),
          ),
          Icon(Icons.arrow_forward_ios, color: Colors.grey[400], size: 16),
        ],
      ),
    );
  }

  // Méthodes utilitaires

  Color _getTicketStatusColor(TicketStatus status) {
    switch (status) {
      case TicketStatus.open:
        return Colors.blue;
      case TicketStatus.inProgress:
        return Colors.orange;
      case TicketStatus.resolved:
        return Colors.green;
      case TicketStatus.closed:
        return Colors.grey;
    }
  }

  IconData _getTicketStatusIcon(TicketStatus status) {
    switch (status) {
      case TicketStatus.open:
        return Icons.inbox;
      case TicketStatus.inProgress:
        return Icons.hourglass_empty;
      case TicketStatus.resolved:
        return Icons.check_circle;
      case TicketStatus.closed:
        return Icons.archive;
    }
  }

  Color _getPriorityColor(TicketPriority priority) {
    switch (priority) {
      case TicketPriority.low:
        return Colors.green;
      case TicketPriority.medium:
        return Colors.orange;
      case TicketPriority.high:
        return Colors.red;
      case TicketPriority.urgent:
        return Colors.purple;
    }
  }

  String _getPriorityLabel(TicketPriority priority) {
    switch (priority) {
      case TicketPriority.low:
        return 'Bas';
      case TicketPriority.medium:
        return 'Moyen';
      case TicketPriority.high:
        return 'Élevé';
      case TicketPriority.urgent:
        return 'Urgent';
    }
  }

  String _getCategoryLabel(TicketCategory category) {
    switch (category) {
      case TicketCategory.payment:
        return 'Paiement';
      case TicketCategory.technical:
        return 'Technique';
      case TicketCategory.subscription:
        return 'Abonnement';
      case TicketCategory.account:
        return 'Compte';
      case TicketCategory.other:
        return 'Autre';
    }
  }

  Color _getAgentStatusColor(AgentStatus status) {
    switch (status) {
      case AgentStatus.online:
        return Colors.green;
      case AgentStatus.busy:
        return Colors.orange;
      case AgentStatus.offline:
        return Colors.grey;
      case AgentStatus.away:
        return Colors.red;
    }
  }

  String _getAgentStatusLabel(AgentStatus status) {
    switch (status) {
      case AgentStatus.online:
        return 'En ligne';
      case AgentStatus.busy:
        return 'Occupé';
      case AgentStatus.offline:
        return 'Hors ligne';
      case AgentStatus.away:
        return 'Absent';
    }
  }

  String _getRoleLabel(AgentRole role) {
    switch (role) {
      case AgentRole.junior:
        return 'Agent Junior';
      case AgentRole.senior:
        return 'Agent Senior';
      case AgentRole.supervisor:
        return 'Superviseur';
      case AgentRole.manager:
        return 'Manager';
    }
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
              leading: Icon(Icons.priority_high, color: Colors.red),
              title: Text('Ticket urgent non assigné'),
              subtitle: Text('Problème de paiement - Il y a 5 min'),
            ),
            ListTile(
              leading: Icon(Icons.person_add, color: Colors.green),
              title: Text('Nouvel agent disponible'),
              subtitle: Text('Mariam Touré est en ligne'),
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

  void _showCreateTicketDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Créer un Nouveau Ticket'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              decoration: InputDecoration(
                labelText: 'Sujet',
                border: OutlineInputBorder(),
              ),
            ),
            SizedBox(height: 16),
            TextField(
              decoration: InputDecoration(
                labelText: 'Description',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
            SizedBox(height: 16),
            DropdownButtonFormField<String>(
              decoration: InputDecoration(
                labelText: 'Catégorie',
                border: OutlineInputBorder(),
              ),
              items: [
                DropdownMenuItem(value: 'payment', child: Text('Paiement')),
                DropdownMenuItem(value: 'technical', child: Text('Technique')),
                DropdownMenuItem(
                  value: 'subscription',
                  child: Text('Abonnement'),
                ),
              ],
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
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Ticket créé avec succès !'),
                  backgroundColor: Color(0xFF2E7D32),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2E7D32),
              foregroundColor: Colors.white,
            ),
            child: const Text('Créer'),
          ),
        ],
      ),
    );
  }

  void _showTicketDetails(SupportTicket ticket) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => TicketDetailScreen(ticket: ticket),
      ),
    );
  }

  void _assignTicket(SupportTicket ticket) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Assigner le Ticket'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: _agents.map((agent) {
            return ListTile(
              title: Text(agent.name),
              subtitle: Text('${agent.activeTickets} tickets actifs'),
              leading: Radio<String>(
                value: agent.id,
                // ignore: deprecated_member_use
                groupValue: ticket.assignedAgentId,
                // ignore: deprecated_member_use
                onChanged: (value) {
                  Navigator.pop(context);
                  setState(() {
                    ticket.assignedAgentId = value;
                    ticket.assignedAgentName = _agents
                        .firstWhere((a) => a.id == value)
                        .name;
                  });
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Ticket assigné avec succès !'),
                      backgroundColor: Color(0xFF2E7D32),
                    ),
                  );
                },
              ),
              trailing: ticket.assignedAgentId == agent.id
                  ? const Icon(Icons.check_circle, color: Colors.green)
                  : null,
              onTap: () {
                setState(() {
                  ticket.assignedAgentId = agent.id;
                  ticket.assignedAgentName = agent.name;
                });
                Navigator.pop(context);
              },
            );
          }).toList(),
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

  void _showAgentDetails(SupportAgent agent) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(agent.name),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Email: ${agent.email}'),
              Text('Rôle: ${_getRoleLabel(agent.role)}'),
              Text('Statut: ${_getAgentStatusLabel(agent.status)}'),
              Text('Spécialisation: ${agent.specialization}'),
              Text('Tickets actifs: ${agent.activeTickets}'),
              Text('Total tickets: ${agent.totalTickets}'),
              Text('Temps réponse moyen: ${agent.averageResponseTime}h'),
              Text('Taux satisfaction: ${agent.satisfactionRate}/5'),
              const SizedBox(height: 16),
              Text(
                'Date d\'embauche: ${DateFormat('dd MMM yyyy', 'fr_FR').format(agent.joinDate)}',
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

  void _assignTicketsToAgent(SupportAgent agent) {
    final unassignedTickets = _tickets
        .where((t) => t.assignedAgentId == null)
        .length;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Assigner des tickets à ${agent.name}'),
        content: Text(
          'Il y a $unassignedTickets tickets non assignés. Combien souhaitez-vous assigner ?',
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
                SnackBar(
                  content: Text('Tickets assignés à ${agent.name} !'),
                  backgroundColor: const Color(0xFF2E7D32),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2E7D32),
              foregroundColor: Colors.white,
            ),
            child: const Text('Assigner'),
          ),
        ],
      ),
    );
  }
}

// Classes de données pour le support

class SupportTicket {
  final String id;
  final String userId;
  final String userName;
  final String userEmail;
  final String subject;
  final String description;
  final TicketCategory category;
  final TicketPriority priority;
  TicketStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;
  String? assignedAgentId;
  String? assignedAgentName;
  final List<TicketResponse> responses;
  int? satisfactionScore;
  Duration? resolutionTime;

  SupportTicket({
    required this.id,
    required this.userId,
    required this.userName,
    required this.userEmail,
    required this.subject,
    required this.description,
    required this.category,
    required this.priority,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.assignedAgentId,
    this.assignedAgentName,
    required this.responses,
    this.satisfactionScore,
    this.resolutionTime,
  });
}

class TicketResponse {
  final String id;
  final String? agentId;
  final String? agentName;
  final String? userId;
  final String? userName;
  final String message;
  final DateTime timestamp;
  final bool isAgent;

  TicketResponse({
    required this.id,
    this.agentId,
    this.agentName,
    this.userId,
    this.userName,
    required this.message,
    required this.timestamp,
    required this.isAgent,
  });
}

class SupportAgent {
  final String id;
  final String name;
  final String email;
  final AgentRole role;
  AgentStatus status;
  final int activeTickets;
  final int totalTickets;
  final double averageResponseTime;
  final double satisfactionRate;
  final String specialization;
  final DateTime joinDate;

  SupportAgent({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.status,
    required this.activeTickets,
    required this.totalTickets,
    required this.averageResponseTime,
    required this.satisfactionRate,
    required this.specialization,
    required this.joinDate,
  });
}

class SupportMetrics {
  final int totalTickets;
  final Map<String, int> ticketsByStatus;
  final Map<String, int> ticketsByPriority;
  final double resolutionRate;
  final double averageResponseTime;
  final double customerSatisfaction;

  SupportMetrics({
    required this.totalTickets,
    required this.ticketsByStatus,
    required this.ticketsByPriority,
    required this.resolutionRate,
    required this.averageResponseTime,
    required this.customerSatisfaction,
  });
}

enum TicketStatus { open, inProgress, resolved, closed }

enum TicketPriority { low, medium, high, urgent }

enum TicketCategory { payment, technical, subscription, account, other }

enum AgentStatus { online, busy, offline, away }

enum AgentRole { junior, senior, supervisor, manager }

// Écran de détail du ticket
class TicketDetailScreen extends StatefulWidget {
  final SupportTicket ticket;

  const TicketDetailScreen({super.key, required this.ticket});

  @override
  State<TicketDetailScreen> createState() => _TicketDetailScreenState();
}

class _TicketDetailScreenState extends State<TicketDetailScreen> {
  final TextEditingController _responseController = TextEditingController();

  @override
  void dispose() {
    _responseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.ticket.subject),
        backgroundColor: const Color(0xFF2E7D32),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _buildTicketInfo(),
                const SizedBox(height: 16),
                ...widget.ticket.responses.map(
                  (response) => _buildResponseBubble(response),
                ),
              ],
            ),
          ),
          _buildResponseInput(),
        ],
      ),
    );
  }

  Widget _buildTicketInfo() {
    return Container(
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.ticket.subject,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            widget.ticket.description,
            style: TextStyle(color: Colors.grey[700], fontSize: 14),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                'Statut: ${widget.ticket.status.name}',
                style: TextStyle(
                  color: _getTicketStatusColor(widget.ticket.status),
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 16),
              Text(
                'Priorité: ${widget.ticket.priority.name}',
                style: TextStyle(
                  color: _getPriorityColor(widget.ticket.priority),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildResponseBubble(TicketResponse response) {
    final isAgent = response.isAgent;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: isAgent
            ? MainAxisAlignment.start
            : MainAxisAlignment.end,
        children: [
          if (!isAgent) const Spacer(),
          Flexible(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isAgent ? Colors.grey[100] : const Color(0xFF2E7D32),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isAgent
                        ? response.agentName ?? 'Agent'
                        : response.userName ?? 'Client',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: isAgent ? Colors.black87 : Colors.white,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    response.message,
                    style: TextStyle(
                      color: isAgent ? Colors.black87 : Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    DateFormat('HH:mm', 'fr_FR').format(response.timestamp),
                    style: TextStyle(
                      color: isAgent ? Colors.grey[600] : Colors.white70,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (isAgent) const Spacer(),
        ],
      ),
    );
  }

  Widget _buildResponseInput() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 5,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _responseController,
              decoration: const InputDecoration(
                hintText: 'Tapez votre réponse...',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
              minLines: 1,
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            onPressed: _sendResponse,
            icon: const Icon(Icons.send),
            style: IconButton.styleFrom(
              backgroundColor: const Color(0xFF2E7D32),
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  void _sendResponse() {
    if (_responseController.text.isNotEmpty) {
      // Implémenter l'envoi de la réponse
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Réponse envoyée avec succès !'),
          backgroundColor: Color(0xFF2E7D32),
        ),
      );
      _responseController.clear();
    }
  }

  Color _getTicketStatusColor(TicketStatus status) {
    switch (status) {
      case TicketStatus.open:
        return Colors.blue;
      case TicketStatus.inProgress:
        return Colors.orange;
      case TicketStatus.resolved:
        return Colors.green;
      case TicketStatus.closed:
        return Colors.grey;
    }
  }

  Color _getPriorityColor(TicketPriority priority) {
    switch (priority) {
      case TicketPriority.low:
        return Colors.green;
      case TicketPriority.medium:
        return Colors.orange;
      case TicketPriority.high:
        return Colors.red;
      case TicketPriority.urgent:
        return Colors.purple;
    }
  }
}

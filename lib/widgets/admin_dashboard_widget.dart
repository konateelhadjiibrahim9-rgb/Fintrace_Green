import 'package:flutter/material.dart';
import '../data/services/demo_seeder_service.dart';

/// Dashboard Admin simplifié pour la démo
/// Permet de voir les notifications push envoyées et les paiements en attente
class AdminDashboardWidget extends StatefulWidget {
  const AdminDashboardWidget({super.key});

  @override
  State<AdminDashboardWidget> createState() => _AdminDashboardWidgetState();
}

class _AdminDashboardWidgetState extends State<AdminDashboardWidget>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Données simulées pour la démo
  final List<PushNotification> _pushNotifications = [
    PushNotification(
      id: '1',
      type: 'budget_alert',
      recipient: 'user@example.com',
      title: 'Alert Budget',
      message: 'Vous avez dépassé votre budget Transport',
      status: 'delivered',
      timestamp: DateTime.now().subtract(const Duration(minutes: 5)),
    ),
    PushNotification(
      id: '2',
      type: 'payment_confirmed',
      recipient: 'user2@example.com',
      title: 'Paiement confirmé',
      message: 'Votre abonnement Premium est actif',
      status: 'delivered',
      timestamp: DateTime.now().subtract(const Duration(minutes: 15)),
    ),
    PushNotification(
      id: '3',
      type: 'esg_advice',
      recipient: 'user3@example.com',
      title: 'Conseil ESG',
      message: 'Privilégiez le vélo pour réduire votre empreinte',
      status: 'pending',
      timestamp: DateTime.now().subtract(const Duration(minutes: 30)),
    ),
  ];

  final List<PendingPayment> _pendingPayments = [
    PendingPayment(
      id: 'PAY-001',
      userId: 'user1@example.com',
      amount: 3000.0,
      paymentMethod: 'MTN Mobile Money',
      reference: 'REF-001',
      status: 'pending',
      timestamp: DateTime.now().subtract(const Duration(hours: 2)),
    ),
    PendingPayment(
      id: 'PAY-002',
      userId: 'user2@example.com',
      amount: 5000.0,
      paymentMethod: 'Orange Money',
      reference: 'REF-002',
      status: 'pending',
      timestamp: DateTime.now().subtract(const Duration(hours: 5)),
    ),
    PendingPayment(
      id: 'PAY-003',
      userId: 'user3@example.com',
      amount: 10000.0,
      paymentMethod: 'Moov',
      reference: 'REF-003',
      status: 'pending',
      timestamp: DateTime.now().subtract(const Duration(hours: 8)),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard Admin'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.play_circle_outline),
            onPressed: _seedDemoData,
            tooltip: 'Mode Démo',
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(text: 'Notifications Push'),
            Tab(text: 'Paiements en attente'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildPushNotificationsTab(),
          _buildPendingPaymentsTab(),
        ],
      ),
    );
  }

  Future<void> _seedDemoData() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Mode Démo'),
        content: const Text('Voulez-vous générer 10 transactions de démonstration ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
            ),
            child: const Text('Générer'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final seeder = DemoSeederService();
      final success = await seeder.seedDemoTransactions();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              success ? '✅ Transactions démo générées avec succès' : '❌ Erreur génération démo',
            ),
            backgroundColor: success ? Colors.green : Colors.red,
          ),
        );
      }
    }
  }

  Widget _buildPushNotificationsTab() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _pushNotifications.length,
      itemBuilder: (context, index) {
        final notification = _pushNotifications[index];
        return _buildNotificationCard(notification);
      },
    );
  }

  Widget _buildNotificationCard(PushNotification notification) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _buildNotificationIcon(notification.type),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        notification.title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        notification.recipient,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
                _buildStatusBadge(notification.status),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              notification.message,
              style: const TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 8),
            Text(
              _formatTimestamp(notification.timestamp),
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[500],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotificationIcon(String type) {
    IconData icon;
    Color color;

    switch (type) {
      case 'budget_alert':
        icon = Icons.warning;
        color = Colors.orange;
        break;
      case 'payment_confirmed':
        icon = Icons.check_circle;
        color = Colors.green;
        break;
      case 'esg_advice':
        icon = Icons.eco;
        color = Colors.green;
        break;
      default:
        icon = Icons.notifications;
        color = Colors.blue;
    }

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: color),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color color;
    String label;

    switch (status) {
      case 'delivered':
        color = Colors.green;
        label = 'Livré';
        break;
      case 'pending':
        color = Colors.orange;
        label = 'En attente';
        break;
      case 'failed':
        color = Colors.red;
        label = 'Échoué';
        break;
      default:
        color = Colors.grey;
        label = status;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }

  Widget _buildPendingPaymentsTab() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _pendingPayments.length,
      itemBuilder: (context, index) {
        final payment = _pendingPayments[index];
        return _buildPaymentCard(payment);
      },
    );
  }

  Widget _buildPaymentCard(PendingPayment payment) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.payment, color: Colors.green),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        payment.reference,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        payment.userId,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
                _buildStatusBadge(payment.status),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Montant',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                    ),
                    Text(
                      '${payment.amount.toStringAsFixed(0)} FCFA',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Méthode',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                    ),
                    Text(
                      payment.paymentMethod,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _validatePayment(payment),
                    icon: const Icon(Icons.check, size: 18),
                    label: const Text('Valider'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _rejectPayment(payment),
                    icon: const Icon(Icons.close, size: 18),
                    label: const Text('Rejeter'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              _formatTimestamp(payment.timestamp),
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[500],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _validatePayment(PendingPayment payment) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Paiement ${payment.reference} validé'),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _rejectPayment(PendingPayment payment) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Paiement ${payment.reference} rejeté'),
        backgroundColor: Colors.red,
      ),
    );
  }

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inMinutes < 60) {
      return 'Il y a ${difference.inMinutes} min';
    } else if (difference.inHours < 24) {
      return 'Il y a ${difference.inHours} h';
    } else {
      return 'Il y a ${difference.inDays} j';
    }
  }
}

class PushNotification {
  final String id;
  final String type;
  final String recipient;
  final String title;
  final String message;
  final String status;
  final DateTime timestamp;

  PushNotification({
    required this.id,
    required this.type,
    required this.recipient,
    required this.title,
    required this.message,
    required this.status,
    required this.timestamp,
  });
}

class PendingPayment {
  final String id;
  final String userId;
  final double amount;
  final String paymentMethod;
  final String reference;
  final String status;
  final DateTime timestamp;

  PendingPayment({
    required this.id,
    required this.userId,
    required this.amount,
    required this.paymentMethod,
    required this.reference,
    required this.status,
    required this.timestamp,
  });
}

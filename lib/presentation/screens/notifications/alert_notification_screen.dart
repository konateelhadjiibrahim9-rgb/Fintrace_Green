import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fin_trace/data/models/notification_model.dart';
import 'package:fin_trace/presentation/providers/alert_notification_provider.dart';
import 'package:intl/intl.dart';

class AlertNotificationScreen extends ConsumerStatefulWidget {
  const AlertNotificationScreen({super.key});

  @override
  ConsumerState<AlertNotificationScreen> createState() =>
      _AlertNotificationScreenState();
}

class _AlertNotificationScreenState
    extends ConsumerState<AlertNotificationScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  String _getTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inSeconds < 60) {
      return 'à l\'instant';
    } else if (difference.inMinutes < 60) {
      return 'il y a ${difference.inMinutes}m';
    } else if (difference.inHours < 24) {
      return 'il y a ${difference.inHours}h';
    } else if (difference.inDays < 7) {
      return 'il y a ${difference.inDays}j';
    } else {
      return DateFormat('dd MMM', 'fr_FR').format(dateTime);
    }
  }

  Color _getSeverityColor(AlertSeverity severity) {
    switch (severity) {
      case AlertSeverity.info:
        return Colors.blue;
      case AlertSeverity.warning:
        return Colors.orange;
      case AlertSeverity.critical:
        return Colors.red;
    }
  }

  IconData _getTypeIcon(NotificationType type) {
    switch (type) {
      case NotificationType.transactionAlert:
        return Icons.receipt_long_outlined;
      case NotificationType.budgetWarning:
        return Icons.account_balance_wallet_outlined;
      case NotificationType.recurringReminder:
        return Icons.calendar_today_outlined;
      case NotificationType.ruleExecution:
        return Icons.rule_outlined;
      case NotificationType.systemNotification:
        return Icons.notifications_outlined;
      case NotificationType.promotionAlert:
        return Icons.local_offer_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final recentNotifications = ref.watch(recentNotificationsProvider(null));
    final unreadCount = ref.watch(unreadNotificationCountProvider(null));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications et Alertes'),
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(
              icon: const Icon(Icons.notifications_none),
              text: 'Récentes',
              child: unreadCount
                  .whenData((count) {
                    return count > 0
                        ? Badge(
                            label: Text(count.toString()),
                            child: const SizedBox(),
                          )
                        : const SizedBox();
                  })
                  .asData
                  ?.value,
            ),
            const Tab(icon: Icon(Icons.settings_outlined), text: 'Préférences'),
            const Tab(icon: Icon(Icons.history_outlined), text: 'Historique'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildRecentTab(recentNotifications),
          _buildPreferencesTab(),
          _buildHistoryTab(),
        ],
      ),
    );
  }

  Widget _buildRecentTab(AsyncValue<List<NotificationModel>> notifications) {
    return notifications.when(
      data: (items) {
        if (items.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.notifications_none,
                  size: 64,
                  color: Colors.grey[300],
                ),
                const SizedBox(height: 16),
                Text(
                  'Aucune notification',
                  style: Theme.of(
                    context,
                  ).textTheme.titleMedium?.copyWith(color: Colors.grey[600]),
                ),
              ],
            ),
          );
        }

        return CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: _buildFilterBar(),
              ),
            ),
            SliverList(
              delegate: SliverChildBuilderDelegate((context, index) {
                final notification = items[index];
                return _buildNotificationCard(notification);
              }, childCount: items.length),
            ),
          ],
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(child: Text('Erreur: $error')),
    );
  }

  Widget _buildFilterBar() {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Rechercher...',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
            ),
            onChanged: (value) {
              setState(() {});
            },
          ),
        ),
        const SizedBox(width: 8),
        PopupMenuButton<NotificationType?>(
          onSelected: (_) {
            // Filter implementation can be added later
          },
          itemBuilder: (context) => [
            const PopupMenuItem(value: null, child: Text('Tous les types')),
            ...NotificationType.values.map(
              (type) => PopupMenuItem(
                value: type,
                child: Text(
                  type.index == 0
                      ? 'Alerte Transaction'
                      : type.index == 1
                      ? 'Avertissement Budget'
                      : type.index == 2
                      ? 'Rappel Récurrent'
                      : type.index == 3
                      ? 'Exécution Règle'
                      : type.index == 4
                      ? 'Notification Système'
                      : 'Alerte Promotion',
                ),
              ),
            ),
          ],
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey[300]!),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.filter_list),
          ),
        ),
      ],
    );
  }

  Widget _buildNotificationCard(NotificationModel notification) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: _getSeverityColor(
              notification.severity,
            ).withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            _getTypeIcon(notification.type),
            color: _getSeverityColor(notification.severity),
          ),
        ),
        title: Text(
          notification.title,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              notification.message,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Text(
                  _getTimeAgo(notification.createdAt),
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: _getSeverityColor(
                      notification.severity,
                    ).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    notification.getSeverityLabel(),
                    style: TextStyle(
                      fontSize: 12,
                      color: _getSeverityColor(notification.severity),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        trailing: notification.isRead
            ? const SizedBox()
            : Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: Colors.blue,
                  shape: BoxShape.circle,
                ),
              ),
        onTap: () {
          _showNotificationDetails(notification);
        },
      ),
    );
  }

  void _showNotificationDetails(NotificationModel notification) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Icon(
                  _getTypeIcon(notification.type),
                  color: _getSeverityColor(notification.severity),
                  size: 32,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        notification.title,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        notification.getTypeLabel(),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              notification.message,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            if (notification.description != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  notification.description!,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _getTimeAgo(notification.createdAt),
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
                ),
                Chip(
                  label: Text(notification.getSeverityLabel()),
                  backgroundColor: _getSeverityColor(
                    notification.severity,
                  ).withValues(alpha: 0.2),
                  labelStyle: TextStyle(
                    color: _getSeverityColor(notification.severity),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  ref
                      .read(firebaseNotificationRepositoryProvider)
                      .markAsRead(
                        FirebaseAuth.instance.currentUser?.uid ?? '',
                        notification.id,
                      );
                },
                child: const Text('Marquer comme lu'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPreferencesTab() {
    final preferences = ref.watch(notificationPreferencesProvider(null));

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Canaux de Notification',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        SwitchListTile(
          title: const Text('Notifications Push'),
          subtitle: const Text('Recevoir les notifications en arrière-plan'),
          value: preferences['enablePushNotifications'] ?? true,
          onChanged: (value) {
            ref
                .read(notificationPreferencesProvider(null).notifier)
                .setPushEnabled(value);
          },
        ),
        SwitchListTile(
          title: const Text('Notifications Email'),
          subtitle: const Text('Recevoir les alertes par email'),
          value: preferences['enableEmailNotifications'] ?? true,
          onChanged: (value) {
            ref
                .read(notificationPreferencesProvider(null).notifier)
                .setEmailEnabled(value);
          },
        ),
        const SizedBox(height: 16),
        Text(
          'Types d\'Alertes',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        SwitchListTile(
          title: const Text('Alertes de Transaction'),
          subtitle: const Text('Notifications lors des transactions'),
          value: preferences['enableTransactionAlerts'] ?? true,
          onChanged: (value) {
            ref
                .read(notificationPreferencesProvider(null).notifier)
                .setTransactionAlertsEnabled(value);
          },
        ),
        SwitchListTile(
          title: const Text('Avertissements de Budget'),
          subtitle: const Text('Notifications quand vous atteignez la limite'),
          value: preferences['enableBudgetAlerts'] ?? true,
          onChanged: (value) {
            ref
                .read(notificationPreferencesProvider(null).notifier)
                .setBudgetAlertsEnabled(value);
          },
        ),
        SwitchListTile(
          title: const Text('Rappels Récurrents'),
          subtitle: const Text('Rappels pour les transactions récurrentes'),
          value: preferences['enableRecurringReminders'] ?? true,
          onChanged: (value) {
            ref
                .read(notificationPreferencesProvider(null).notifier)
                .setRecurringRemindersEnabled(value);
          },
        ),
        const SizedBox(height: 16),
        Text(
          'Heures Silencieuses',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        SwitchListTile(
          title: const Text('Activer les heures silencieuses'),
          value: preferences['quietHoursEnabled'] ?? false,
          onChanged: (value) {
            ref
                .read(notificationPreferencesProvider(null).notifier)
                .setQuietHoursEnabled(value);
          },
        ),
      ],
    );
  }

  Widget _buildHistoryTab() {
    final allNotifications = ref.watch(allNotificationsProvider(null));

    return allNotifications.when(
      data: (items) {
        if (items.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.history_outlined, size: 64, color: Colors.grey[300]),
                const SizedBox(height: 16),
                Text(
                  'Aucun historique',
                  style: Theme.of(
                    context,
                  ).textTheme.titleMedium?.copyWith(color: Colors.grey[600]),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          itemCount: items.length,
          itemBuilder: (context, index) {
            final notification = items[index];
            return _buildNotificationCard(notification);
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(child: Text('Erreur: $error')),
    );
  }
}

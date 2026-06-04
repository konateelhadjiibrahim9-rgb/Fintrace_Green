import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../data/models/activity_log_model.dart';
import '../../providers/activity_log_provider.dart';
import '../../providers/firebase_provider.dart';
import '../../../core/constants/app_colors.dart';

class ActivityLogScreen extends ConsumerStatefulWidget {
  const ActivityLogScreen({super.key});

  @override
  ConsumerState<ActivityLogScreen> createState() => _ActivityLogScreenState();
}

class _ActivityLogScreenState extends ConsumerState<ActivityLogScreen> {
  ActivityType? _selectedTypeFilter;
  ActivityStatus? _selectedStatusFilter;
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final logsAsync = ref.watch(recentActivityLogsProvider);
    final countAsync = ref.watch(activityCountProvider);
    final statsAsync = ref.watch(activityStatsProvider);

    if (user == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Journalisation d\'activité'),
          elevation: 0,
          backgroundColor: AppColors.primaryColor,
          foregroundColor: Colors.white,
        ),
        body: const Center(child: Text('Authentification requise')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Journalisation d\'activité'),
        elevation: 0,
        backgroundColor: AppColors.primaryColor,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          _buildStatsBar(countAsync, statsAsync),
          _buildFilterBar(),
          Expanded(
            child: logsAsync.when(
              data: (logs) {
                // Appliquer les filtres
                var filtered = logs;
                if (_selectedTypeFilter != null) {
                  filtered = filtered
                      .where((l) => l.type == _selectedTypeFilter)
                      .toList();
                }
                if (_selectedStatusFilter != null) {
                  filtered = filtered
                      .where((l) => l.status == _selectedStatusFilter)
                      .toList();
                }
                if (_searchQuery.isNotEmpty) {
                  filtered = filtered
                      .where(
                        (l) => l.description.toLowerCase().contains(
                          _searchQuery.toLowerCase(),
                        ),
                      )
                      .toList();
                }

                return filtered.isEmpty
                    ? _buildEmptyState()
                    : ListView.builder(
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          return _buildActivityCard(filtered[index], context);
                        },
                      );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, st) => Center(child: Text('Erreur: $error')),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsBar(
    AsyncValue<int> countAsync,
    AsyncValue<Map<String, int>> statsAsync,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      color: AppColors.primaryColor.withValues(alpha: 0.1),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          countAsync.when(
            data: (count) => _buildStatItem('Total', count.toString()),
            loading: () => _buildStatItem('Total', '...'),
            error: (error, stackTrace) => _buildStatItem('Total', '0'),
          ),
          statsAsync.when(
            data: (stats) {
              final successes = stats.values.fold(
                0,
                (sum, count) => sum + count,
              );
              return _buildStatItem('Journalisées', successes.toString());
            },
            loading: () => _buildStatItem('Journalisées', '...'),
            error: (error, stackTrace) => _buildStatItem('Journalisées', '0'),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: AppColors.primaryColor,
          ),
        ),
        const SizedBox(height: 4),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }

  Widget _buildFilterBar() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          SizedBox(
            width: 200,
            child: TextField(
              onChanged: (value) {
                setState(() => _searchQuery = value);
              },
              decoration: InputDecoration(
                hintText: 'Rechercher...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                isDense: true,
              ),
            ),
          ),
          const SizedBox(width: 8),
          _buildFilterChip(
            label: _selectedTypeFilter?.name ?? 'Type',
            icon: Icons.category,
            onTap: () => _showTypeFilterMenu(),
          ),
          const SizedBox(width: 8),
          _buildFilterChip(
            label: _selectedStatusFilter?.name ?? 'Statut',
            icon: Icons.check_circle,
            onTap: () => _showStatusFilterMenu(),
          ),
          if (_selectedTypeFilter != null ||
              _selectedStatusFilter != null ||
              _searchQuery.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: TextButton.icon(
                onPressed: () {
                  setState(() {
                    _selectedTypeFilter = null;
                    _selectedStatusFilter = null;
                    _searchQuery = '';
                  });
                },
                icon: const Icon(Icons.clear),
                label: const Text('Réinitialiser'),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: label,
      child: ActionChip(
        onPressed: onTap,
        avatar: Icon(icon, size: 18),
        label: Text(label),
      ),
    );
  }

  void _showTypeFilterMenu() {
    showMenu(
      context: context,
      position: RelativeRect.fromLTRB(0, 100, 0, 0),
      items: [
        ...ActivityType.values.map(
          (type) => PopupMenuItem(
            value: type,
            onTap: () {
              setState(
                () => _selectedTypeFilter = _selectedTypeFilter == type
                    ? null
                    : type,
              );
            },
            child: Text(type.name),
          ),
        ),
      ],
    );
  }

  void _showStatusFilterMenu() {
    showMenu(
      context: context,
      position: RelativeRect.fromLTRB(0, 100, 0, 0),
      items: ActivityStatus.values
          .map(
            (status) => PopupMenuItem(
              value: status,
              onTap: () {
                setState(
                  () => _selectedStatusFilter = _selectedStatusFilter == status
                      ? null
                      : status,
                );
              },
              child: Text(status.name),
            ),
          )
          .toList(),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.history, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'Aucune activité',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            'Votre historique d\'activité apparaîtra ici',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }

  Widget _buildActivityCard(ActivityLogModel activity, BuildContext context) {
    final timeAgo = _getTimeAgo(activity.timestamp);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: ListTile(
        leading: _buildActivityIcon(activity.type, activity.status),
        title: Text(activity.getTypeLabel()),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              activity.description,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            Text(
              timeAgo,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
            ),
          ],
        ),
        trailing: _buildStatusBadge(activity.status),
        onTap: () => _showActivityDetails(context, activity),
      ),
    );
  }

  Widget _buildActivityIcon(ActivityType type, ActivityStatus status) {
    IconData icon;
    Color color;

    switch (type) {
      case ActivityType.loginSuccess:
      case ActivityType.logoutSuccess:
        icon = Icons.login;
        color = Colors.green;
        break;
      case ActivityType.loginFailed:
        icon = Icons.warning;
        color = Colors.red;
        break;
      case ActivityType.transactionCreated:
      case ActivityType.transactionUpdated:
      case ActivityType.transactionDeleted:
        icon = Icons.receipt_long;
        color = Colors.blue;
        break;
      case ActivityType.recurringCreated:
      case ActivityType.recurringUpdated:
      case ActivityType.recurringDeleted:
        icon = Icons.repeat;
        color = Colors.purple;
        break;
      case ActivityType.ruleCreated:
      case ActivityType.ruleUpdated:
      case ActivityType.ruleDeleted:
        icon = Icons.rule;
        color = Colors.orange;
        break;
      case ActivityType.dataExported:
        icon = Icons.download;
        color = Colors.teal;
        break;
      default:
        icon = Icons.info;
        color = Colors.grey;
    }

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: color, size: 20),
    );
  }

  Widget _buildStatusBadge(ActivityStatus status) {
    Color color;
    switch (status) {
      case ActivityStatus.success:
        color = Colors.green;
        break;
      case ActivityStatus.failed:
        color = Colors.red;
        break;
      case ActivityStatus.pending:
        color = Colors.orange;
        break;
    }

    return Chip(
      label: Text(
        status.name.toUpperCase(),
        style: const TextStyle(color: Colors.white, fontSize: 10),
      ),
      backgroundColor: color,
      padding: EdgeInsets.zero,
    );
  }

  String _getTimeAgo(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inSeconds < 60) {
      return 'À l\'instant';
    } else if (difference.inMinutes < 60) {
      return 'Il y a ${difference.inMinutes}m';
    } else if (difference.inHours < 24) {
      return 'Il y a ${difference.inHours}h';
    } else if (difference.inDays < 7) {
      return 'Il y a ${difference.inDays}j';
    } else {
      return DateFormat('dd MMM', 'fr_FR').format(timestamp);
    }
  }

  void _showActivityDetails(BuildContext context, ActivityLogModel activity) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        builder: (context, scrollController) => ListView(
          controller: scrollController,
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              activity.getTypeLabel(),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            _detailRow(context, 'Type', activity.type.name),
            _detailRow(context, 'Statut', activity.getStatusLabel()),
            _detailRow(context, 'Description', activity.description),
            if (activity.changedField != null)
              _detailRow(context, 'Champ modifié', activity.changedField!),
            if (activity.oldValue != null)
              _detailRow(context, 'Ancienne valeur', activity.oldValue!),
            if (activity.newValue != null)
              _detailRow(context, 'Nouvelle valeur', activity.newValue!),
            if (activity.error != null)
              _detailRow(context, 'Erreur', activity.error!),
            if (activity.ipAddress != null)
              _detailRow(context, 'Adresse IP', activity.ipAddress!),
            if (activity.deviceInfo != null)
              _detailRow(context, 'Appareil', activity.deviceInfo!),
            _detailRow(
              context,
              'Date/Heure',
              DateFormat(
                'dd MMM yyyy HH:mm:ss',
                'fr_FR',
              ).format(activity.timestamp),
            ),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/models/transaction_rule_model.dart';
import '../../providers/transaction_rule_provider.dart';
import '../../providers/firebase_provider.dart';
import '../../../core/constants/app_colors.dart';

class TransactionRulesScreen extends ConsumerStatefulWidget {
  const TransactionRulesScreen({super.key});

  @override
  ConsumerState<TransactionRulesScreen> createState() =>
      _TransactionRulesScreenState();
}

class _TransactionRulesScreenState
    extends ConsumerState<TransactionRulesScreen> {
  late PageController _pageController;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final rulesAsync = ref.watch(allTransactionRulesProvider);

    if (user == null) {
      return Scaffold(body: Center(child: Text('Authentification requise')));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Régles de Transactions'),
        elevation: 0,
        backgroundColor: AppColors.primaryColor,
        foregroundColor: Colors.white,
      ),
      body: rulesAsync.when(
        data: (rules) {
          final activeRules = rules.where((r) => r.isActive).toList()
            ..sort((a, b) => b.priority.compareTo(a.priority));
          final inactiveRules = rules.where((r) => !r.isActive).toList()
            ..sort((a, b) => b.priority.compareTo(a.priority));

          return rules.isEmpty
              ? _buildEmptyState(context, user.uid)
              : PageView(
                  controller: _pageController,
                  onPageChanged: (page) {
                    setState(() => _currentPage = page);
                  },
                  children: [
                    _buildRulesSection(
                      context,
                      user.uid,
                      activeRules,
                      'Actives',
                    ),
                    _buildRulesSection(
                      context,
                      user.uid,
                      inactiveRules,
                      'Inactives',
                    ),
                  ],
                );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, st) => Center(child: Text('Erreur: $error')),
      ),
      bottomNavigationBar: rulesAsync.when(
        data: (rules) => rules.isEmpty
            ? null
            : BottomAppBar(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    TextButton.icon(
                      onPressed: _currentPage > 0
                          ? () => _pageController.previousPage(
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.easeInOut,
                            )
                          : null,
                      icon: const Icon(Icons.arrow_back),
                      label: const Text('Précédent'),
                    ),
                    Text('${_currentPage + 1}/2'),
                    TextButton.icon(
                      onPressed: _currentPage < 1
                          ? () => _pageController.nextPage(
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.easeInOut,
                            )
                          : null,
                      icon: const Icon(Icons.arrow_forward),
                      label: const Text('Suivant'),
                    ),
                  ],
                ),
              ),
        loading: () => null,
        error: (error, stackTrace) => null,
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'transaction_rules_fab',
        onPressed: () => _showRuleCreationDialog(context, user.uid),
        icon: const Icon(Icons.add),
        label: const Text('Nouvelle Règle'),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, String userId) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.rule, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text('Aucune règle', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(
            'Créez des règles pour automatiser\nvos transactions',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () => _showRuleCreationDialog(context, userId),
            icon: const Icon(Icons.add),
            label: const Text('Créer une règle'),
          ),
        ],
      ),
    );
  }

  Widget _buildRulesSection(
    BuildContext context,
    String userId,
    List<TransactionRuleModel> rules,
    String sectionTitle,
  ) {
    return CustomScrollView(
      slivers: [
        SliverAppBar(
          pinned: true,
          backgroundColor: AppColors.primaryColor,
          title: Text(
            '$sectionTitle (${rules.length})',
            style: const TextStyle(color: Colors.white),
          ),
          automaticallyImplyLeading: false,
        ),
        rules.isEmpty
            ? SliverFillRemaining(
                child: Center(child: Text('Aucune règle $sectionTitle')),
              )
            : SliverList(
                delegate: SliverChildBuilderDelegate((context, index) {
                  final rule = rules[index];
                  return _buildRuleCard(context, userId, rule);
                }, childCount: rules.length),
              ),
      ],
    );
  }

  Widget _buildRuleCard(
    BuildContext context,
    String userId,
    TransactionRuleModel rule,
  ) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: ListTile(
        leading: _buildRuleIcon(rule.action),
        title: Text(rule.name),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Condition: ${rule.condition.name} "${rule.conditionValue}"',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (rule.targetCategory != null)
              Text(
                'Catégorie: ${rule.targetCategory}',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: Colors.green),
              ),
            Text(
              'Exécutions: ${rule.executionCount ?? 0} | Priorité: ${rule.priority}',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
            ),
          ],
        ),
        trailing: PopupMenuButton(
          itemBuilder: (context) => [
            PopupMenuItem(
              child: const Text('Éditer'),
              onTap: () => _showRuleEditDialog(context, userId, rule),
            ),
            PopupMenuItem(
              child: Text(rule.isActive ? 'Désactiver' : 'Activer'),
              onTap: () => _toggleRuleStatus(userId, rule),
            ),
            PopupMenuItem(
              child: const Text('Supprimer'),
              onTap: () => _showDeleteConfirmation(context, userId, rule.id),
            ),
          ],
        ),
        onTap: () => _showRuleDetails(context, rule),
      ),
    );
  }

  Widget _buildRuleIcon(RuleAction action) {
    switch (action) {
      case RuleAction.autoCategorize:
        return const Icon(Icons.label, color: Colors.blue);
      case RuleAction.autoTag:
        return const Icon(Icons.tag, color: Colors.purple);
      case RuleAction.autoApprove:
        return const Icon(Icons.check_circle, color: Colors.green);
      case RuleAction.highlight:
        return const Icon(Icons.star, color: Colors.orange);
      case RuleAction.notify:
        return const Icon(Icons.notifications, color: Colors.red);
    }
  }

  void _showRuleDetails(BuildContext context, TransactionRuleModel rule) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        builder: (context, scrollController) => ListView(
          controller: scrollController,
          padding: const EdgeInsets.all(16),
          children: [
            Text(rule.name, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            _detailRow(context, 'Description', rule.description),
            _detailRow(context, 'Champ', rule.targetField),
            _detailRow(context, 'Condition', rule.condition.name),
            _detailRow(context, 'Valeur', rule.conditionValue),
            _detailRow(context, 'Action', rule.action.name),
            if (rule.targetCategory != null)
              _detailRow(context, 'Catégorie', rule.targetCategory!),
            if (rule.targetTags != null && rule.targetTags!.isNotEmpty)
              _detailRow(context, 'Tags', rule.targetTags!.join(', ')),
            _detailRow(context, 'Priorité', rule.priority.toString()),
            _detailRow(
              context,
              'Statut',
              rule.isActive ? 'Active' : 'Inactive',
            ),
            _detailRow(
              context,
              'Exécutions',
              (rule.executionCount ?? 0).toString(),
            ),
            if (rule.notes != null) _detailRow(context, 'Notes', rule.notes!),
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
            width: 100,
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

  void _showRuleCreationDialog(BuildContext context, String userId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Créer une règle'),
        content: const Text(
          'Fonctionnalité de création en développement.\n\n'
          'Vous pouvez éditer ou supprimer les règles existantes.',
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

  void _showRuleEditDialog(
    BuildContext context,
    String userId,
    TransactionRuleModel rule,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Éditer la règle'),
        content: const Text(
          'Fonctionnalité d\'édition en développement.\n\n'
          'Utilisez le menu pour désactiver ou supprimer.',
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

  void _toggleRuleStatus(String userId, TransactionRuleModel rule) {
    final notifier = ref.read(transactionRuleNotifierProvider(userId).notifier);
    notifier.toggleRuleStatus(rule.id, !rule.isActive);
  }

  void _showDeleteConfirmation(
    BuildContext context,
    String userId,
    String ruleId,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer la règle'),
        content: const Text('Êtes-vous sûr de vouloir supprimer cette règle?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () {
              final notifier = ref.read(
                transactionRuleNotifierProvider(userId).notifier,
              );
              notifier.deleteRule(ruleId);
              Navigator.pop(context);
            },
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }
}

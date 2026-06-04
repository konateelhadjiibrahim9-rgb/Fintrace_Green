import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:fin_trace/core/constants/app_colors.dart';
import 'package:fin_trace/core/utils/app_snackbar.dart';
import 'package:fin_trace/data/models/budget_model.dart';
import 'package:fin_trace/presentation/providers/budget_provider.dart';
import 'package:fin_trace/presentation/providers/firebase_auth_provider.dart';
import 'package:fin_trace/presentation/providers/currency_conversion_provider.dart';
import 'package:fin_trace/presentation/providers/user_preferences_provider.dart';

class BudgetScreen extends ConsumerStatefulWidget {
  const BudgetScreen({super.key});

  @override
  ConsumerState<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends ConsumerState<BudgetScreen> {
  late TextEditingController _limitController;
  String? _selectedCategory;

  final List<String> _expenseCategories = [
    'Nourriture',
    'Transport',
    'Divertissement',
    'Services',
    'Santé',
    'Shopping',
    'Autre',
  ];

  @override
  void initState() {
    super.initState();
    _limitController = TextEditingController();
  }

  @override
  void dispose() {
    _limitController.dispose();
    super.dispose();
  }

  void _showAddBudgetDialog(String userId) {
    _limitController.clear();
    _selectedCategory = null;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ajouter un Budget'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                value: _selectedCategory,
                decoration: InputDecoration(
                  labelText: 'Catégorie',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                items: _expenseCategories
                    .map(
                      (cat) => DropdownMenuItem(value: cat, child: Text(cat)),
                    )
                    .toList(),
                onChanged: (value) => setState(() => _selectedCategory = value),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _limitController,
                decoration: InputDecoration(
                  labelText: 'Montant limite (FCFA)',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                keyboardType: TextInputType.number,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (_selectedCategory == null || _limitController.text.isEmpty) {
                AppSnackbar.showError(
                  context,
                  'Veuillez remplir tous les champs',
                );
                return;
              }

              final budget = BudgetModel(
                id: const Uuid().v4(),
                userId: userId,
                category: _selectedCategory!,
                limitAmount: double.parse(_limitController.text),
                createdAt: DateTime.now(),
                updatedAt: DateTime.now(),
              );

              await ref
                  .read(budgetCreationProvider.notifier)
                  .createBudget(budget);
              if (mounted && context.mounted) {
                Navigator.pop(context);
                AppSnackbar.showSuccess(context, 'Budget créé');
              }
            },
            child: const Text('Créer'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(firebaseAuthProvider);

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: _buildModernAppBar(),
      body: authState.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, st) => Center(child: Text('Erreur: $error')),
        data: (user) {
          if (user == null) {
            return _buildNotConnectedState();
          }

          return ref
              .watch(budgetsWithProgressProvider(user.uid))
              .when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, st) => Center(child: Text('Erreur: $error')),
                data: (budgetsWithProgress) {
                  if (budgetsWithProgress.isEmpty) {
                    return _buildModernEmptyState(user.uid);
                  }

                  return CustomScrollView(
                    slivers: [
                      // Summary Card
                      SliverToBoxAdapter(
                        child: _buildBudgetSummaryCard(budgetsWithProgress),
                      ),

                      const SliverToBoxAdapter(child: SizedBox(height: 24)),

                      // Section Header
                      SliverToBoxAdapter(
                        child: _buildSectionHeader(budgetsWithProgress.length),
                      ),

                      const SliverToBoxAdapter(child: SizedBox(height: 16)),

                      // Budget List
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        sliver: SliverList(
                          delegate: SliverChildBuilderDelegate((
                            context,
                            index,
                          ) {
                            final bp = budgetsWithProgress[index];
                            return _buildModernBudgetCard(bp, user.uid);
                          }, childCount: budgetsWithProgress.length),
                        ),
                      ),

                      const SliverToBoxAdapter(child: SizedBox(height: 100)),
                    ],
                  );
                },
              );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'budget_fab',
        onPressed: () {
          final user = ref.read(firebaseAuthProvider).valueOrNull;
          if (user != null) {
            _showAddBudgetDialog(user.uid);
          }
        },
        icon: const Icon(Icons.add),
        label: const Text('Nouveau'),
        backgroundColor: AppColors.primaryColor,
        foregroundColor: Colors.white,
        elevation: 4,
      ),
    );
  }

  PreferredSizeWidget _buildModernAppBar() {
    return AppBar(
      elevation: 0,
      backgroundColor: Colors.transparent,
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primaryColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.account_balance_wallet,
              color: AppColors.primaryColor,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Budgets',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[800],
                ),
              ),
              Text(
                'Gérez vos limites',
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
            ],
          ),
        ],
      ),
      actions: [
        PopupMenuButton<String>(
          icon: Icon(Icons.more_vert, color: Colors.grey[600]),
          onSelected: (value) {
            final user = ref.read(firebaseAuthProvider).valueOrNull;
            if (user == null) return;

            switch (value) {
              case 'add_budget':
                _showAddBudgetDialog(user.uid);
                break;
              case 'refresh':
                ref.invalidate(budgetsWithProgressProvider(user.uid));
                break;
              case 'clear_all':
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Fonctionnalité bientôt disponible')),
                );
                break;
            }
          },
          itemBuilder: (context) => [
            PopupMenuItem(
              value: 'add_budget',
              child: Row(
                children: [
                  Icon(Icons.add),
                  SizedBox(width: 8),
                  Text('Ajouter un budget'),
                ],
              ),
            ),
            PopupMenuItem(
              value: 'refresh',
              child: Row(
                children: [
                  Icon(Icons.refresh),
                  SizedBox(width: 8),
                  Text('Actualiser'),
                ],
              ),
            ),
            PopupMenuItem(
              value: 'clear_all',
              child: Row(
                children: [
                  Icon(Icons.delete_outline, color: Colors.red),
                  SizedBox(width: 8),
                  Text('Tout effacer', style: TextStyle(color: Colors.red)),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildBudgetSummaryCard(List<BudgetWithProgress> budgets) {
    final totalBudget = budgets.fold<double>(
      0,
      (sum, bp) => sum + bp.budget.limitAmount,
    );
    final totalSpent = budgets.fold<double>(
      0,
      (sum, bp) => sum + bp.currentExpense,
    );
    final overBudgetCount = budgets.where((bp) => bp.isOverBudget).length;

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primaryColor,
            AppColors.primaryDark,
            Colors.purple[700]!,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryColor.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.pie_chart,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Vue d\'ensemble',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.white.withValues(alpha: 0.8),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              if (overBudgetCount > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: Colors.red.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.warning, color: Colors.red, size: 14),
                      const SizedBox(width: 6),
                      Text(
                        '$overBudgetCount dépassement${overBudgetCount > 1 ? 's' : ''}',
                        style: const TextStyle(
                          color: Colors.red,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _buildSummaryItem(
                  'Total budget',
                  '${totalBudget.toStringAsFixed(0)} FCFA',
                  Colors.white,
                ),
              ),
              Container(
                width: 1,
                height: 40,
                color: Colors.white.withValues(alpha: 0.2),
              ),
              Expanded(
                child: _buildSummaryItem(
                  'Dépensé',
                  '${totalSpent.toStringAsFixed(0)} FCFA',
                  totalSpent > totalBudget ? Colors.red[300]! : Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: (totalSpent / totalBudget).clamp(0, 1),
              minHeight: 8,
              backgroundColor: Colors.white.withValues(alpha: 0.2),
              valueColor: AlwaysStoppedAnimation<Color>(
                totalSpent > totalBudget ? Colors.red[300]! : Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryItem(String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.white.withValues(alpha: 0.7),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildSectionHeader(int count) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Mes Budgets',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey[800],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.primaryColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '$count budget${count > 1 ? 's' : ''}',
              style: TextStyle(
                color: AppColors.primaryColor,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotConnectedState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.orange.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              Icons.person_off_outlined,
              size: 48,
              color: Colors.orange[700],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Non connecté',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey[800],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Veuillez vous connecter pour\naccéder à vos budgets',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }

  Widget _buildModernEmptyState(String userId) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.blue[50]!, Colors.purple[50]!],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.white, width: 2),
            ),
            child: Icon(
              Icons.pie_chart_outline,
              size: 64,
              color: AppColors.primaryColor,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Aucun budget',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.grey[800],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Créez votre premier budget pour\nsuivre vos dépenses',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey[600]),
          ),
          const SizedBox(height: 32),
          ElevatedButton.icon(
            onPressed: () => _showAddBudgetDialog(userId),
            icon: const Icon(Icons.add),
            label: const Text('Créer un budget'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModernBudgetCard(BudgetWithProgress bp, String userId) {
    final amountConverter = ref.read(amountConverterProvider);
    final currency = ref.read(currencyProvider);
    final convertedLimit = amountConverter(bp.budget.limitAmount);
    final convertedExpense = amountConverter(bp.currentExpense);
    final percentage = bp.percentage.clamp(0, 100);

    // Couleur basée sur le pourcentage
    Color progressColor;
    if (bp.isOverBudget) {
      progressColor = Colors.red;
    } else if (percentage > 80) {
      progressColor = Colors.orange;
    } else if (percentage > 50) {
      progressColor = Colors.amber;
    } else {
      progressColor = AppColors.primaryColor;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: progressColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        _getCategoryIcon(bp.budget.category),
                        color: progressColor,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      bp.budget.category,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
                PopupMenuButton(
                  icon: Icon(Icons.more_vert, color: Colors.grey[400]),
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      child: Row(
                        children: [
                          Icon(Icons.edit, color: Colors.grey[600], size: 18),
                          const SizedBox(width: 8),
                          const Text('Modifier'),
                        ],
                      ),
                      onTap: () => _showEditBudgetDialog(bp.budget),
                    ),
                    PopupMenuItem(
                      child: Row(
                        children: [
                          const Icon(Icons.delete, color: Colors.red, size: 18),
                          const SizedBox(width: 8),
                          const Text(
                            'Supprimer',
                            style: TextStyle(color: Colors.red),
                          ),
                        ],
                      ),
                      onTap: () {
                        final authState = ref.read(firebaseAuthProvider);
                        authState.whenData((user) {
                          if (user != null) {
                            _deleteBudget(user.uid, bp.budget.id);
                          }
                        });
                      },
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${convertedExpense.toStringAsFixed(0)} / ${convertedLimit.toStringAsFixed(0)} $currency',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: progressColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${percentage.toStringAsFixed(0)}%',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: progressColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: (bp.percentage / 100).clamp(0, 1),
                minHeight: 8,
                backgroundColor: Colors.grey[200],
                valueColor: AlwaysStoppedAnimation<Color>(progressColor),
              ),
            ),
            if (bp.isOverBudget)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: Colors.red.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.warning, color: Colors.red[700], size: 16),
                      const SizedBox(width: 8),
                      Text(
                        'Dépassement: ${(convertedExpense - convertedLimit).toStringAsFixed(0)} $currency',
                        style: TextStyle(
                          color: Colors.red[700],
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  IconData _getCategoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'nourriture':
        return Icons.restaurant;
      case 'transport':
        return Icons.directions_car;
      case 'divertissement':
        return Icons.movie;
      case 'services':
        return Icons.build;
      case 'santé':
        return Icons.local_hospital;
      case 'shopping':
        return Icons.shopping_bag;
      default:
        return Icons.category;
    }
  }

  void _showEditBudgetDialog(BudgetModel budget) {
    _limitController.text = budget.limitAmount.toString();
    _selectedCategory = budget.category;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Modifier le Budget'),
        content: TextField(
          controller: _limitController,
          decoration: InputDecoration(
            labelText: 'Montant limite (FCFA)',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          ),
          keyboardType: TextInputType.number,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () async {
              final updated = budget.copyWith(
                limitAmount: double.parse(_limitController.text),
                updatedAt: DateTime.now(),
              );
              await ref
                  .read(budgetCreationProvider.notifier)
                  .updateBudget(updated);
              if (mounted && context.mounted) {
                Navigator.pop(context);
                AppSnackbar.showSuccess(context, 'Budget mis à jour');
              }
            },
            child: const Text('Mettre à jour'),
          ),
        ],
      ),
    );
  }

  void _deleteBudget(String userId, String budgetId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer le budget?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () async {
              await ref
                  .read(budgetCreationProvider.notifier)
                  .deleteBudget(userId, budgetId);
              if (mounted && context.mounted) {
                Navigator.pop(context);
                AppSnackbar.showSuccess(context, 'Budget supprimé');
              }
            },
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }
}

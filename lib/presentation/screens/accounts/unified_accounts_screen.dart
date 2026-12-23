import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_trace/core/constants/app_colors.dart';
import 'package:fin_trace/data/models/account_model.dart';
import 'package:fin_trace/data/models/mobile_money_account.dart';
import 'package:fin_trace/presentation/providers/account_provider.dart';
import 'package:fin_trace/presentation/providers/mobile_money_provider.dart';
import 'package:fin_trace/presentation/providers/firebase_auth_provider.dart';
import 'package:fin_trace/presentation/screens/accounts/add_account_screen.dart';
import 'package:fin_trace/presentation/screens/mobile_money/mobile_money_connection_screen.dart';
import 'package:fin_trace/presentation/screens/mobile_money/mobile_money_transactions_screen.dart';
import 'package:intl/intl.dart';

/// Écran unifié pour la gestion de tous les types de comptes
class UnifiedAccountsScreen extends ConsumerStatefulWidget {
  const UnifiedAccountsScreen({super.key});

  @override
  ConsumerState<UnifiedAccountsScreen> createState() =>
      _UnifiedAccountsScreenState();
}

class _UnifiedAccountsScreenState extends ConsumerState<UnifiedAccountsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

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
    final authState = ref.watch(firebaseAuthProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Comptes'),
        centerTitle: true,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Classiques', icon: Icon(Icons.account_balance)),
            Tab(text: 'Mobile Money', icon: Icon(Icons.phone_android)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () {
              showSearch(context: context, delegate: AccountSearchDelegate());
            },
          ),
        ],
      ),
      body: authState.when(
        data: (user) {
          if (user == null) return const Center(child: Text('Non connecté'));

          return TabBarView(
            controller: _tabController,
            children: [
              _buildClassicAccounts(user.uid),
              _buildMobileMoneyAccounts(user.uid),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(child: Text('Erreur: $error')),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddAccountDialog(),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildClassicAccounts(String userId) {
    final accountsAsync = ref.watch(accountsProvider(userId));

    return accountsAsync.when(
      data: (accounts) {
        if (accounts.isEmpty) {
          return _buildEmptyState(
            'Aucun compte classique',
            'Ajoutez votre premier compte bancaire',
            Icons.account_balance,
            () => Navigator.of(context).push(
              MaterialPageRoute(builder: (context) => const AddAccountScreen()),
            ),
          );
        }

        double totalBalance = accounts
            .where((a) => a.isDefault)
            .fold(0.0, (sum, account) => sum + account.currentBalance);

        return Column(
          children: [
            // Total balance card
            Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.primaryColor, AppColors.primaryDark],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Solde disponible (comptes classiques)',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.white.withValues(alpha: 0.8),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        NumberFormat.currency(
                          locale: 'fr_FR',
                          symbol: 'FCFA',
                        ).format(totalBalance),
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(
                              color: AppColors.white,
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                    ],
                  ),
                  const Icon(
                    Icons.account_balance_wallet,
                    color: AppColors.white,
                    size: 40,
                  ),
                ],
              ),
            ),
            // Accounts list
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: accounts.length,
                itemBuilder: (context, index) {
                  final account = accounts[index];
                  return _buildClassicAccountCard(account);
                },
              ),
            ),
          ],
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => Center(child: Text('Erreur: $error')),
    );
  }

  Widget _buildMobileMoneyAccounts(String userId) {
    final accountsAsync = ref.watch(mobileMoneyAccountsProvider(userId));

    return accountsAsync.when(
      data: (accounts) {
        if (accounts.isEmpty) {
          return _buildEmptyState(
            'Aucun compte Mobile Money',
            'Connectez votre premier compte Mobile Money',
            Icons.phone_android,
            () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => const MobileMoneyConnectionScreen(),
              ),
            ),
          );
        }

        double totalBalance = accounts.fold(
          0.0,
          (sum, account) => sum + account.currentBalance,
        );

        return Column(
          children: [
            // Total balance card
            Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.orange, Colors.deepOrange],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Solde disponible (Mobile Money)',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.white.withValues(alpha: 0.8),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        NumberFormat.currency(
                          locale: 'fr_FR',
                          symbol: 'FCFA',
                        ).format(totalBalance),
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(
                              color: AppColors.white,
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                    ],
                  ),
                  const Icon(
                    Icons.phone_android,
                    color: AppColors.white,
                    size: 40,
                  ),
                ],
              ),
            ),
            // Mobile Money accounts list
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: accounts.length,
                itemBuilder: (context, index) {
                  final account = accounts[index];
                  return _buildMobileMoneyAccountCard(account);
                },
              ),
            ),
          ],
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => Center(child: Text('Erreur: $error')),
    );
  }

  Widget _buildClassicAccountCard(AccountModel account) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Color(
            int.parse(account.color.replaceFirst('#', '0xFF')),
          ),
          child: Text(account.icon, style: const TextStyle(fontSize: 20)),
        ),
        title: Text(account.name),
        subtitle: Text(
          account.bankName ?? 'Banque',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  NumberFormat.currency(
                    locale: 'fr_FR',
                    symbol: 'FCFA',
                  ).format(account.currentBalance),
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: account.currentBalance >= 0
                        ? Colors.green
                        : Colors.red,
                  ),
                ),
                if (account.isDefault)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryColor.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'Par défaut',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.primaryColor,
                        fontSize: 10,
                      ),
                    ),
                  ),
              ],
            ),
            PopupMenuButton<String>(
              onSelected: (value) =>
                  _handleClassicAccountAction(value, account),
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'view_transactions',
                  child: Row(
                    children: [
                      Icon(Icons.receipt_long),
                      SizedBox(width: 8),
                      Text('Voir transactions'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      Icon(Icons.edit),
                      SizedBox(width: 8),
                      Text('Modifier'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'set_default',
                  child: Row(
                    children: [
                      Icon(Icons.star),
                      SizedBox(width: 8),
                      Text('Définir par défaut'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete),
                      SizedBox(width: 8),
                      Text('Supprimer'),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
        onTap: () => _handleClassicAccountAction('view_transactions', account),
      ),
    );
  }

  Widget _buildMobileMoneyAccountCard(MobileMoneyAccount account) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Color(
            int.parse(account.color.replaceFirst('#', '0xFF')),
          ),
          child: Text(account.icon, style: const TextStyle(fontSize: 20)),
        ),
        title: Text(account.accountName),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              account.provider.name,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            Row(
              children: [
                Icon(
                  account.isActive ? Icons.sync : Icons.sync_problem,
                  size: 12,
                  color: account.isActive ? Colors.green : Colors.orange,
                ),
                const SizedBox(width: 4),
                Text(
                  account.isActive ? 'Actif' : 'Hors ligne',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: account.isActive ? Colors.green : Colors.orange,
                  ),
                ),
                if (account.isDefault) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.orange.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Par défaut',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.orange,
                        fontSize: 8,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  NumberFormat.currency(
                    locale: 'fr_FR',
                    symbol: 'FCFA',
                  ).format(account.currentBalance),
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: account.currentBalance >= 0
                        ? Colors.green
                        : Colors.red,
                  ),
                ),
                if (account.lastSyncDate != null)
                  Text(
                    'Sync: ${DateFormat('HH:mm').format(account.lastSyncDate!)}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.grey,
                      fontSize: 10,
                    ),
                  ),
              ],
            ),
            PopupMenuButton<String>(
              onSelected: (value) =>
                  _handleMobileMoneyAccountAction(value, account),
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'view_transactions',
                  child: Row(
                    children: [
                      Icon(Icons.receipt_long),
                      SizedBox(width: 8),
                      Text('Voir transactions'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'sync',
                  child: Row(
                    children: [
                      Icon(Icons.sync),
                      SizedBox(width: 8),
                      Text('Synchroniser'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      Icon(Icons.edit),
                      SizedBox(width: 8),
                      Text('Modifier'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'set_default',
                  child: Row(
                    children: [
                      Icon(Icons.star),
                      SizedBox(width: 8),
                      Text('Définir par défaut'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete),
                      SizedBox(width: 8),
                      Text('Supprimer'),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
        onTap: () =>
            _handleMobileMoneyAccountAction('view_transactions', account),
      ),
    );
  }

  Widget _buildEmptyState(
    String title,
    String subtitle,
    IconData icon,
    VoidCallback onAction,
  ) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(color: Colors.grey),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: Colors.grey),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: onAction,
              icon: const Icon(Icons.add),
              label: const Text('Ajouter'),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddAccountDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ajouter un compte'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.account_balance),
              title: const Text('Compte bancaire'),
              subtitle: const Text('Compte classique, épargne, etc.'),
              onTap: () {
                Navigator.of(context).pop();
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const AddAccountScreen(),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.phone_android),
              title: const Text('Mobile Money'),
              subtitle: const Text(
                'Orange Money, Wave, MTN Mobile Money, etc.',
              ),
              onTap: () {
                Navigator.of(context).pop();
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const MobileMoneyConnectionScreen(),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _handleClassicAccountAction(String action, AccountModel account) {
    switch (action) {
      case 'view_transactions':
        // Navigation vers les transactions du compte
        break;
      case 'edit':
        // Navigation vers l'édition du compte
        break;
      case 'set_default':
        // Définir comme compte par défaut
        break;
      case 'delete':
        // Supprimer le compte
        break;
    }
  }

  void _handleMobileMoneyAccountAction(
    String action,
    MobileMoneyAccount account,
  ) {
    switch (action) {
      case 'view_transactions':
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) =>
                MobileMoneyTransactionsScreen(userId: account.userId),
          ),
        );
        break;
      case 'sync':
        // Synchroniser le compte
        break;
      case 'edit':
        // Modifier le compte (nom, couleur, icône)
        break;
      case 'set_default':
        // Définir comme compte par défaut
        break;
      case 'delete':
        // Supprimer le compte
        break;
    }
  }
}

class AccountSearchDelegate extends SearchDelegate<String> {
  @override
  List<Widget> buildActions(BuildContext context) {
    return [
      IconButton(icon: const Icon(Icons.clear), onPressed: () => query = ''),
    ];
  }

  @override
  Widget buildLeading(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back),
      onPressed: () => close(context, ''),
    );
  }

  @override
  Widget buildResults(BuildContext context) {
    // Implémenter la recherche de comptes
    return Container();
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    // Implémenter les suggestions de recherche
    return Container();
  }
}

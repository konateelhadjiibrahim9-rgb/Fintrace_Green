import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:fin_trace/core/constants/app_colors.dart';
import 'package:fin_trace/data/models/account_model.dart';
import 'package:fin_trace/presentation/providers/account_provider.dart';
import 'package:fin_trace/presentation/providers/firebase_auth_provider.dart';
import 'package:intl/intl.dart';

enum _AccountsSortOption {
  defaultOrder,
  nameAscending,
  nameDescending,
  typeAscending,
  typeDescending,
}

class AccountsScreen extends ConsumerStatefulWidget {
  const AccountsScreen({super.key});

  @override
  ConsumerState<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends ConsumerState<AccountsScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  _AccountsSortOption _sortOption = _AccountsSortOption.defaultOrder;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutCubic),
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(firebaseAuthProvider);

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: _buildModernAppBar(),
      body: authState.when(
        data: (user) {
          if (user == null) return _buildNotConnectedState();

          final accountsAsyncValue = ref.watch(accountsProvider(user.uid));

          return accountsAsyncValue.when(
            data: (accounts) {
              if (accounts.isEmpty) {
                return _buildModernEmptyState(context);
              }

              double totalBalance = 0;
              for (var account in accounts) {
                totalBalance += account.currentBalance;
              }
              final displayedAccounts = _sortAccounts(accounts);

              return CustomScrollView(
                slivers: [
                  // Total Balance Card
                  SliverToBoxAdapter(
                    child: AnimatedBuilder(
                      animation: _fadeAnimation,
                      builder: (context, child) {
                        return Opacity(
                          opacity: _fadeAnimation.value,
                          child: Transform.translate(
                            offset: Offset(0, 30 * (1 - _fadeAnimation.value)),
                            child: _buildModernTotalBalanceCard(totalBalance),
                          ),
                        );
                      },
                    ),
                  ),

                  const SliverToBoxAdapter(child: SizedBox(height: 24)),

                  // Section Header
                  SliverToBoxAdapter(
                    child: _buildSectionHeader('Mes Comptes', accounts.length),
                  ),

                  const SliverToBoxAdapter(child: SizedBox(height: 16)),

                  // Accounts List
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final account = displayedAccounts[index];
                        return AnimatedBuilder(
                          animation: _fadeAnimation,
                          builder: (context, child) {
                            return Opacity(
                              opacity: _fadeAnimation.value,
                              child: Transform.translate(
                                offset: Offset(
                                  0,
                                  20 *
                                      (1 - _fadeAnimation.value) *
                                      (index + 1) /
                                      displayedAccounts.length,
                                ),
                                child: _buildModernAccountCard(
                                  account,
                                  user.uid,
                                ),
                              ),
                            );
                          },
                        );
                      }, childCount: displayedAccounts.length),
                    ),
                  ),

                  const SliverToBoxAdapter(child: SizedBox(height: 100)),
                ],
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, stack) => Center(child: Text('Erreur: $error')),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(child: Text('Erreur: $error')),
      ),
      floatingActionButton: _buildModernFAB(),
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
                'Mes Comptes',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[800],
                ),
              ),
              Text(
                'Gérez vos finances',
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
            ],
          ),
        ],
      ),
      actions: [
        PopupMenuButton<String>(
          icon: Icon(Icons.more_vert, color: Colors.grey[600]),
          tooltip: 'Actions et tri des comptes',
          onSelected: (value) {
            switch (value) {
              case 'add_account':
                context.push('/accounts/add');
                break;
              case 'refresh':
                final user = ref.read(firebaseAuthProvider).valueOrNull;
                if (user != null) {
                  ref.invalidate(accountsProvider(user.uid));
                }
                break;
              case 'sort_default':
                setState(() => _sortOption = _AccountsSortOption.defaultOrder);
                break;
              case 'sort_name_ascending':
                setState(() => _sortOption = _AccountsSortOption.nameAscending);
                break;
              case 'sort_name_descending':
                setState(
                  () => _sortOption = _AccountsSortOption.nameDescending,
                );
                break;
              case 'sort_type_ascending':
                setState(() => _sortOption = _AccountsSortOption.typeAscending);
                break;
              case 'sort_type_descending':
                setState(
                  () => _sortOption = _AccountsSortOption.typeDescending,
                );
                break;
            }
          },
          itemBuilder: (context) => [
            PopupMenuItem(
              value: 'add_account',
              child: Row(
                children: [
                  Icon(Icons.add),
                  SizedBox(width: 8),
                  Text('Ajouter un compte'),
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
            const PopupMenuItem<String>(
              enabled: false,
              child: Text('Trier par'),
            ),
            _sortMenuItem(
              'sort_default',
              'Ordre initial',
              _AccountsSortOption.defaultOrder,
            ),
            _sortMenuItem(
              'sort_name_ascending',
              'Nom (A → Z)',
              _AccountsSortOption.nameAscending,
            ),
            _sortMenuItem(
              'sort_name_descending',
              'Nom (Z → A)',
              _AccountsSortOption.nameDescending,
            ),
            _sortMenuItem(
              'sort_type_ascending',
              'Type (A → Z)',
              _AccountsSortOption.typeAscending,
            ),
            _sortMenuItem(
              'sort_type_descending',
              'Type (Z → A)',
              _AccountsSortOption.typeDescending,
            ),
          ],
        ),
      ],
    );
  }

  CheckedPopupMenuItem<String> _sortMenuItem(
    String value,
    String label,
    _AccountsSortOption option,
  ) {
    return CheckedPopupMenuItem<String>(
      value: value,
      checked: _sortOption == option,
      child: Text(label),
    );
  }

  List<AccountModel> _sortAccounts(List<AccountModel> accounts) {
    final sorted = List<AccountModel>.of(accounts);
    if (_sortOption == _AccountsSortOption.defaultOrder) return sorted;

    sorted.sort((a, b) {
      final comparison = switch (_sortOption) {
        _AccountsSortOption.defaultOrder => 0,
        _AccountsSortOption.nameAscending ||
        _AccountsSortOption.nameDescending =>
          a.name.trim().toLowerCase().compareTo(b.name.trim().toLowerCase()),
        _AccountsSortOption.typeAscending ||
        _AccountsSortOption.typeDescending => _accountTypeLabel(
          a.type,
        ).toLowerCase().compareTo(_accountTypeLabel(b.type).toLowerCase()),
      };
      final descending =
          _sortOption == _AccountsSortOption.nameDescending ||
          _sortOption == _AccountsSortOption.typeDescending;

      // AccountModel normalizes missing names and types; ID keeps equal values stable.
      if (comparison == 0) return a.id.compareTo(b.id);
      return descending ? -comparison : comparison;
    });
    return sorted;
  }

  String _accountTypeLabel(String type) {
    switch (type.trim().toUpperCase()) {
      case 'CHECKING':
        return 'Compte courant';
      case 'SAVINGS':
        return 'Épargne';
      case 'INVESTMENT':
        return 'Investissement';
      case 'CASH':
        return 'Espèces';
      default:
        return type.trim();
    }
  }

  Widget _buildModernTotalBalanceCard(double totalBalance) {
    final currencyFormat = NumberFormat.currency(
      locale: 'fr_FR',
      symbol: 'FCFA',
      decimalDigits: 0,
    );

    return Container(
      margin: const EdgeInsets.all(16),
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
      child: Padding(
        padding: const EdgeInsets.all(24),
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
                        Icons.account_balance,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'Solde disponible',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.white.withValues(alpha: 0.8),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    DateFormat('d MMM').format(DateTime.now()),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              currencyFormat.format(totalBalance),
              style: const TextStyle(
                fontSize: 36,
                fontWeight: FontWeight.bold,
                color: Colors.white,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.trending_up, color: Colors.green[300], size: 16),
                  const SizedBox(width: 6),
                  Text(
                    'Actif',
                    style: TextStyle(
                      color: Colors.green[300],
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, int count) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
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
              '$count compte${count > 1 ? 's' : ''}',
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

  Widget _buildModernAccountCard(AccountModel account, String userId) {
    final currencyFormat = NumberFormat.currency(
      locale: 'fr_FR',
      symbol: 'FCFA',
      decimalDigits: 0,
    );

    Color accountColor;
    try {
      accountColor = Color(int.parse(account.color.replaceFirst('#', '0xff')));
    } catch (e) {
      accountColor = AppColors.primaryColor;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _showAccountDetails(context, account, userId),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Icon Container
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        accountColor.withValues(alpha: 0.2),
                        accountColor.withValues(alpha: 0.1),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Center(
                    child: Text(
                      account.icon,
                      style: const TextStyle(fontSize: 28),
                    ),
                  ),
                ),
                const SizedBox(width: 16),

                // Account Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        account.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _accountTypeLabel(account.type),
                        style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        currencyFormat.format(account.currentBalance),
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: accountColor,
                        ),
                      ),
                    ],
                  ),
                ),

                // Default Badge & Arrow
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (account.isDefault)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.green.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: Colors.green.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.check_circle,
                              color: Colors.green[600],
                              size: 12,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Défaut',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.green[600],
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 12),
                    Icon(
                      Icons.chevron_right,
                      color: Colors.grey[400],
                      size: 24,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildModernEmptyState(BuildContext context) {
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
              Icons.account_balance_wallet_outlined,
              size: 64,
              color: AppColors.primaryColor,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Aucun compte',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: Colors.grey[800],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Créez votre premier compte pour\ncommencer à gérer vos finances',
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: Colors.grey[600]),
          ),
          const SizedBox(height: 32),
          ElevatedButton.icon(
            onPressed: () => _showAddAccountDialog(context),
            icon: const Icon(Icons.add),
            label: const Text('Créer un compte'),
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
            'Veuillez vous connecter pour\naccéder à vos comptes',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }

  Widget _buildModernFAB() {
    return FloatingActionButton.extended(
      heroTag: 'accounts_fab',
      onPressed: () => _showAddAccountDialog(context),
      icon: const Icon(Icons.add),
      label: const Text('Nouveau'),
      backgroundColor: AppColors.primaryColor,
      foregroundColor: Colors.white,
      elevation: 4,
    );
  }

  void _showAddAccountDialog(BuildContext context) {
    final authState = ref.read(firebaseAuthProvider);
    authState.whenData((user) {
      if (user != null) {
        showDialog(
          context: context,
          builder: (context) => _AddAccountDialog(
            userId: user.uid,
            onAccountCreated: (account) {
              ref.read(accountNotifierProvider.notifier).createAccount(account);
              Navigator.pop(context);
            },
          ),
        );
      }
    });
  }

  void _showAccountDetails(
    BuildContext context,
    AccountModel account,
    String userId,
  ) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(account.name, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            Text('Type: ${_accountTypeLabel(account.type)}'),
            Text('Devise: ${account.currency}'),
            if (account.bankName != null) Text('Banque: ${account.bankName}'),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton.icon(
                  onPressed: () {
                    if (!account.isDefault) {
                      ref
                          .read(accountNotifierProvider.notifier)
                          .setDefaultAccount(userId, account.id);
                    }
                    Navigator.pop(context);
                  },
                  icon: const Icon(Icons.check),
                  label: const Text('Par défaut'),
                ),
                ElevatedButton.icon(
                  onPressed: () {
                    ref
                        .read(accountNotifierProvider.notifier)
                        .deleteAccount(userId, account.id);
                    Navigator.pop(context);
                  },
                  icon: const Icon(Icons.delete),
                  label: const Text('Supprimer'),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AddAccountDialog extends StatefulWidget {
  final String userId;
  final Function(AccountModel) onAccountCreated;

  const _AddAccountDialog({
    required this.userId,
    required this.onAccountCreated,
  });

  @override
  State<_AddAccountDialog> createState() => _AddAccountDialogState();
}

class _AddAccountDialogState extends State<_AddAccountDialog> {
  late TextEditingController _nameController;
  late TextEditingController _initialBalanceController;
  String _selectedType = 'CHECKING';
  final String _selectedCurrency = 'XOF';

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _initialBalanceController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _initialBalanceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Nouveau compte'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                hintText: 'Nom du compte',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _selectedType,
              decoration: const InputDecoration(
                labelText: 'Type',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(
                  value: 'CHECKING',
                  child: Text('Compte courant'),
                ),
                DropdownMenuItem(value: 'SAVINGS', child: Text('Épargne')),
                DropdownMenuItem(
                  value: 'INVESTMENT',
                  child: Text('Investissement'),
                ),
              ],
              onChanged: (value) {
                setState(() => _selectedType = value ?? 'CHECKING');
              },
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _initialBalanceController,
              decoration: const InputDecoration(
                hintText: 'Solde initial',
                border: OutlineInputBorder(),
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
          onPressed: () {
            final account = AccountModel(
              id: DateTime.now().millisecondsSinceEpoch.toString(),
              userId: widget.userId,
              name: _nameController.text,
              type: _selectedType,
              initialBalance:
                  double.tryParse(_initialBalanceController.text) ?? 0,
              currentBalance:
                  double.tryParse(_initialBalanceController.text) ?? 0,
              currency: _selectedCurrency,
              isDefault: true,
              color: '#1F77F2',
              icon: '💰',
              createdAt: DateTime.now(),
              updatedAt: DateTime.now(),
            );
            widget.onAccountCreated(account);
          },
          child: const Text('Créer'),
        ),
      ],
    );
  }
}

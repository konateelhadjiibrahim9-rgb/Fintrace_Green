import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:fin_trace/core/constants/app_colors.dart';
import 'package:fin_trace/core/utils/app_snackbar.dart';
import 'package:fin_trace/core/utils/app_logger.dart';
import 'package:fin_trace/presentation/providers/firebase_auth_provider.dart';
import 'package:fin_trace/presentation/providers/transaction_provider.dart';
import 'package:fin_trace/presentation/providers/unified_transaction_provider.dart';
import 'package:fin_trace/presentation/providers/currency_conversion_provider.dart';
import 'package:fin_trace/presentation/providers/user_preferences_provider.dart';
import 'package:fin_trace/presentation/providers/account_provider.dart';
import 'package:fin_trace/presentation/providers/subscription_provider.dart'
    as sub;
import 'package:fin_trace/presentation/screens/transactions/add_transaction_screen.dart';
import 'package:fin_trace/presentation/screens/transactions/transactions_screen.dart';
import 'package:fin_trace/presentation/screens/budget/budget_screen.dart';
import 'package:fin_trace/presentation/screens/profile/profile_screen_v3.dart';
import 'package:fin_trace/presentation/screens/premium/premium_screen.dart';
import 'package:fin_trace/data/models/transaction_model.dart';
import 'package:fin_trace/data/services/transaction_account_migration_service.dart';
import 'package:fin_trace/data/models/mobile_money_provider.dart';
import 'package:fin_trace/presentation/providers/mobile_money_provider.dart';
import 'package:fin_trace/presentation/screens/analytics/ai_analytics_screen.dart';
import 'package:intl/intl.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with TickerProviderStateMixin {
  int _selectedIndex = 0;
  ProviderSubscription<AsyncValue<dynamic>>? _authSub;
  bool _migrationTriggered = false;
  late AnimationController _fabController;
  late AnimationController _cardController;
  late Animation<double> _fabAnimation;
  late Animation<double> _cardAnimation;

  @override
  void initState() {
    super.initState();

    // Initialiser les contrôleurs d'animation
    _fabController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _cardController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _fabAnimation = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(parent: _fabController, curve: Curves.easeInOut));
    _cardAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _cardController, curve: Curves.easeOutCubic),
    );

    // Démarrer les animations
    _fabController.forward();
    _cardController.forward();

    // Déclencher la migration après le premier build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _setupAuthListener();
      _updateSelectedIndexFromRoute();
    });
  }

  void _updateSelectedIndexFromRoute() {
    final currentPath = GoRouterState.of(context).uri.path;
    final routes = ['/home', '/home/transactions', '/home/budget', '/home/analytics', '/home/profile'];
    final index = routes.indexOf(currentPath);
    if (index != -1 && index != _selectedIndex) {
      setState(() {
        _selectedIndex = index;
      });
    }
  }

  void _setupAuthListener() {
    _authSub = ref.listenManual(firebaseAuthProvider, (previous, next) async {
      final user = next.maybeWhen(data: (u) => u, orElse: () => null);
      if (user == null) return;
      if (_migrationTriggered) return;
      _migrationTriggered = true;

      try {
        final service = TransactionAccountMigrationService();
        final didRun = await service.migrateMissingAccountId(userId: user.uid);
        if (didRun) {
          ref.read(transactionRefreshProvider.notifier).refresh();
        }
      } catch (e) {
        // Pas bloquant: on évite de casser l'accès à l'app.
      }
    });
  }

  @override
  void dispose() {
    _authSub?.close();
    _fabController.dispose();
    _cardController.dispose();
    super.dispose();
  }

  void _handleLogout() async {
    try {
      await ref.read(firebaseAuthProvider.notifier).logout();
      if (mounted) {
        context.go('/login');
      }
    } catch (e) {
      if (mounted) {
        AppSnackbar.showError(context, 'Erreur lors de la déconnexion');
      }
    }
  }

  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Déconnexion'),
        content: const Text('Êtes-vous sûr de vouloir vous déconnecter?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _handleLogout();
            },
            child: const Text(
              'Déconnexion',
              style: TextStyle(color: AppColors.errorColor),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.grey50,
      appBar: _buildModernAppBar(),
      body: _buildCurrentTab(),
      floatingActionButton: _buildContextualFAB(),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      bottomNavigationBar: _buildModernBottomNav(),
    );
  }

  Widget _buildCurrentTab() {
    switch (_selectedIndex) {
      case 0:
        return _buildModernDashboardTab();
      case 1:
        return const TransactionsScreen();
      case 2:
        return const BudgetScreen();
      case 3:
        return const AIAnalyticsScreen();
      case 4:
        return const ProfileScreenV3();
      default:
        return _buildModernDashboardTab();
    }
  }

  PreferredSizeWidget _buildModernAppBar() {
    return AppBar(
      elevation: 0,
      backgroundColor: AppColors.white,
      surfaceTintColor: Colors.transparent,
      title: Row(
        children: [
          Image.asset(
            'assets/images/logo.png',
            height: 40,
            fit: BoxFit.contain,
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'FinTrace',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryColor,
                ),
              ),
              Text(
                'Finance durable',
                style: TextStyle(fontSize: 12, color: AppColors.grey500),
              ),
            ],
          ),
        ],
      ),
      actions: [
        Consumer(
          builder: (context, ref, child) {
            final isPremium = ref.watch(sub.isPremiumUserProvider);
            return IconButton(
              onPressed: () {
                if (!isPremium) {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => const PremiumScreen(),
                    ),
                  );
                }
              },
              icon: Icon(
                isPremium ? Icons.diamond : Icons.diamond_outlined,
                color: isPremium ? AppColors.accentColor : AppColors.grey400,
              ),
              tooltip: isPremium ? 'Premium' : 'Devenir Premium',
            );
          },
        ),
        PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert, color: AppColors.grey500),
          onSelected: (value) {
            switch (value) {
              case 'logout':
                _showLogoutDialog();
                break;
              case 'settings':
                context.push('/settings/advanced');
                break;
            }
          },
          itemBuilder: (context) => [
            const PopupMenuItem(
              value: 'settings',
              child: Row(
                children: [
                  Icon(Icons.settings),
                  SizedBox(width: 8),
                  Text('Paramètres'),
                ],
              ),
            ),
            const PopupMenuItem(
              value: 'logout',
              child: Row(
                children: [
                  Icon(Icons.logout, color: Colors.red),
                  SizedBox(width: 8),
                  Text('Déconnexion', style: TextStyle(color: Colors.red)),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildModernDashboardTab() {
    final transactionsAsync = ref.watch(recentTransactionsProvider);
    final amountConverter = ref.watch(amountConverterProvider);
    final currency = ref.watch(currencyProvider);

    final authState = ref.watch(firebaseAuthProvider);
    final userId = authState.maybeWhen(
      data: (user) => user?.uid,
      orElse: () => null,
    );

    // Utiliser le solde unifié qui inclut bancaires + Mobile Money
    final balanceAsync = userId != null
        ? ref.watch(unifiedTotalBalanceProvider(userId))
        : const AsyncValue<double>.data(0.0);

    return CustomScrollView(
      slivers: [
        // Header avec animation
        SliverToBoxAdapter(
          child: AnimatedBuilder(
            animation: _cardAnimation,
            builder: (context, child) {
              return Transform.translate(
                offset: Offset(0, 50 * (1 - _cardAnimation.value)),
                child: Opacity(
                  opacity: _cardAnimation.value,
                  child: _buildWelcomeHeader(),
                ),
              );
            },
          ),
        ),

        // Carte de solde principale
        SliverToBoxAdapter(
          child: AnimatedBuilder(
            animation: _cardAnimation,
            builder: (context, child) {
              return Transform.scale(
                scale: 0.9 + (0.1 * _cardAnimation.value),
                child: Opacity(
                  opacity: _cardAnimation.value,
                  child: _buildModernBalanceCard(
                    balanceAsync,
                    transactionsAsync,
                    amountConverter,
                    currency,
                  ),
                ),
              );
            },
          ),
        ),

        const SliverToBoxAdapter(child: SizedBox(height: 24)),

        // Section des comptes (Bancaires + Mobile Money)
        SliverToBoxAdapter(child: _buildAccountsSection(userId)),

        const SliverToBoxAdapter(child: SizedBox(height: 24)),

        // Transactions récentes
        SliverToBoxAdapter(
          child: _buildRecentTransactionsSection(transactionsAsync),
        ),

        const SliverToBoxAdapter(child: SizedBox(height: 100)),
      ],
    );
  }

  Widget _buildWelcomeHeader() {
    final hour = DateTime.now().hour;
    String greeting;
    IconData greetingIcon;

    if (hour < 12) {
      greeting = 'Bonjour';
      greetingIcon = Icons.wb_sunny;
    } else if (hour < 17) {
      greeting = 'Bon après-midi';
      greetingIcon = Icons.wb_sunny_outlined;
    } else {
      greeting = 'Bonsoir';
      greetingIcon = Icons.nights_stay;
    }

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primarySurfaceLight,
            AppColors.secondarySurface.withValues(alpha: 0.3),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.primarySurface, width: 1.5),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primaryColor.withValues(alpha: 0.12),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Icon(
              greetingIcon,
              color: AppColors.secondaryColor,
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  greeting,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: AppColors.grey800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Voici un aperçu de vos finances',
                  style: TextStyle(fontSize: 14, color: AppColors.grey500),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.primaryColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              DateFormat('d MMM').format(DateTime.now()),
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

  Widget _buildModernBalanceCard(
    AsyncValue<double> balanceAsync,
    AsyncValue<List<UnifiedTransaction>> transactionsAsync,
    double Function(double) amountConverter,
    String currency,
  ) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryDark.withValues(alpha: 0.35),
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
                Text(
                  'Solde Total',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.white.withValues(alpha: 0.8),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    currency,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            balanceAsync.when(
              loading: () => _buildBalanceLoading(),
              error: (error, st) => _buildBalanceError(),
              data: (balance) => _buildBalanceData(balance, amountConverter),
            ),
            const SizedBox(height: 24),
            _buildTransactionSummary(transactionsAsync),
          ],
        ),
      ),
    );
  }

  Widget _buildBalanceLoading() {
    return const Center(
      child: CircularProgressIndicator(
        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
        strokeWidth: 3,
      ),
    );
  }

  Widget _buildBalanceError() {
    return Text(
      '0 FCFA',
      style: const TextStyle(
        fontSize: 36,
        fontWeight: FontWeight.bold,
        color: Colors.white,
      ),
    );
  }

  Widget _buildBalanceData(
    double balance,
    double Function(double) amountConverter,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${balance.toStringAsFixed(0)} FCFA',
          style: const TextStyle(
            fontSize: 36,
            fontWeight: FontWeight.bold,
            color: Colors.white,
            height: 1.1,
          ),
        ),
        Builder(
          builder: (context) {
            final converted = amountConverter(balance);
            if (converted > 0 && converted != balance) {
              return Text(
                '≈ ${converted.toStringAsFixed(2)} €',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.white.withValues(alpha: 0.7),
                ),
              );
            }
            return const SizedBox.shrink();
          },
        ),
      ],
    );
  }

  Widget _buildTransactionSummary(
    AsyncValue<List<UnifiedTransaction>> transactionsAsync,
  ) {
    return transactionsAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (error, stackTrace) => const SizedBox.shrink(),
      data: (transactions) {
        final income = transactions
            .where((t) => t.type == TransactionType.income)
            .fold<double>(0, (sum, t) => sum + t.amount);
        final expenses = transactions
            .where((t) => t.type == TransactionType.expense)
            .fold<double>(0, (sum, t) => sum + t.amount);

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
          ),
          child: Row(
            children: [
              Expanded(
                child: _buildSummaryItem(
                  'Revenus',
                  income,
                  Colors.green,
                  Icons.arrow_upward,
                ),
              ),
              Container(
                width: 1,
                height: 40,
                color: Colors.white.withValues(alpha: 0.2),
              ),
              Expanded(
                child: _buildSummaryItem(
                  'Dépenses',
                  expenses,
                  Colors.red,
                  Icons.arrow_downward,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSummaryItem(
    String label,
    double amount,
    Color color,
    IconData icon,
  ) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 16),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.7),
                fontSize: 12,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          '${amount.toStringAsFixed(0)} FCFA',
          style: TextStyle(
            color: color,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildAccountsSection(String? userId) {
    if (userId == null) return const SizedBox.shrink();

    final bankAccountsAsync = ref.watch(accountsProvider(userId));
    final mmAccountsAsync = ref.watch(mobileMoneyAccountsProvider(userId));

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Mes Comptes',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.grey800,
                ),
              ),
              TextButton(
                onPressed: () {
                  context.go('/home/analytics');
                },
                child: Text(
                  'Voir tout',
                  style: TextStyle(color: AppColors.primaryColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          bankAccountsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, stackTrace) => const Text('Erreur de chargement'),
            data: (bankAccounts) {
              return mmAccountsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, stackTrace) => const Text('Erreur de chargement'),
                data: (mmAccounts) {
                  final allAccounts = <Map<String, dynamic>>[];

                  // Ajouter les comptes bancaires
                  for (final account in bankAccounts) {
                    allAccounts.add({
                      'type': 'bank',
                      'name': account.name,
                      'balance': account.currentBalance,
                      'accountType': account.type,
                      'icon': _getAccountIcon(account.type),
                      'color': AppColors.infoColor,
                    });
                  }

                  // Ajouter les comptes Mobile Money
                  for (final account in mmAccounts) {
                    allAccounts.add({
                      'type': 'mobileMoney',
                      'name': account.accountName,
                      'balance': account.currentBalance,
                      'provider': account.provider,
                      'icon': Icons.phone_android,
                      'color': _getMobileMoneyColor(account.provider),
                    });
                  }

                  if (allAccounts.isEmpty) {
                    return _buildEmptyAccountsCard();
                  }

                  return SizedBox(
                    height: 140,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: allAccounts.length,
                      itemBuilder: (context, index) {
                        final account = allAccounts[index];
                        final isBank = account['type'] == 'bank';
                        final color = account['color'] as Color;

                        return Container(
                          width: 170,
                          margin: const EdgeInsets.only(right: 12),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                color.withValues(alpha: 0.15),
                                color.withValues(alpha: 0.05),
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: color.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: color.withValues(alpha: 0.2),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Icon(
                                      account['icon'] as IconData,
                                      color: color,
                                      size: 20,
                                    ),
                                  ),
                                  const Spacer(),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: color.withValues(alpha: 0.2),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      isBank ? 'Bancaire' : 'Mobile Money',
                                      style: TextStyle(
                                        color: color,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    account['name'] as String,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.black87,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${(account['balance'] as double).toStringAsFixed(0)} FCFA',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: color,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Color _getMobileMoneyColor(MobileMoneyProvider provider) {
    switch (provider) {
      case MobileMoneyProvider.orangeMoney:
        return AppColors.secondaryColor;
      case MobileMoneyProvider.moovMoney:
        return AppColors.infoColor;
      case MobileMoneyProvider.mtnMoney:
        return AppColors.secondaryLight;
      case MobileMoneyProvider.wave:
        return const Color(0xFF009688);
      case MobileMoneyProvider.airtelMoney:
        return AppColors.errorColor;
    }
  }

  Widget _buildEmptyAccountsCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.grey100,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.grey300),
      ),
      child: Column(
        children: [
          Icon(
            Icons.account_balance_wallet_outlined,
            size: 48,
            color: AppColors.grey400,
          ),
          const SizedBox(height: 12),
          Text(
            'Aucun compte',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.grey600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Ajoutez votre premier compte pour commencer',
            style: TextStyle(fontSize: 12, color: AppColors.grey500),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () {
              context.go('/home/analytics');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            ),
            child: const Text('Ajouter un compte'),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentTransactionsSection(
    AsyncValue<List<UnifiedTransaction>> transactionsAsync,
  ) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Transactions Récentes',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.grey800,
                ),
              ),
              TextButton(
                onPressed: () {
                  context.go('/home/transactions');
                },
                child: Text(
                  'Voir tout',
                  style: TextStyle(color: AppColors.primaryColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          transactionsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, st) {
              AppLogger.error('❌ Erreur chargement transactions', error, st);
              return const Text('Erreur de chargement');
            },
            data: (transactions) {
              AppLogger.info(
                '📊 Home: ${transactions.length} transactions à afficher (${transactions.where((t) => t.accountType == AccountType.mobileMoney).length} MM)',
              );
              if (transactions.isEmpty) {
                return _buildEmptyTransactionsCard();
              }

              return Column(
                children: transactions.take(5).map((transaction) {
                  return _buildModernTransactionItem(transaction);
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyTransactionsCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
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
      child: Column(
        children: [
          Icon(Icons.receipt_long_outlined, size: 48, color: AppColors.grey400),
          const SizedBox(height: 12),
          Text(
            'Aucune transaction',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.grey600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Commencez par ajouter votre première transaction',
            style: TextStyle(fontSize: 12, color: AppColors.grey500),
          ),
        ],
      ),
    );
  }

  Widget _buildModernTransactionItem(UnifiedTransaction transaction) {
    final icon = _getTransactionIcon(
      transaction.type,
      transaction.categoryName ?? '',
    );
    final color = _getTransactionColor(transaction.type);
    final amountSign = transaction.type == TransactionType.income ? '+' : '-';
    final categoryName = transaction.categoryName ?? 'Autre';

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
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        title: Text(
          transaction.title,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          categoryName,
          style: TextStyle(fontSize: 12, color: AppColors.grey500),
        ),
        trailing: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '$amountSign${transaction.amount.toStringAsFixed(0)} FCFA',
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
            Text(
              DateFormat('d MMM').format(transaction.date),
              style: TextStyle(fontSize: 10, color: AppColors.grey400),
            ),
          ],
        ),
      ),
    );
  }

  /// FAB contextuel : adapte l'action selon l'écran actif
  Widget? _buildContextualFAB() {
    // Index 0 = Accueil, Index 1 = Transactions → Ajouter transaction
    if (_selectedIndex == 0 || _selectedIndex == 1) {
      return AnimatedBuilder(
        animation: _fabAnimation,
        builder: (context, child) {
          return Transform.scale(
            scale: _fabAnimation.value,
            child: FloatingActionButton.extended(
              heroTag: 'home_fab',
              onPressed: _navigateToAddTransaction,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Ajouter'),
              backgroundColor: AppColors.secondaryColor,
              foregroundColor: AppColors.white,
              elevation: 6,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          );
        },
      );
    }

    // Index 2 = Budget → Le BudgetScreen a déjà son propre FAB
    // Index 3 = Analyses IA
    // Index 4 = Profil
    // → Pas de FAB sur ces écrans (null = caché)
    return null;
  }

  Widget _buildModernBottomNav() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        boxShadow: [
          BoxShadow(
            color: AppColors.grey300.withValues(alpha: 0.4),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) {
          final routes = ['/home', '/home/transactions', '/home/budget', '/home/analytics', '/home/profile'];
          context.go(routes[index]);
          _fabController.reset();
          _fabController.forward();
        },
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.transparent,
        elevation: 0,
        selectedItemColor: AppColors.primaryColor,
        unselectedItemColor: AppColors.grey400,
        selectedLabelStyle: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
        unselectedLabelStyle: const TextStyle(
          fontWeight: FontWeight.w400,
          fontSize: 11,
        ),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Accueil',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.swap_horiz_outlined),
            activeIcon: Icon(Icons.swap_horiz),
            label: 'Transactions',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.pie_chart_outline),
            activeIcon: Icon(Icons.pie_chart),
            label: 'Budget',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.psychology_outlined),
            activeIcon: Icon(Icons.psychology),
            label: 'Analyses IA',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'Profil',
          ),
        ],
      ),
    );
  }

  void _navigateToAddTransaction() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => const AddTransactionScreen()),
    );
  }

  IconData _getAccountIcon(String type) {
    switch (type.toLowerCase()) {
      case 'bancaire':
        return Icons.account_balance;
      case 'mobile money':
        return Icons.phone_android;
      case 'espèces':
        return Icons.money;
      default:
        return Icons.account_balance_wallet;
    }
  }

  IconData _getTransactionIcon(TransactionType type, String category) {
    if (type == TransactionType.income) {
      return Icons.arrow_downward;
    } else if (type == TransactionType.transfer) {
      return Icons.compare_arrows;
    }

    switch (category) {
      case 'Nourriture':
        return Icons.restaurant;
      case 'Transport':
        return Icons.directions_car;
      case 'Divertissement':
        return Icons.movie;
      case 'Services':
        return Icons.home;
      case 'Santé':
        return Icons.local_hospital;
      case 'Shopping':
        return Icons.shopping_bag;
      default:
        return Icons.category;
    }
  }

  Color _getTransactionColor(TransactionType type) {
    switch (type) {
      case TransactionType.income:
        return AppColors.primaryColor;
      case TransactionType.expense:
        return AppColors.errorColor;
      case TransactionType.transfer:
        return AppColors.infoColor;
    }
  }
}

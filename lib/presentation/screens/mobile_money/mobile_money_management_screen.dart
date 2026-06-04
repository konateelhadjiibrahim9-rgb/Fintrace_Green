import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_trace/core/constants/app_colors.dart';
import 'package:fin_trace/data/models/mobile_money_account.dart';
import 'package:fin_trace/presentation/providers/firebase_auth_provider.dart';
import 'package:fin_trace/presentation/providers/mobile_money_provider.dart';
import 'package:fin_trace/presentation/screens/mobile_money/mobile_money_connection_screen.dart';
import 'package:fin_trace/presentation/screens/mobile_money/mobile_money_transactions_screen.dart';
import 'package:intl/intl.dart';

class MobileMoneyManagementScreen extends ConsumerWidget {
  const MobileMoneyManagementScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(firebaseAuthProvider);
    final userId = authState.maybeWhen(
      data: (user) => user?.uid,
      orElse: () => null,
    );

    if (userId == null) {
      return const Scaffold(
        body: Center(child: Text('Utilisateur non connecté')),
      );
    }

    final accountsAsync = ref.watch(mobileMoneyAccountsProvider(userId));
    final unimportedCountAsync = ref.watch(
      unimportedTransactionsCountProvider(userId),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mobile Money'),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.sync),
            onPressed: () async {
              final notifier = ref.read(mobileMoneyNotifierProvider.notifier);
              await notifier.syncAllAccounts(userId);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Synchronisation terminée')),
                );
              }
            },
          ),
        ],
      ),
      body: accountsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(child: Text('Erreur: $error')),
        data: (accounts) {
          if (accounts.isEmpty) {
            return _buildEmptyState(context);
          }

          return RefreshIndicator(
            onRefresh: () async {
              final notifier = ref.read(mobileMoneyNotifierProvider.notifier);
              await notifier.syncAllAccounts(userId);
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                unimportedCountAsync.when(
                  loading: () => const SizedBox.shrink(),
                  error: (error, stackTrace) => const SizedBox.shrink(),
                  data: (count) {
                    if (count == 0) return const SizedBox.shrink();
                    return Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.orange[50],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.orange[200]!),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.notifications_active,
                            color: Colors.orange[700],
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              '$count transaction(s) en attente d\'import',
                              style: TextStyle(
                                color: Colors.orange[900],
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (context) =>
                                      MobileMoneyTransactionsScreen(
                                        userId: userId,
                                      ),
                                ),
                              );
                            },
                            child: const Text('Voir'),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                ...accounts.map(
                  (account) => _buildAccountCard(context, ref, account, userId),
                ),
              ],
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'mobile_money_fab',
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => const MobileMoneyConnectionScreen(),
            ),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('Connecter un compte'),
        backgroundColor: AppColors.primaryColor,
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.account_balance_wallet_outlined,
              size: 80,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 24),
            Text(
              'Aucun compte Mobile Money',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(color: Colors.grey[700]),
            ),
            const SizedBox(height: 12),
            Text(
              'Connectez vos comptes Orange Money, Moov Money, MTN, Wave ou Airtel Money pour synchroniser automatiquement vos transactions.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[600]),
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const MobileMoneyConnectionScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.add),
              label: const Text('Connecter un compte'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryColor,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAccountCard(
    BuildContext context,
    WidgetRef ref,
    MobileMoneyAccount account,
    String userId,
  ) {
    final dateFormat = DateFormat('dd/MM/yyyy HH:mm');
    final brandColor = Color(
      int.parse(account.provider.brandColor.replaceFirst('#', '0xFF')),
    );

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: brandColor.withValues(alpha: 0.1),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: brandColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.phone_android,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        account.accountName,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        account.provider.displayName,
                        style: TextStyle(color: Colors.grey[600], fontSize: 14),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: account.isActive,
                  onChanged: (value) {
                    final notifier = ref.read(
                      mobileMoneyNotifierProvider.notifier,
                    );
                    notifier.toggleAccountStatus(
                      account: account,
                      isActive: value,
                    );
                  },
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    Icon(Icons.phone, size: 16, color: Colors.grey[600]),
                    const SizedBox(width: 8),
                    Text(
                      account.phoneNumber,
                      style: TextStyle(color: Colors.grey[700]),
                    ),
                  ],
                ),
                if (account.lastSyncDate != null) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.sync, size: 16, color: Colors.grey[600]),
                      const SizedBox(width: 8),
                      Text(
                        'Dernière sync: ${dateFormat.format(account.lastSyncDate!)}',
                        style: TextStyle(color: Colors.grey[700], fontSize: 12),
                      ),
                    ],
                  ),
                ],
                if (account.lastSyncError != null) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.error, size: 16, color: Colors.red),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          account.lastSyncError!,
                          style: const TextStyle(
                            color: Colors.red,
                            fontSize: 12,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final notifier = ref.read(
                            mobileMoneyNotifierProvider.notifier,
                          );
                          final success = await notifier.syncAccount(account);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  success
                                      ? 'Synchronisation réussie'
                                      : 'Échec de la synchronisation',
                                ),
                                backgroundColor: success
                                    ? Colors.green
                                    : Colors.red,
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.sync, size: 18),
                        label: const Text('Synchroniser'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: brandColor,
                          side: BorderSide(color: brandColor),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          _showDisconnectDialog(context, ref, account, userId);
                        },
                        icon: const Icon(Icons.link_off, size: 18),
                        label: const Text('Déconnecter'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red,
                          side: const BorderSide(color: Colors.red),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showDisconnectDialog(
    BuildContext context,
    WidgetRef ref,
    MobileMoneyAccount account,
    String userId,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Déconnecter le compte'),
        content: Text(
          'Êtes-vous sûr de vouloir déconnecter ${account.accountName} ?\n\nCette action supprimera les informations de connexion.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(context).pop();
              final notifier = ref.read(mobileMoneyNotifierProvider.notifier);
              await notifier.disconnectAccount(
                userId: userId,
                accountId: account.id,
              );
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Compte déconnecté'),
                    backgroundColor: Colors.green,
                  ),
                );
              }
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Déconnecter'),
          ),
        ],
      ),
    );
  }
}

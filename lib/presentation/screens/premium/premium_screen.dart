import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_trace/core/constants/app_colors.dart';
import 'package:fin_trace/data/models/subscription_model.dart';
import 'package:fin_trace/presentation/providers/subscription_provider.dart'
    as sub;
import 'package:fin_trace/presentation/providers/payment_method_provider.dart';
import 'package:fin_trace/presentation/providers/firebase_auth_provider.dart';
import 'package:fin_trace/core/utils/app_snackbar.dart';
import 'package:fin_trace/presentation/screens/premium/premium_trial_handler.dart';
import 'package:fin_trace/presentation/screens/payment_methods/payment_methods_screen.dart';
import 'package:intl/intl.dart';

class PremiumScreen extends ConsumerStatefulWidget {
  const PremiumScreen({super.key});

  @override
  ConsumerState<PremiumScreen> createState() => _PremiumScreenState();
}

class _PremiumScreenState extends ConsumerState<PremiumScreen>
    with PremiumTrialHandler {
  bool _isYearly = false;
  SubscriptionTier _selectedTier = SubscriptionTier.premium;
  bool _isProcessing = false;

  @override
  Widget build(BuildContext context) {
    final subscriptionAsync = ref.watch(sub.userSubscriptionProvider);
    final isPremium = ref.watch(sub.isPremiumUserProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Premium'),
        backgroundColor: AppColors.primaryColor,
        foregroundColor: Colors.white,
      ),
      body: subscriptionAsync.when(
        data: (subscription) => _buildContent(context, subscription, isPremium),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(child: Text('Erreur: $error')),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    SubscriptionModel? subscription,
    bool isPremium,
  ) {
    if (isPremium && subscription != null) {
      return _buildCurrentSubscription(context, subscription);
    }

    return SingleChildScrollView(
      child: Column(
        children: [
          _buildHeader(),
          _buildBillingToggle(),
          _buildPlanCards(),
          _buildFeatureComparison(),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primaryColor,
            AppColors.primaryColor.withValues(alpha: 0.7),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        children: [
          const Icon(Icons.star, size: 64, color: Colors.amber),
          const SizedBox(height: 16),
          const Text(
            'Passez à Premium',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Débloquez toutes les fonctionnalités et gérez vos finances comme un pro',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, color: Colors.white70),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.amber,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              '🎁 Essai gratuit de 15 jours',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBillingToggle() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.grey[200],
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _isYearly = false),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: !_isYearly
                        ? AppColors.primaryColor
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Mensuel',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: !_isYearly ? Colors.white : Colors.black87,
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _isYearly = true),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: _isYearly
                        ? AppColors.primaryColor
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      Text(
                        'Annuel',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: _isYearly ? Colors.white : Colors.black87,
                        ),
                      ),
                      Text(
                        'Économisez 17%',
                        style: TextStyle(
                          fontSize: 10,
                          color: _isYearly ? Colors.white70 : Colors.green,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlanCards() {
    final plans = SubscriptionPlan.getAvailablePlans();
    final currencyFormat = NumberFormat.currency(
      locale: 'fr_FR',
      symbol: 'FCFA',
      decimalDigits: 0,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: plans.where((plan) => plan.tier != SubscriptionTier.free).map(
          (plan) {
            final price = _isYearly ? plan.yearlyPrice : plan.monthlyPrice;
            final isSelected = _selectedTier == plan.tier;

            return GestureDetector(
              onTap: () => setState(() => _selectedTier = plan.tier),
              child: Container(
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: isSelected
                        ? AppColors.primaryColor
                        : Colors.grey[300]!,
                    width: isSelected ? 2 : 1,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  color: isSelected
                      ? AppColors.primaryColor.withValues(alpha: 0.05)
                      : Colors.white,
                ),
                child: Column(
                  children: [
                    if (plan.tier == SubscriptionTier.premium)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          vertical: 4,
                          horizontal: 12,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.amber,
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(16),
                            topRight: Radius.circular(16),
                          ),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.star, size: 16, color: Colors.white),
                            SizedBox(width: 4),
                            Text(
                              'Le plus populaire',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      plan.name,
                                      style: const TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      plan.description,
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: Colors.grey[600],
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              if (isSelected)
                                const Padding(
                                  padding: EdgeInsets.only(left: 8),
                                  child: Icon(
                                    Icons.check_circle,
                                    color: AppColors.primaryColor,
                                    size: 28,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Expanded(
                                child: Text(
                                  currencyFormat.format(price),
                                  style: const TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primaryColor,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Text(
                                  _isYearly ? '/an' : '/mois',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.grey[600],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          ...plan.features.map(
                            (feature) => Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.check_circle,
                                    size: 20,
                                    color: Colors.green,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      feature,
                                      style: const TextStyle(fontSize: 14),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ).toList(),
      ),
    );
  }

  Widget _buildFeatureComparison() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Comparaison des fonctionnalités',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          _buildFeatureRow('Transactions illimitées', false, true, true),
          _buildFeatureRow('Comptes illimités', false, true, true),
          _buildFeatureRow('Analyses avancées', false, true, true),
          _buildFeatureRow('Export de données', false, true, true),
          _buildFeatureRow('Support prioritaire', false, true, true),
          _buildFeatureRow('Synchronisation Mobile Money', false, true, true),
          _buildFeatureRow('Offres partenaires', false, true, true),
          _buildFeatureRow('Multi-utilisateurs', false, false, true),
          _buildFeatureRow('API d\'intégration', false, false, true),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isProcessing ? null : _handleStartTrial,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.amber,
                foregroundColor: Colors.black87,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _isProcessing
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          Colors.black87,
                        ),
                      ),
                    )
                  : const Text(
                      '🎁 Commencer l\'essai gratuit (15 jours)',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: _isProcessing ? null : _handleSubscribe,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primaryColor,
                side: const BorderSide(color: AppColors.primaryColor, width: 2),
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'S\'abonner directement',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          const SizedBox(height: 8),
          // Les paiements réels sont préparés côté backend mais indisponibles
          // tant que les intégrations et webhooks ne sont pas validés.
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: null,
              icon: const Icon(Icons.hourglass_top, size: 18),
              label: const Text(
                'Paiement Premium — intégration en attente',
                style: TextStyle(fontSize: 14),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.grey,
                side: const BorderSide(color: Colors.grey, width: 1),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Aucune carte requise pour l\'essai gratuit',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureRow(
    String feature,
    bool free,
    bool premium,
    bool enterprise,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(
              feature,
              style: const TextStyle(fontSize: 13),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Expanded(
            child: Icon(
              free ? Icons.check : Icons.close,
              color: free ? Colors.green : Colors.grey,
              size: 18,
            ),
          ),
          Expanded(
            child: Icon(
              premium ? Icons.check : Icons.close,
              color: premium ? Colors.green : Colors.grey,
              size: 18,
            ),
          ),
          Expanded(
            child: Icon(
              enterprise ? Icons.check : Icons.close,
              color: enterprise ? Colors.green : Colors.grey,
              size: 18,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleStartTrial() async {
    await handleStartTrial(
      tier: _selectedTier,
      onSuccess: () {
        // Rafraîchir l'état de l'abonnement
        ref.invalidate(sub.userSubscriptionProvider);
      },
      onError: () {
        setState(() => _isProcessing = false);
      },
    );
  }

  Widget _buildCurrentSubscription(
    BuildContext context,
    SubscriptionModel subscription,
  ) {
    final dateFormat = DateFormat('dd/MM/yyyy');
    final currencyFormat = NumberFormat.currency(
      locale: 'fr_FR',
      symbol: 'FCFA',
      decimalDigits: 0,
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Afficher le banner d'essai si en période d'essai
          if (subscription.isInTrial) buildTrialBanner(subscription),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.star, color: Colors.amber, size: 32),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Abonnement ${subscription.tier.name.toUpperCase()}',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            subscription.status.name.toUpperCase(),
                            style: TextStyle(
                              color: subscription.isActive
                                  ? Colors.green
                                  : Colors.orange,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const Divider(height: 32),
                  _buildInfoRow(
                    'Date de début',
                    dateFormat.format(subscription.startDate),
                  ),
                  if (subscription.endDate != null)
                    _buildInfoRow(
                      'Date de fin',
                      dateFormat.format(subscription.endDate!),
                    ),
                  if (subscription.isInTrial &&
                      subscription.trialEndDate != null)
                    _buildInfoRow(
                      'Fin de l\'essai',
                      dateFormat.format(subscription.trialEndDate!),
                    ),
                  _buildInfoRow(
                    'Prix',
                    currencyFormat.format(subscription.price),
                  ),
                  _buildInfoRow(
                    'Renouvellement auto',
                    subscription.autoRenew ? 'Activé' : 'Désactivé',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Fonctionnalités actives',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          ...subscription.features.entries
              .where((entry) => entry.value == true)
              .map(
                (entry) => Card(
                  child: ListTile(
                    leading: const Icon(
                      Icons.check_circle,
                      color: Colors.green,
                    ),
                    title: Text(_formatFeatureName(entry.key)),
                  ),
                ),
              ),
          const SizedBox(height: 24),
          // Bouton pour revenir au mode gratuit
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _handleUnsubscribe,
              icon: const Icon(Icons.arrow_back),
              label: const Text('Revenir au mode gratuit'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.orange,
                side: const BorderSide(color: Colors.orange, width: 2),
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ),
          const SizedBox(height: 12),
          // Bouton d'annulation du renouvellement automatique
          if (subscription.autoRenew)
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: _handleCancelSubscription,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red,
                  side: const BorderSide(color: Colors.red),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: const Text('Désactiver le renouvellement automatique'),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: TextStyle(color: Colors.grey[600], fontSize: 14),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              textAlign: TextAlign.end,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  String _formatFeatureName(String key) {
    return key
        .split('_')
        .map((word) => word[0].toUpperCase() + word.substring(1))
        .join(' ');
  }

  Future<void> _handleSubscribe() async {
    final authState = ref.read(firebaseAuthProvider);
    final user = authState.value;

    if (user == null) {
      AppSnackbar.showError(context, 'Vous devez être connecté');
      return;
    }

    final paymentMethodsAsync = ref.read(sub.userPaymentMethodsProvider);
    final paymentMethods = paymentMethodsAsync.value ?? [];

    if (paymentMethods.isEmpty) {
      final result = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Aucun moyen de paiement'),
          content: const Text(
            'Vous devez d\'abord ajouter un moyen de paiement.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Annuler'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Ajouter'),
            ),
          ],
        ),
      );

      if (result == true && mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const PaymentMethodsScreen()),
        );
      }
      return;
    }

    final selectedPlan = SubscriptionPlan.getAvailablePlans().firstWhere(
      (plan) => plan.tier == _selectedTier,
    );
    final price = _isYearly
        ? selectedPlan.yearlyPrice
        : selectedPlan.monthlyPrice;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmer l\'abonnement'),
        content: Text(
          'Vous allez souscrire à l\'abonnement ${selectedPlan.name} pour ${NumberFormat.currency(locale: 'fr_FR', symbol: 'FCFA', decimalDigits: 0).format(price)} ${_isYearly ? 'par an' : 'par mois'}.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryColor,
              foregroundColor: Colors.white,
            ),
            child: const Text('Confirmer'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _isProcessing = true);

    try {
      final defaultPaymentMethod = paymentMethods.firstWhere(
        (pm) => pm.isDefault,
        orElse: () => paymentMethods.first,
      );

      final paymentResult = await ref
          .read(paymentMethodNotifierProvider(user.uid).notifier)
          .processPayment(
            paymentMethod: defaultPaymentMethod,
            amount: price,
            description: 'Abonnement ${selectedPlan.name}',
          );

      if (paymentResult['success'] == true) {
        await ref
            .read(sub.subscriptionNotifierProvider(user.uid).notifier)
            .subscribe(
              tier: _selectedTier,
              price: price,
              currency: 'XOF',
              paymentMethodId: defaultPaymentMethod.id,
              transactionId: paymentResult['transactionId'],
              isYearly: _isYearly,
            );

        if (mounted) {
          AppSnackbar.showSuccess(context, 'Abonnement activé avec succès !');
        }
      } else {
        if (mounted) {
          AppSnackbar.showError(
            context,
            paymentResult['message'] ?? 'Erreur de paiement',
          );
        }
      }
    } catch (e) {
      if (mounted) {
        AppSnackbar.showError(context, 'Erreur lors de l\'abonnement');
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  Future<void> _handleUnsubscribe() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber, color: Colors.orange),
            SizedBox(width: 8),
            Text('Revenir au mode gratuit'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Êtes-vous sûr de vouloir vous désabonner et revenir au mode gratuit ?',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            const Text(
              'Vous perdrez immédiatement l\'accès à :',
              style: TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 12),
            _buildLostFeature('Analyses IA avancées'),
            _buildLostFeature('Prédictions financières'),
            _buildLostFeature('Export de données'),
            _buildLostFeature('Synchronisation Mobile Money'),
            _buildLostFeature('Offres partenaires exclusives'),
            _buildLostFeature('Support prioritaire'),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue.shade200),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.blue, size: 20),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Vous pourrez toujours réactiver Premium plus tard',
                      style: TextStyle(fontSize: 12, color: Colors.blue),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
            ),
            child: const Text('Confirmer le désabonnement'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final authState = ref.read(firebaseAuthProvider);
      final user = authState.value;

      if (user == null) {
        if (mounted) {
          AppSnackbar.showError(context, 'Vous devez être connecté');
        }
        return;
      }

      setState(() => _isProcessing = true);

      await ref
          .read(sub.subscriptionNotifierProvider(user.uid).notifier)
          .unsubscribeAndReturnToFree();

      if (mounted) {
        // Rafraîchir tous les providers liés à l'abonnement
        ref.invalidate(sub.userSubscriptionProvider);
        ref.invalidate(sub.subscriptionNotifierProvider(user.uid));
        ref.invalidate(sub.isPremiumUserProvider);

        // Attendre un peu pour que Firestore se mette à jour
        await Future.delayed(const Duration(milliseconds: 500));

        if (mounted) {
          AppSnackbar.showSuccess(
            context,
            'Vous êtes revenu au mode gratuit. Vous pouvez réactiver Premium à tout moment !',
          );
        }
      }
    } catch (e) {
      if (mounted) {
        AppSnackbar.showError(context, 'Erreur lors du désabonnement');
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  // SIMULATION: Activer Premium sans paiement réel
  Future<void> _simulatePremiumActivation() async {
    final authState = ref.read(firebaseAuthProvider);
    final user = authState.value;

    if (user == null) {
      AppSnackbar.showError(context, 'Vous devez être connecté');
      return;
    }

    // Confirmer avec l'utilisateur
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.science, color: Colors.orange.shade700),
            const SizedBox(width: 8),
            const Text('Mode Simulation'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Ceci activera l\'abonnement Premium sans paiement réel.',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text(
              'Type: ${_isYearly ? 'Annuel' : 'Mensuel'}\n'
              'Valide pendant: ${_isYearly ? '365 jours' : '30 jours'}',
              style: const TextStyle(fontSize: 14, color: Colors.grey),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange.shade200),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    color: Colors.orange.shade700,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Usage uniquement pour les tests. La transaction sera marquée comme simulée.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.orange.shade800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(context, true),
            icon: const Icon(Icons.science, size: 18),
            label: const Text('Activer (Simulation)'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _isProcessing = true);

    try {
      await ref
          .read(sub.premiumSimulationNotifierProvider.notifier)
          .simulatePremiumActivation(userId: user.uid, isYearly: _isYearly);

      if (mounted) {
        AppSnackbar.showSuccess(
          context,
          '🧪 Premium activé en mode simulation !',
        );
      }
    } catch (e) {
      if (mounted) {
        AppSnackbar.showError(context, 'Erreur lors de la simulation: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  Widget _buildLostFeature(String feature) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          const Icon(Icons.close, color: Colors.red, size: 18),
          const SizedBox(width: 8),
          Expanded(child: Text(feature, style: const TextStyle(fontSize: 13))),
        ],
      ),
    );
  }

  Future<void> _handleCancelSubscription() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Désactiver le renouvellement'),
        content: const Text(
          'Voulez-vous désactiver le renouvellement automatique ? Vous garderez l\'accès Premium jusqu\'à la fin de votre période de facturation.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Non'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Oui, désactiver'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final authState = ref.read(firebaseAuthProvider);
      final user = authState.value;

      if (user == null) return;

      await ref
          .read(sub.subscriptionNotifierProvider(user.uid).notifier)
          .cancelSubscription();

      if (mounted) {
        AppSnackbar.showSuccess(context, 'Abonnement annulé');
      }
    } catch (e) {
      if (mounted) {
        AppSnackbar.showError(context, 'Erreur lors de l\'annulation');
      }
    }
  }
}

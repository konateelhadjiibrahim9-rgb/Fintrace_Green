import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_trace/data/models/subscription_model.dart';
import 'package:fin_trace/data/models/payment_method_model.dart';
import 'package:fin_trace/data/services/payment_integration_status.dart';
import 'package:fin_trace/presentation/providers/payment_method_provider.dart'
    as pm;
import 'add_payment_method_screen.dart';
import 'payment_confirmation_screen.dart';

import 'package:fin_trace/core/constants/app_colors.dart';

class PaymentMethodSelectionScreen extends ConsumerStatefulWidget {
  final SubscriptionPlan plan;
  final bool isYearly;

  const PaymentMethodSelectionScreen({
    super.key,
    required this.plan,
    required this.isYearly,
  });

  @override
  ConsumerState<PaymentMethodSelectionScreen> createState() =>
      _PaymentMethodSelectionScreenState();
}

class _PaymentMethodSelectionScreenState
    extends ConsumerState<PaymentMethodSelectionScreen> {
  PaymentMethodModel? _selectedPaymentMethod;

  @override
  Widget build(BuildContext context) {
    final paymentMethodsAsync = ref.watch(pm.userPaymentMethodsProvider);

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: _buildModernAppBar(),
      body: paymentMethodsAsync.when(
        data: (paymentMethods) => _buildContent(context, paymentMethods),
        loading: () => Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(child: Text('Erreur: $error')),
      ),
      bottomNavigationBar: _buildBottomBar(),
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
            child: Icon(Icons.payment, color: AppColors.primaryColor, size: 24),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Paiement',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[800],
                ),
              ),
              Text(
                'Choisissez une méthode',
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    List<PaymentMethodModel> paymentMethods,
  ) {
    final price = widget.isYearly
        ? widget.plan.yearlyPrice
        : widget.plan.monthlyPrice;

    return Column(
      children: [
        // Récapitulatif de la commande
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          margin: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [AppColors.primaryColor, AppColors.accentColor],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryColor.withValues(alpha: 0.3),
                blurRadius: 15,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.receipt_long,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Récapitulatif',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _buildSummaryRow(
                'Plan',
                widget.plan.name,
                Icons.workspace_premium,
              ),
              const SizedBox(height: 12),
              _buildSummaryRow(
                'Période',
                widget.isYearly ? 'Annuel' : 'Mensuel',
                Icons.calendar_today,
              ),
              const Divider(color: Colors.white24, height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Total',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.white.withValues(alpha: 0.9),
                    ),
                  ),
                  Text(
                    '${price.toStringAsFixed(0)} ${widget.plan.currency}',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        // Liste des méthodes de paiement
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Méthodes de paiement',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    TextButton.icon(
                      onPressed: _addPaymentMethod,
                      icon: const Icon(Icons.add),
                      label: const Text('Ajouter'),
                    ),
                  ],
                ),
              ),

              if (paymentMethods.isEmpty)
                Expanded(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: Colors.grey[100],
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Icon(
                            Icons.payment_outlined,
                            size: 48,
                            color: Colors.grey[400],
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'Aucune méthode de paiement',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey[700],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Ajoutez une méthode de paiement pour continuer',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[500],
                          ),
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton.icon(
                          onPressed: _addPaymentMethod,
                          icon: const Icon(Icons.add),
                          label: const Text('Ajouter une méthode'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryColor,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 14,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    itemCount: paymentMethods.length,
                    itemBuilder: (context, index) {
                      final paymentMethod = paymentMethods[index];
                      final isSelected =
                          _selectedPaymentMethod?.id == paymentMethod.id;

                      return _buildPaymentMethodCard(paymentMethod, isSelected);
                    },
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentMethodCard(
    PaymentMethodModel paymentMethod,
    bool isSelected,
  ) {
    final capability = PaymentIntegrations.forMethod(paymentMethod.type);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isSelected ? AppColors.primaryColor : Colors.grey[200]!,
          width: isSelected ? 2 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: isSelected
                ? AppColors.primaryColor.withValues(alpha: 0.15)
                : Colors.black.withValues(alpha: 0.05),
            blurRadius: isSelected ? 12 : 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: _buildPaymentMethodIcon(paymentMethod),
        title: Text(
          paymentMethod.name,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: isSelected ? AppColors.primaryColor : Colors.grey[800],
          ),
        ),
        subtitle: Text(
          '${paymentMethod.displayName}\n${_availabilityLabel(capability)}',
          style: TextStyle(fontSize: 14, color: Colors.grey[500]),
        ),
        trailing: Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: isSelected ? AppColors.primaryColor : Colors.grey[300]!,
              width: 2,
            ),
            color: isSelected ? AppColors.primaryColor : Colors.transparent,
          ),
          child: isSelected
              ? const Icon(Icons.check, size: 16, color: Colors.white)
              : null,
        ),
        onTap: () {
          setState(() {
            _selectedPaymentMethod = paymentMethod;
          });
        },
      ),
    );
  }

  String _availabilityLabel(PaymentMethodCapability capability) {
    switch (capability.availability) {
      case PaymentMethodAvailability.available:
        return 'Disponible';
      case PaymentMethodAvailability.prepared:
        return 'Préparé — intégration fournisseur en attente';
      case PaymentMethodAvailability.temporarilyUnavailable:
        return 'Indisponible temporairement — ${capability.reason}';
    }
  }

  Widget _buildSummaryRow(String label, String value, IconData icon) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Icon(icon, color: Colors.white70, size: 16),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                color: Colors.white.withValues(alpha: 0.9),
              ),
            ),
          ],
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentMethodIcon(PaymentMethodModel paymentMethod) {
    IconData icon;
    Color color;

    switch (paymentMethod.type) {
      case PaymentMethodType.mobileMoney:
        icon = Icons.phone_android;
        color = Colors.green;
        break;
      case PaymentMethodType.bankCard:
        icon = Icons.credit_card;
        color = Colors.blue;
        break;
      case PaymentMethodType.bankTransfer:
        icon = Icons.account_balance;
        color = Colors.purple;
        break;
      case PaymentMethodType.cash:
        icon = Icons.money;
        color = Colors.orange;
        break;
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(icon, color: color, size: 24),
    );
  }

  Widget _buildBottomBar() {
    final selectedCapability = _selectedPaymentMethod == null
        ? null
        : PaymentIntegrations.forMethod(_selectedPaymentMethod!.type);
    final canContinue = _selectedPaymentMethod != null &&
        selectedCapability!.canInitiate;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        child: SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: canContinue
                ? _proceedToPayment
                : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryColor,
              foregroundColor: Colors.white,
              disabledBackgroundColor: Colors.grey[300],
              disabledForegroundColor: Colors.grey[500],
              padding: const EdgeInsets.symmetric(vertical: 18),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              elevation: _selectedPaymentMethod != null ? 4 : 0,
              shadowColor: AppColors.primaryColor.withValues(alpha: 0.4),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  canContinue ? 'Continuer' : 'Moyen indisponible',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                if (_selectedPaymentMethod != null) ...[
                  const SizedBox(width: 8),
                  const Icon(Icons.arrow_forward, size: 18),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _addPaymentMethod() async {
    final result = await Navigator.of(context).push<PaymentMethodModel>(
      MaterialPageRoute(builder: (context) => const AddPaymentMethodScreen()),
    );

    if (result != null) {
      setState(() {
        _selectedPaymentMethod = result;
      });
      // Rafraîchir la liste des méthodes de paiement
      ref.invalidate(pm.userPaymentMethodsProvider);
    }
  }

  void _proceedToPayment() {
    if (_selectedPaymentMethod != null) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => PaymentConfirmationScreen(
            plan: widget.plan,
            isYearly: widget.isYearly,
            paymentMethod: _selectedPaymentMethod!,
          ),
        ),
      );
    }
  }
}

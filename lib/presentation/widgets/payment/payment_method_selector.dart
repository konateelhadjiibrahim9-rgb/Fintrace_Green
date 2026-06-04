import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_trace/data/models/payment_method_model.dart';
import 'package:fin_trace/data/config/payment_config.dart';
import 'package:fin_trace/core/constants/app_colors.dart';

/// Widget réutilisable pour afficher les méthodes de paiement disponibles
class PaymentMethodSelector extends ConsumerStatefulWidget {
  final List<PaymentMethodModel> userPaymentMethods;
  final PaymentMethodModel? selectedMethod;
  final Function(PaymentMethodModel) onMethodSelected;
  final Function()? onAddNewMethod;
  final bool showAddButton;
  final String? title;
  final bool enabled;

  const PaymentMethodSelector({
    super.key,
    required this.userPaymentMethods,
    this.selectedMethod,
    required this.onMethodSelected,
    this.onAddNewMethod,
    this.showAddButton = true,
    this.title,
    this.enabled = true,
  });

  @override
  ConsumerState<PaymentMethodSelector> createState() =>
      _PaymentMethodSelectorState();
}

class _PaymentMethodSelectorState extends ConsumerState<PaymentMethodSelector>
    with TickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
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
    return FadeTransition(
      opacity: _fadeAnimation,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.title != null) ...[
            Text(
              widget.title!,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.grey[800],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Méthodes de paiement existantes
          if (widget.userPaymentMethods.isNotEmpty) ...[
            ...widget.userPaymentMethods.asMap().entries.map((entry) {
              final index = entry.key;
              final method = entry.value;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _buildPaymentMethodCard(method, index),
              );
            }),

            if (widget.showAddButton) const SizedBox(height: 16),
          ],

          // Bouton pour ajouter une nouvelle méthode
          if (widget.showAddButton) _buildAddNewMethodButton(),
        ],
      ),
    );
  }

  Widget _buildPaymentMethodCard(PaymentMethodModel method, int index) {
    final isSelected = widget.selectedMethod?.id == method.id;

    return TweenAnimationBuilder<double>(
      duration: const Duration(milliseconds: 300),
      tween: Tween(begin: 0.0, end: 1.0),
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset(0, 20 * (1 - value)),
          child: Opacity(opacity: value, child: child),
        );
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primaryColor.withValues(alpha: 0.1)
              : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? AppColors.primaryColor : Colors.grey[300]!,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: isSelected
                  ? AppColors.primaryColor.withValues(alpha: 0.2)
                  : Colors.black.withValues(alpha: 0.05),
              blurRadius: isSelected ? 12 : 6,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: widget.enabled
                ? () => widget.onMethodSelected(method)
                : null,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  // Icône de la méthode de paiement
                  _buildPaymentMethodIcon(method),

                  const SizedBox(width: 16),

                  // Détails de la méthode
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _getPaymentMethodDisplayName(method),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: isSelected
                                ? AppColors.primaryColor
                                : Colors.grey[800],
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _getPaymentMethodDetails(method),
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                        ),
                        if (method.isDefault) ...[
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.accentColor.withValues(
                                alpha: 0.1,
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'Par défaut',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppColors.accentColor,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  // Indicateur de sélection
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isSelected
                          ? AppColors.primaryColor
                          : Colors.transparent,
                      border: Border.all(
                        color: isSelected
                            ? AppColors.primaryColor
                            : Colors.grey[400]!,
                        width: 2,
                      ),
                    ),
                    child: isSelected
                        ? const Icon(Icons.check, color: Colors.white, size: 16)
                        : null,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPaymentMethodIcon(PaymentMethodModel method) {
    switch (method.type) {
      case PaymentMethodType.mobileMoney:
        final provider = method.mobileMoneyProvider;
        final color = MobileMoneyColors.providerColors[provider] ?? Colors.grey;
        final darkColor =
            MobileMoneyColors.providerDarkColors[provider] ?? Colors.grey;

        return Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [color, darkColor],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.3),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Icon(
            _getMobileMoneyIcon(provider),
            color: Colors.white,
            size: 24,
          ),
        );

      case PaymentMethodType.bankCard:
        final cardType = _getCardType(method.cardBrand);
        final color = BankCardConfig.cardTypes[cardType]?.color ?? Colors.grey;

        return Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.3),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: const Icon(Icons.credit_card, color: Colors.white, size: 24),
        );

      case PaymentMethodType.bankTransfer:
        return Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.blue[600]!, Colors.blue[800]!],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.blue.withValues(alpha: 0.3),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: const Icon(
            Icons.account_balance,
            color: Colors.white,
            size: 24,
          ),
        );

      case PaymentMethodType.cash:
        return Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.green[600]!, Colors.green[800]!],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.green.withValues(alpha: 0.3),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: const Icon(Icons.attach_money, color: Colors.white, size: 24),
        );
    }
  }

  Widget _buildAddNewMethodButton() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.grey[300]!,
          width: 1,
          style: BorderStyle.solid,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: widget.onAddNewMethod,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.add_circle_outline,
                    color: AppColors.primaryColor,
                    size: 24,
                  ),
                ),

                const SizedBox(width: 16),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Ajouter une méthode de paiement',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryColor,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Mobile Money, Carte bancaire, Virement ou Espèces',
                        style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),

                Icon(
                  Icons.arrow_forward_ios,
                  color: Colors.grey[400],
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _getPaymentMethodDisplayName(PaymentMethodModel method) {
    switch (method.type) {
      case PaymentMethodType.mobileMoney:
        final provider = method.mobileMoneyProvider;
        return MobileMoneyConfig.providers[provider]?.displayName ??
            'Mobile Money';
      case PaymentMethodType.bankCard:
        return '${method.cardBrand} ****${method.cardLastFourDigits}';
      case PaymentMethodType.bankTransfer:
        return 'Virement bancaire';
      case PaymentMethodType.cash:
        return 'Paiement en espèces';
    }
  }

  String _getPaymentMethodDetails(PaymentMethodModel method) {
    switch (method.type) {
      case PaymentMethodType.mobileMoney:
        return method.phoneNumber ?? 'Numéro non configuré';
      case PaymentMethodType.bankCard:
        return 'Expire ${_formatExpiryDate(method.cardExpiryDate)}';
      case PaymentMethodType.bankTransfer:
        return '${method.bankName} - ${method.accountNumber}';
      case PaymentMethodType.cash:
        return 'Paiement dans nos points de service';
    }
  }

  IconData _getMobileMoneyIcon(MobileMoneyProvider? provider) {
    switch (provider) {
      case MobileMoneyProvider.orangeMoney:
        return Icons.phone_android;
      case MobileMoneyProvider.moovMoney:
        return Icons.phone_android;
      case MobileMoneyProvider.mtnMoney:
        return Icons.phone_android;
      case MobileMoneyProvider.wave:
        return Icons.wifi;
      case MobileMoneyProvider.freeMoney:
        return Icons.phone_android;
      default:
        return Icons.phone_android;
    }
  }

  BankCardType _getCardType(String? cardBrand) {
    switch (cardBrand?.toLowerCase()) {
      case 'visa':
        return BankCardType.visa;
      case 'mastercard':
        return BankCardType.mastercard;
      case 'unionpay':
      case 'union pay':
        return BankCardType.unionPay;
      default:
        return BankCardType.visa;
    }
  }

  String _formatExpiryDate(DateTime? expiryDate) {
    if (expiryDate == null) return 'N/A';
    return '${expiryDate.month.toString().padLeft(2, '0')}/${expiryDate.year.toString().substring(2)}';
  }
}

/// Widget pour afficher les informations d'une méthode de paiement
class PaymentMethodInfo extends StatelessWidget {
  final PaymentMethodModel paymentMethod;
  final bool showActions;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onSetDefault;

  const PaymentMethodInfo({
    super.key,
    required this.paymentMethod,
    this.showActions = false,
    this.onEdit,
    this.onDelete,
    this.onSetDefault,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey[200]!),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _buildPaymentMethodIcon(),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          _getDisplayName(),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (paymentMethod.isDefault) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.accentColor.withValues(
                                alpha: 0.1,
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'Défaut',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: AppColors.accentColor,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _getDetails(),
                      style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),
              if (showActions) _buildActions(),
            ],
          ),

          if (showActions && !paymentMethod.isDefault) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onSetDefault,
                icon: const Icon(Icons.star_outline, size: 16),
                label: const Text('Définir par défaut'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPaymentMethodIcon() {
    switch (paymentMethod.type) {
      case PaymentMethodType.mobileMoney:
        final provider = paymentMethod.mobileMoneyProvider;
        final color = MobileMoneyColors.providerColors[provider] ?? Colors.grey;

        return Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [color, color.withValues(alpha: 0.8)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            _getMobileMoneyIcon(provider),
            color: Colors.white,
            size: 20,
          ),
        );

      case PaymentMethodType.bankCard:
        return Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: Colors.grey[800],
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.credit_card, color: Colors.white, size: 20),
        );

      case PaymentMethodType.bankTransfer:
        return Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: Colors.blue[600],
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(
            Icons.account_balance,
            color: Colors.white,
            size: 20,
          ),
        );

      case PaymentMethodType.cash:
        return Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: Colors.green[600],
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.attach_money, color: Colors.white, size: 20),
        );
    }
  }

  Widget _buildActions() {
    return PopupMenuButton<String>(
      icon: Icon(Icons.more_vert, color: Colors.grey[600]),
      onSelected: (value) {
        switch (value) {
          case 'edit':
            onEdit?.call();
            break;
          case 'delete':
            onDelete?.call();
            break;
        }
      },
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: 'edit',
          child: Row(
            children: [
              Icon(Icons.edit, size: 16),
              SizedBox(width: 8),
              Text('Modifier'),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'delete',
          child: Row(
            children: [
              Icon(Icons.delete, size: 16, color: Colors.red),
              SizedBox(width: 8),
              Text('Supprimer', style: TextStyle(color: Colors.red)),
            ],
          ),
        ),
      ],
    );
  }

  String _getDisplayName() {
    switch (paymentMethod.type) {
      case PaymentMethodType.mobileMoney:
        final provider = paymentMethod.mobileMoneyProvider;
        return MobileMoneyConfig.providers[provider]?.displayName ??
            'Mobile Money';
      case PaymentMethodType.bankCard:
        return paymentMethod.cardBrand ?? 'Carte bancaire';
      case PaymentMethodType.bankTransfer:
        return paymentMethod.bankName ?? 'Virement bancaire';
      case PaymentMethodType.cash:
        return 'Paiement en espèces';
    }
  }

  String _getDetails() {
    switch (paymentMethod.type) {
      case PaymentMethodType.mobileMoney:
        return paymentMethod.phoneNumber ?? 'Numéro non configuré';
      case PaymentMethodType.bankCard:
        return '****${paymentMethod.cardLastFourDigits}';
      case PaymentMethodType.bankTransfer:
        return paymentMethod.accountNumber ?? 'Compte non configuré';
      case PaymentMethodType.cash:
        return 'Paiement dans nos points de service';
    }
  }

  IconData _getMobileMoneyIcon(MobileMoneyProvider? provider) {
    switch (provider) {
      case MobileMoneyProvider.orangeMoney:
        return Icons.phone_android;
      case MobileMoneyProvider.moovMoney:
        return Icons.phone_android;
      case MobileMoneyProvider.mtnMoney:
        return Icons.phone_android;
      case MobileMoneyProvider.wave:
        return Icons.wifi;
      case MobileMoneyProvider.freeMoney:
        return Icons.phone_android;
      default:
        return Icons.phone_android;
    }
  }
}

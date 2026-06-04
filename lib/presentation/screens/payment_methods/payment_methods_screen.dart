import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_trace/core/constants/app_colors.dart';
import 'package:fin_trace/data/models/payment_method_model.dart';
import 'package:fin_trace/presentation/providers/payment_method_provider.dart';
import 'package:fin_trace/presentation/providers/firebase_auth_provider.dart';
import 'package:fin_trace/core/utils/app_snackbar.dart';

class PaymentMethodsScreen extends ConsumerStatefulWidget {
  const PaymentMethodsScreen({super.key});

  @override
  ConsumerState<PaymentMethodsScreen> createState() =>
      _PaymentMethodsScreenState();
}

class _PaymentMethodsScreenState extends ConsumerState<PaymentMethodsScreen> {
  @override
  Widget build(BuildContext context) {
    final paymentMethodsAsync = ref.watch(userPaymentMethodsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Moyens de paiement'),
        backgroundColor: AppColors.primaryColor,
        foregroundColor: Colors.white,
      ),
      body: paymentMethodsAsync.when(
        data: (paymentMethods) => _buildContent(paymentMethods),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(child: Text('Erreur: $error')),
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'payment_methods_fab',
        onPressed: () => _showAddPaymentMethodDialog(),
        icon: const Icon(Icons.add),
        label: const Text('Ajouter'),
        backgroundColor: AppColors.primaryColor,
      ),
    );
  }

  Widget _buildContent(List<PaymentMethodModel> paymentMethods) {
    if (paymentMethods.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.payment, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              'Aucun moyen de paiement',
              style: TextStyle(fontSize: 18, color: Colors.grey[600]),
            ),
            const SizedBox(height: 8),
            Text(
              'Ajoutez un moyen de paiement pour\nsouscrire à Premium',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: Colors.grey[500]),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: paymentMethods.length,
      itemBuilder: (context, index) {
        final paymentMethod = paymentMethods[index];
        return _buildPaymentMethodCard(paymentMethod);
      },
    );
  }

  Widget _buildPaymentMethodCard(PaymentMethodModel paymentMethod) {
    IconData icon;
    Color color;

    switch (paymentMethod.type) {
      case PaymentMethodType.mobileMoney:
        icon = Icons.phone_android;
        color = Colors.orange;
        break;
      case PaymentMethodType.bankCard:
        icon = Icons.credit_card;
        color = Colors.blue;
        break;
      case PaymentMethodType.bankTransfer:
        icon = Icons.account_balance;
        color = Colors.green;
        break;
      case PaymentMethodType.cash:
        icon = Icons.money;
        color = Colors.teal;
        break;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.1),
          child: Icon(icon, color: color),
        ),
        title: Text(
          paymentMethod.displayName,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(paymentMethod.name),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (paymentMethod.isDefault)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.green,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Par défaut',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            PopupMenuButton<String>(
              onSelected: (value) {
                switch (value) {
                  case 'default':
                    _setAsDefault(paymentMethod);
                    break;
                  case 'delete':
                    _deletePaymentMethod(paymentMethod);
                    break;
                }
              },
              itemBuilder: (context) => [
                if (!paymentMethod.isDefault)
                  const PopupMenuItem(
                    value: 'default',
                    child: Row(
                      children: [
                        Icon(Icons.check_circle, size: 20),
                        SizedBox(width: 8),
                        Text('Définir par défaut'),
                      ],
                    ),
                  ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete, size: 20, color: Colors.red),
                      SizedBox(width: 8),
                      Text('Supprimer', style: TextStyle(color: Colors.red)),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showAddPaymentMethodDialog() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => const AddPaymentMethodSheet(),
    );
  }

  Future<void> _setAsDefault(PaymentMethodModel paymentMethod) async {
    final authState = ref.read(firebaseAuthProvider);
    final user = authState.value;

    if (user == null) return;

    try {
      await ref
          .read(paymentMethodNotifierProvider(user.uid).notifier)
          .setDefaultPaymentMethod(paymentMethod.id);

      if (mounted) {
        AppSnackbar.showSuccess(context, 'Moyen de paiement par défaut défini');
      }
    } catch (e) {
      if (mounted) {
        AppSnackbar.showError(context, 'Erreur lors de la mise à jour');
      }
    }
  }

  Future<void> _deletePaymentMethod(PaymentMethodModel paymentMethod) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer le moyen de paiement'),
        content: Text(
          'Êtes-vous sûr de vouloir supprimer "${paymentMethod.name}" ?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final authState = ref.read(firebaseAuthProvider);
    final user = authState.value;

    if (user == null) return;

    try {
      await ref
          .read(paymentMethodNotifierProvider(user.uid).notifier)
          .deletePaymentMethod(paymentMethod.id);

      if (mounted) {
        AppSnackbar.showSuccess(context, 'Moyen de paiement supprimé');
      }
    } catch (e) {
      if (mounted) {
        AppSnackbar.showError(context, 'Erreur lors de la suppression');
      }
    }
  }
}

class AddPaymentMethodSheet extends ConsumerStatefulWidget {
  const AddPaymentMethodSheet({super.key});

  @override
  ConsumerState<AddPaymentMethodSheet> createState() =>
      _AddPaymentMethodSheetState();
}

class _AddPaymentMethodSheetState extends ConsumerState<AddPaymentMethodSheet> {
  final _formKey = GlobalKey<FormState>();
  PaymentMethodType _selectedType = PaymentMethodType.mobileMoney;
  MobileMoneyProvider? _selectedMobileMoneyProvider;

  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _cardNumberController = TextEditingController();
  final _cardHolderController = TextEditingController();
  final _bankNameController = TextEditingController();
  final _accountNumberController = TextEditingController();
  final _accountHolderController = TextEditingController();

  bool _isDefault = false;
  bool _isProcessing = false;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _cardNumberController.dispose();
    _cardHolderController.dispose();
    _bankNameController.dispose();
    _accountNumberController.dispose();
    _accountHolderController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Ajouter un moyen de paiement',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 24),
                DropdownButtonFormField<PaymentMethodType>(
                  value: _selectedType,
                  decoration: const InputDecoration(
                    labelText: 'Type de paiement',
                    border: OutlineInputBorder(),
                  ),
                  items: PaymentMethodType.values.map((type) {
                    return DropdownMenuItem(
                      value: type,
                      child: Text(_getPaymentTypeName(type)),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _selectedType = value);
                    }
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Nom du moyen de paiement',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Veuillez entrer un nom';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                if (_selectedType == PaymentMethodType.mobileMoney) ...[
                  DropdownButtonFormField<MobileMoneyProvider>(
                    value: _selectedMobileMoneyProvider,
                    decoration: const InputDecoration(
                      labelText: 'Opérateur',
                      border: OutlineInputBorder(),
                    ),
                    items: MobileMoneyProvider.values.map((provider) {
                      return DropdownMenuItem(
                        value: provider,
                        child: Text(_getMobileMoneyProviderName(provider)),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() => _selectedMobileMoneyProvider = value);
                    },
                    validator: (value) {
                      if (value == null) {
                        return 'Veuillez sélectionner un opérateur';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _phoneController,
                    decoration: const InputDecoration(
                      labelText: 'Numéro de téléphone',
                      border: OutlineInputBorder(),
                      prefixText: '+225 ',
                    ),
                    keyboardType: TextInputType.phone,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Veuillez entrer un numéro';
                      }
                      return null;
                    },
                  ),
                ] else if (_selectedType == PaymentMethodType.bankCard) ...[
                  TextFormField(
                    controller: _cardNumberController,
                    decoration: const InputDecoration(
                      labelText: '4 derniers chiffres',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                    maxLength: 4,
                    validator: (value) {
                      if (value == null || value.length != 4) {
                        return 'Veuillez entrer 4 chiffres';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _cardHolderController,
                    decoration: const InputDecoration(
                      labelText: 'Titulaire de la carte',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Veuillez entrer le nom du titulaire';
                      }
                      return null;
                    },
                  ),
                ] else if (_selectedType == PaymentMethodType.bankTransfer) ...[
                  TextFormField(
                    controller: _bankNameController,
                    decoration: const InputDecoration(
                      labelText: 'Nom de la banque',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Veuillez entrer le nom de la banque';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _accountNumberController,
                    decoration: const InputDecoration(
                      labelText: 'Numéro de compte',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Veuillez entrer le numéro de compte';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _accountHolderController,
                    decoration: const InputDecoration(
                      labelText: 'Titulaire du compte',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Veuillez entrer le nom du titulaire';
                      }
                      return null;
                    },
                  ),
                ],
                const SizedBox(height: 16),
                CheckboxListTile(
                  value: _isDefault,
                  onChanged: (value) {
                    setState(() => _isDefault = value ?? false);
                  },
                  title: const Text(
                    'Définir comme moyen de paiement par défaut',
                  ),
                  controlAffinity: ListTileControlAffinity.leading,
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isProcessing ? null : _handleSubmit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: _isProcessing
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.white,
                              ),
                            ),
                          )
                        : const Text('Ajouter'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _getPaymentTypeName(PaymentMethodType type) {
    switch (type) {
      case PaymentMethodType.mobileMoney:
        return 'Mobile Money';
      case PaymentMethodType.bankCard:
        return 'Carte bancaire';
      case PaymentMethodType.bankTransfer:
        return 'Virement bancaire';
      case PaymentMethodType.cash:
        return 'Espèces';
    }
  }

  String _getMobileMoneyProviderName(MobileMoneyProvider provider) {
    switch (provider) {
      case MobileMoneyProvider.orangeMoney:
        return 'Orange Money';
      case MobileMoneyProvider.moovMoney:
        return 'Moov Money';
      case MobileMoneyProvider.mtnMoney:
        return 'MTN Money';
      case MobileMoneyProvider.wave:
        return 'Wave';
      case MobileMoneyProvider.freeMoney:
        return 'Free Money';
    }
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    final authState = ref.read(firebaseAuthProvider);
    final user = authState.value;

    if (user == null) {
      AppSnackbar.showError(context, 'Vous devez être connecté');
      return;
    }

    setState(() => _isProcessing = true);

    try {
      final now = DateTime.now();
      final paymentMethod = PaymentMethodModel(
        id: '',
        userId: user.uid,
        type: _selectedType,
        name: _nameController.text,
        isDefault: _isDefault,
        isActive: true,
        createdAt: now,
        updatedAt: now,
        mobileMoneyProvider: _selectedType == PaymentMethodType.mobileMoney
            ? _selectedMobileMoneyProvider
            : null,
        phoneNumber: _selectedType == PaymentMethodType.mobileMoney
            ? '+225${_phoneController.text}'
            : null,
        cardLastFourDigits: _selectedType == PaymentMethodType.bankCard
            ? _cardNumberController.text
            : null,
        cardBrand: _selectedType == PaymentMethodType.bankCard ? 'Visa' : null,
        cardHolderName: _selectedType == PaymentMethodType.bankCard
            ? _cardHolderController.text
            : null,
        bankName: _selectedType == PaymentMethodType.bankTransfer
            ? _bankNameController.text
            : null,
        accountNumber: _selectedType == PaymentMethodType.bankTransfer
            ? _accountNumberController.text
            : null,
        accountHolderName: _selectedType == PaymentMethodType.bankTransfer
            ? _accountHolderController.text
            : null,
      );

      await ref
          .read(paymentMethodNotifierProvider(user.uid).notifier)
          .addPaymentMethod(paymentMethod);

      if (mounted) {
        Navigator.pop(context);
        AppSnackbar.showSuccess(context, 'Moyen de paiement ajouté');
      }
    } catch (e) {
      if (mounted) {
        AppSnackbar.showError(context, 'Erreur lors de l\'ajout');
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }
}

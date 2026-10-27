import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_trace/core/constants/app_colors.dart';
import 'package:fin_trace/core/utils/app_snackbar.dart';
import 'package:fin_trace/data/models/mobile_money_account.dart';
import 'package:fin_trace/data/models/mobile_money_provider.dart';
import 'package:fin_trace/presentation/providers/firebase_auth_provider.dart';
import 'package:fin_trace/presentation/providers/mobile_money_provider.dart';
import 'package:fin_trace/presentation/screens/mobile_money/mobile_money_management_screen.dart';

/// Ajout d'un compte Mobile Money dans FinTrace.
///
/// Cette vue utilise uniquement l'API FinTrace authentifiée. Elle ne lance pas
/// de connexion opérateur, d'OTP fournisseur ni de paiement réel : ces
/// connecteurs restent en attente d'intégration côté backend.
class MobileMoneyConnectionScreen extends ConsumerStatefulWidget {
  const MobileMoneyConnectionScreen({super.key});

  @override
  ConsumerState<MobileMoneyConnectionScreen> createState() =>
      _MobileMoneyConnectionScreenState();
}

class _MobileMoneyConnectionScreenState
    extends ConsumerState<MobileMoneyConnectionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  final _balanceController = TextEditingController(text: '0');
  final _accountNameController = TextEditingController();
  MobileMoneyProvider? _selectedProvider;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _phoneController.dispose();
    _balanceController.dispose();
    _accountNameController.dispose();
    super.dispose();
  }

  Future<void> _createAccount() async {
    final formIsValid = _formKey.currentState?.validate() ?? false;
    if (!formIsValid || _selectedProvider == null) {
      if (_selectedProvider == null) {
        AppSnackbar.showError(context, 'Veuillez sélectionner un opérateur');
      }
      return;
    }

    final userId = ref
        .read(firebaseAuthProvider)
        .maybeWhen(data: (user) => user?.uid, orElse: () => null);
    if (userId == null) {
      AppSnackbar.showError(context, 'Utilisateur non connecté');
      return;
    }

    final initialBalance = double.parse(
      _balanceController.text.trim().replaceAll(',', '.'),
    );
    setState(() => _isSubmitting = true);

    try {
      final now = DateTime.now();
      final account = MobileMoneyAccount(
        id: '',
        userId: userId,
        provider: _selectedProvider!,
        phoneNumber: _phoneController.text.trim(),
        accountName: _accountNameController.text.trim(),
        currentBalance: initialBalance,
        createdAt: now,
        updatedAt: now,
      );

      final createdAccount = await ref
          .read(mobileMoneyNotifierProvider.notifier)
          .connectAccount(
            userId: userId,
            account: account,
            initialBalance: initialBalance,
          );

      if (!mounted) return;
      if (createdAccount == null) {
        AppSnackbar.showError(
          context,
          'Impossible d’ajouter le compte. Vérifiez les informations saisies.',
        );
        return;
      }

      AppSnackbar.showSuccess(context, 'Compte Mobile Money ajouté');
      Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _openAccountManagement() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const MobileMoneyManagementScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ajouter un compte Mobile Money')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildIntegrationNotice(),
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: _openAccountManagement,
                icon: const Icon(Icons.account_balance_wallet_outlined),
                label: const Text('Voir mes comptes et transactions'),
              ),
              const SizedBox(height: 28),
              const Text(
                'Informations du compte',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              const Text(
                'Opérateur',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              _buildProviderSelector(),
              const SizedBox(height: 20),
              TextFormField(
                controller: _accountNameController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Nom du compte',
                  hintText: 'Ex. Mon compte Orange',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.label_outline),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Veuillez renseigner un nom';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9+() .-]')),
                ],
                decoration: const InputDecoration(
                  labelText: 'Numéro de téléphone',
                  hintText: '+225 07 00 00 00 00',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
                validator: (value) {
                  final phone = value?.trim() ?? '';
                  final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
                  if (digits.length < 8) {
                    return 'Veuillez renseigner un numéro valide';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _balanceController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                ],
                decoration: const InputDecoration(
                  labelText: 'Solde initial (FCFA)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.account_balance_wallet_outlined),
                ),
                validator: (value) {
                  final normalized = (value ?? '').trim().replaceAll(',', '.');
                  final balance = double.tryParse(normalized);
                  if (balance == null || balance < 0) {
                    return 'Veuillez renseigner un montant positif ou nul';
                  }
                  return null;
                },
                onChanged: (value) {
                  if (value.contains(',')) {
                    _balanceController.value = _balanceController.value
                        .copyWith(
                          text: value.replaceAll(',', '.'),
                          selection: TextSelection.collapsed(
                            offset: value.length,
                          ),
                        );
                  }
                },
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: _isSubmitting ? null : _createAccount,
                icon: _isSubmitting
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.add_link),
                label: Text(
                  _isSubmitting ? 'Ajout en cours...' : 'Ajouter le compte',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIntegrationNotice() {
    return Card(
      color: Colors.orange.shade50,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.info_outline, color: Colors.orange.shade800),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Vous pouvez enregistrer votre compte dans FinTrace et consulter ses données personnelles. La connexion opérateur, la vérification SMS/OTP, la synchronisation automatique et les transactions réelles restent désactivées jusqu’à l’intégration sécurisée des fournisseurs.',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProviderSelector() {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: MobileMoneyProvider.values.map((provider) {
        final selected = _selectedProvider == provider;
        final color = Color(
          int.parse(provider.brandColor.replaceFirst('#', '0xFF')),
        );
        return ChoiceChip(
          selected: selected,
          label: Text(provider.displayName),
          selectedColor: color,
          labelStyle: TextStyle(
            color: selected ? Colors.white : Colors.black87,
          ),
          onSelected: (_) => setState(() => _selectedProvider = provider),
        );
      }).toList(),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_trace/data/models/subscription_model.dart';
import 'package:fin_trace/data/services/manual_payment_service.dart';
import 'package:fin_trace/core/constants/app_colors.dart';

class ManualPaymentScreen extends ConsumerStatefulWidget {
  final SubscriptionPlan plan;
  final bool isYearly;

  const ManualPaymentScreen({
    super.key,
    required this.plan,
    required this.isYearly,
  });

  @override
  ConsumerState<ManualPaymentScreen> createState() =>
      _ManualPaymentScreenState();
}

class _ManualPaymentScreenState extends ConsumerState<ManualPaymentScreen> {
  final ManualPaymentService _paymentService = ManualPaymentService();
  final TextEditingController _transactionIdController = TextEditingController();
  String? _selectedOperator;
  bool _isLoading = false;

  @override
  void dispose() {
    _transactionIdController.dispose();
    super.dispose();
  }

  Future<void> _copyToClipboard(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Numéro copié !'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _submitPayment() async {
    if (_selectedOperator == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez sélectionner un opérateur')),
      );
      return;
    }

    if (_transactionIdController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez saisir votre numéro de transaction')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // TODO: Récupérer l'ID utilisateur depuis Firebase Auth
      final userId = 'USER_ID_HERE'; // À remplacer

      await _paymentService.createPendingSubscription(
        userId: userId,
        plan: widget.plan,
        isYearly: widget.isYearly,
        operator: _selectedOperator!,
        transactionId: _transactionIdController.text.trim(),
      );

      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Demande envoyée'),
            content: const Text(
              'Votre demande d\'activation a été envoyée. Vous recevrez une notification une fois votre paiement validé.',
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  Navigator.of(context).pop();
                },
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e')),
        );
      }
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final price = widget.isYearly ? widget.plan.yearlyPrice : widget.plan.monthlyPrice;
    final period = widget.isYearly ? 'an' : 'mois';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Paiement Mobile Money'),
        backgroundColor: AppColors.primaryColor,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Récapitulatif du plan
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.primaryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.primaryColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Plan ${widget.plan.name}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '$price FCFA / $period',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryColor,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Instructions
            const Text(
              'Instructions de paiement :',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              '1. Sélectionnez votre opérateur Mobile Money\n'
              '2. Effectuez le transfert vers le numéro affiché\n'
              '3. Saisissez le numéro de transaction reçu\n'
              '4. Cliquez sur "Valider le paiement"',
              style: TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 24),

            // Sélection de l'opérateur
            const Text(
              'Sélectionnez votre opérateur :',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),

            ...ManualPaymentService.mobileMoneyNumbers.entries.map((entry) {
              final operator = entry.key;
              final number = entry.value;
              final isSelected = _selectedOperator == operator;

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.primaryColor.withValues(alpha: 0.1)
                      : Colors.grey[100],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected ? AppColors.primaryColor : Colors.grey[300]!,
                  ),
                ),
                child: ListTile(
                  leading: Radio<String>(
                    value: operator,
                    groupValue: _selectedOperator,
                    onChanged: (value) {
                      setState(() {
                        _selectedOperator = value;
                      });
                    },
                  ),
                  title: Text(
                    operator,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(number),
                  trailing: IconButton(
                    icon: const Icon(Icons.copy),
                    onPressed: () => _copyToClipboard(number),
                    tooltip: 'Copier le numéro',
                  ),
                ),
              );
            }).toList(),

            const SizedBox(height: 24),

            // Champ numéro de transaction
            const Text(
              'Numéro de transaction :',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _transactionIdController,
              decoration: InputDecoration(
                hintText: 'Ex: 1234567890',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                prefixIcon: const Icon(Icons.receipt_long),
              ),
              keyboardType: TextInputType.text,
            ),
            const SizedBox(height: 8),
            const Text(
              'Saisissez le numéro de transaction que vous avez reçu après le transfert.',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 24),

            // Bouton de validation
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _submitPayment,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text(
                        'Valider le paiement',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 16),

            // Note
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.orange),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, color: Colors.orange),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Votre souscription sera activée après validation manuelle. Vous recevrez une notification.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.orange[900],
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
  }
}

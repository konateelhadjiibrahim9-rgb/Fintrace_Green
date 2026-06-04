import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_trace/data/models/payment_method_model.dart';
import 'package:fin_trace/presentation/providers/subscription_provider.dart';

import 'package:fin_trace/core/constants/app_colors.dart';

class AddPaymentMethodScreen extends ConsumerStatefulWidget {
  const AddPaymentMethodScreen({super.key});

  @override
  ConsumerState<AddPaymentMethodScreen> createState() =>
      _AddPaymentMethodScreenState();
}

class _AddPaymentMethodScreenState
    extends ConsumerState<AddPaymentMethodScreen> {
  PaymentMethodType? _selectedType;

  // Mobile Money
  final TextEditingController _mobileMoneyNameController =
      TextEditingController();
  MobileMoneyProvider? _selectedMobileMoneyProvider;
  final TextEditingController _phoneNumberController = TextEditingController();
  bool _isDefaultMobileMoney = false;

  // Carte bancaire
  final TextEditingController _cardNameController = TextEditingController();
  final TextEditingController _cardNumberController = TextEditingController();
  final TextEditingController _cardHolderNameController =
      TextEditingController();
  final TextEditingController _cardExpiryController = TextEditingController();
  final TextEditingController _cardCVVController = TextEditingController();
  bool _isDefaultCard = false;

  // Virement bancaire
  final TextEditingController _bankNameController = TextEditingController();
  final TextEditingController _accountNumberController =
      TextEditingController();
  final TextEditingController _accountHolderNameController =
      TextEditingController();
  bool _isDefaultBank = false;

  @override
  void dispose() {
    _mobileMoneyNameController.dispose();
    _phoneNumberController.dispose();
    _cardNameController.dispose();
    _cardNumberController.dispose();
    _cardHolderNameController.dispose();
    _cardExpiryController.dispose();
    _cardCVVController.dispose();
    _bankNameController.dispose();
    _accountNumberController.dispose();
    _accountHolderNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: _buildModernAppBar(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Sélection du type de paiement
            _buildPaymentTypeSelection(),

            const SizedBox(height: 28),

            // Formulaire spécifique selon le type
            if (_selectedType != null) _buildSpecificForm(),

            const SizedBox(height: 28),

            // Bouton d'ajout
            if (_selectedType != null) _buildAddButton(),
          ],
        ),
      ),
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
              Icons.add_card,
              color: AppColors.primaryColor,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Nouvelle méthode',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[800],
                ),
              ),
              Text(
                'Ajoutez un moyen de paiement',
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentTypeSelection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 4,
              height: 20,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.primaryColor, AppColors.accentColor],
                ),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'Type de paiement',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.grey[800],
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),

        Row(
          children: [
            Expanded(
              child: _buildPaymentTypeCard(
                type: PaymentMethodType.mobileMoney,
                icon: Icons.phone_android,
                title: 'Mobile Money',
                color: Colors.green,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildPaymentTypeCard(
                type: PaymentMethodType.bankCard,
                icon: Icons.credit_card,
                title: 'Carte bancaire',
                color: Colors.blue,
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        Row(
          children: [
            Expanded(
              child: _buildPaymentTypeCard(
                type: PaymentMethodType.bankTransfer,
                icon: Icons.account_balance,
                title: 'Virement',
                color: Colors.purple,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildPaymentTypeCard(
                type: PaymentMethodType.cash,
                icon: Icons.money,
                title: 'Espèces',
                color: Colors.orange,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPaymentTypeCard({
    required PaymentMethodType type,
    required IconData icon,
    required String title,
    required Color color,
  }) {
    final isSelected = _selectedType == type;

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedType = type;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? color.withValues(alpha: 0.1) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? color : Colors.grey[200]!,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: isSelected
                  ? color.withValues(alpha: 0.2)
                  : Colors.black.withValues(alpha: 0.05),
              blurRadius: isSelected ? 12 : 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Icon(icon, size: 28, color: isSelected ? color : Colors.grey[600]),
            const SizedBox(height: 8),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: isSelected ? color : Colors.grey[700],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSpecificForm() {
    switch (_selectedType) {
      case PaymentMethodType.mobileMoney:
        return _buildMobileMoneyForm();
      case PaymentMethodType.bankCard:
        return _buildBankCardForm();
      case PaymentMethodType.bankTransfer:
        return _buildBankTransferForm();
      case PaymentMethodType.cash:
        return _buildCashForm();
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildMobileMoneyForm() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.green.withValues(alpha: 0.3)),
        boxShadow: [
          BoxShadow(
            color: Colors.green.withValues(alpha: 0.1),
            blurRadius: 15,
            offset: const Offset(0, 5),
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
                  color: Colors.green.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.phone_android,
                  color: Colors.green[700],
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'Informations Mobile Money',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[800],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Nom du compte
          TextField(
            controller: _mobileMoneyNameController,
            decoration: InputDecoration(
              labelText: 'Nom du compte',
              hintText: 'Ex: Mon Orange Money',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.green),
              ),
              prefixIcon: Icon(
                Icons.account_balance_wallet,
                color: Colors.green,
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Fournisseur
          DropdownButtonFormField<MobileMoneyProvider>(
            value: _selectedMobileMoneyProvider,
            decoration: InputDecoration(
              labelText: 'Fournisseur',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              prefixIcon: Icon(Icons.business, color: Colors.green),
            ),
            items: MobileMoneyProvider.values.map((provider) {
              return DropdownMenuItem(
                value: provider,
                child: Text(_getMobileMoneyProviderName(provider)),
              );
            }).toList(),
            onChanged: (value) {
              setState(() {
                _selectedMobileMoneyProvider = value;
              });
            },
          ),

          const SizedBox(height: 16),

          // Numéro de téléphone
          TextField(
            controller: _phoneNumberController,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(
              labelText: 'Numéro de téléphone',
              hintText: 'Ex: 770123456',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.green),
              ),
              prefixIcon: Icon(Icons.phone, color: Colors.green),
              prefixText: '+221 ',
            ),
          ),

          const SizedBox(height: 16),

          // Par défaut
          Container(
            decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: BorderRadius.circular(12),
            ),
            child: CheckboxListTile(
              title: Text(
                'Définir comme méthode par défaut',
                style: TextStyle(fontSize: 14, color: Colors.grey[700]),
              ),
              value: _isDefaultMobileMoney,
              onChanged: (value) {
                setState(() {
                  _isDefaultMobileMoney = value ?? false;
                });
              },
              controlAffinity: ListTileControlAffinity.leading,
              activeColor: AppColors.primaryColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBankCardForm() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.blue.withValues(alpha: 0.3)),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withValues(alpha: 0.1),
            blurRadius: 15,
            offset: const Offset(0, 5),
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
                  color: Colors.blue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.credit_card,
                  color: Colors.blue[700],
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'Informations de la carte',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[800],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Nom de la carte
          TextField(
            controller: _cardNameController,
            decoration: InputDecoration(
              labelText: 'Nom de la carte',
              hintText: 'Ex: Carte Visa personnelle',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              prefixIcon: Icon(Icons.badge_outlined, color: Colors.blue),
            ),
          ),

          const SizedBox(height: 16),

          // Numéro de carte
          TextField(
            controller: _cardNumberController,
            keyboardType: TextInputType.number,
            maxLength: 19,
            decoration: InputDecoration(
              labelText: 'Numéro de carte',
              hintText: 'XXXX XXXX XXXX XXXX',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              prefixIcon: Icon(Icons.credit_card, color: Colors.blue),
              counterText: '',
            ),
            onChanged: (value) {
              final formatted = _formatCardNumber(value);
              _cardNumberController.value = TextEditingValue(
                text: formatted,
                selection: TextSelection.collapsed(offset: formatted.length),
              );
            },
          ),

          const SizedBox(height: 16),

          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _cardExpiryController,
                  keyboardType: TextInputType.number,
                  maxLength: 5,
                  decoration: InputDecoration(
                    labelText: 'Expiration',
                    hintText: 'MM/AA',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    prefixIcon: Icon(
                      Icons.calendar_today,
                      color: Colors.blue,
                      size: 18,
                    ),
                    counterText: '',
                  ),
                  onChanged: (value) {
                    final formatted = _formatExpiryDate(value);
                    _cardExpiryController.value = TextEditingValue(
                      text: formatted,
                      selection: TextSelection.collapsed(
                        offset: formatted.length,
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: TextField(
                  controller: _cardCVVController,
                  keyboardType: TextInputType.number,
                  maxLength: 3,
                  decoration: InputDecoration(
                    labelText: 'CVV',
                    hintText: '123',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    prefixIcon: Icon(
                      Icons.lock_outline,
                      color: Colors.blue,
                      size: 18,
                    ),
                    counterText: '',
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Nom du titulaire
          TextField(
            controller: _cardHolderNameController,
            decoration: InputDecoration(
              labelText: 'Nom du titulaire',
              hintText: 'Ex: JEAN DUPONT',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              prefixIcon: Icon(Icons.person_outline, color: Colors.blue),
            ),
          ),

          const SizedBox(height: 16),

          // Par défaut
          Container(
            decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: BorderRadius.circular(12),
            ),
            child: CheckboxListTile(
              title: Text(
                'Définir comme méthode par défaut',
                style: TextStyle(fontSize: 14, color: Colors.grey[700]),
              ),
              value: _isDefaultCard,
              onChanged: (value) {
                setState(() {
                  _isDefaultCard = value ?? false;
                });
              },
              controlAffinity: ListTileControlAffinity.leading,
              activeColor: AppColors.primaryColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBankTransferForm() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.purple.withValues(alpha: 0.3)),
        boxShadow: [
          BoxShadow(
            color: Colors.purple.withValues(alpha: 0.1),
            blurRadius: 15,
            offset: const Offset(0, 5),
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
                  color: Colors.purple.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.account_balance,
                  color: Colors.purple[700],
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'Informations bancaires',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[800],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Nom de la banque
          TextField(
            controller: _bankNameController,
            decoration: InputDecoration(
              labelText: 'Nom de la banque',
              hintText: 'Ex: BICIS, SGBCI',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              prefixIcon: Icon(Icons.business, color: Colors.purple),
            ),
          ),

          const SizedBox(height: 16),

          // Numéro de compte
          TextField(
            controller: _accountNumberController,
            decoration: InputDecoration(
              labelText: 'Numéro de compte',
              hintText: 'Ex: 12345678901234567890',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              prefixIcon: Icon(
                Icons.account_balance_wallet,
                color: Colors.purple,
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Nom du titulaire
          TextField(
            controller: _accountHolderNameController,
            decoration: InputDecoration(
              labelText: 'Nom du titulaire',
              hintText: 'Ex: JEAN DUPONT',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              prefixIcon: Icon(Icons.person_outline, color: Colors.purple),
            ),
          ),

          const SizedBox(height: 16),

          // Par défaut
          Container(
            decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: BorderRadius.circular(12),
            ),
            child: CheckboxListTile(
              title: Text(
                'Définir comme méthode par défaut',
                style: TextStyle(fontSize: 14, color: Colors.grey[700]),
              ),
              value: _isDefaultBank,
              onChanged: (value) {
                setState(() {
                  _isDefaultBank = value ?? false;
                });
              },
              controlAffinity: ListTileControlAffinity.leading,
              activeColor: AppColors.primaryColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCashForm() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
        boxShadow: [
          BoxShadow(
            color: Colors.orange.withValues(alpha: 0.1),
            blurRadius: 15,
            offset: const Offset(0, 5),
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
                  color: Colors.orange.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.money, color: Colors.orange[700], size: 20),
              ),
              const SizedBox(width: 12),
              Text(
                'Paiement en espèces',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[800],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.orange[50],
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, color: Colors.orange[700], size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Le paiement en espèces peut être effectué dans nos points de service partenaires.',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[700],
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          Text(
            'Points de paiement disponibles:',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Colors.grey[700],
            ),
          ),
          const SizedBox(height: 12),

          _buildCashPaymentPoint(
            'Dakar - Plateau',
            'Avenue Léopold Sédar Senghor',
          ),
          _buildCashPaymentPoint('Dakar - Médina', 'Rue Blanchot'),
          _buildCashPaymentPoint('Dakar - Sicap', 'Liberté 6'),
        ],
      ),
    );
  }

  Widget _buildCashPaymentPoint(String title, String address) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Row(
        children: [
          Icon(Icons.location_on, size: 18, color: Colors.orange),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey[800],
                  ),
                ),
                Text(
                  address,
                  style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _addPaymentMethod,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryColor,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          elevation: 4,
          shadowColor: AppColors.primaryColor.withValues(alpha: 0.4),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.add, size: 20),
            const SizedBox(width: 8),
            const Text(
              'Ajouter la méthode',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ],
        ),
      ),
    );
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

  String _formatCardNumber(String value) {
    final cleaned = value.replaceAll(RegExp(r'[^0-9]'), '');
    final chunks = <String>[];
    for (int i = 0; i < cleaned.length; i += 4) {
      chunks.add(cleaned.substring(i, (i + 4).clamp(0, cleaned.length)));
    }
    return chunks.join(' ');
  }

  String _formatExpiryDate(String value) {
    final cleaned = value.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleaned.length >= 2) {
      return '${cleaned.substring(0, 2)}/${cleaned.substring(2, 4)}';
    }
    return cleaned;
  }

  void _addPaymentMethod() async {
    if (_selectedType == null) return;

    try {
      final paymentService = ref.read(paymentServiceProvider);
      final firebaseService = ref.read(firebaseServiceProvider);
      final currentUser = firebaseService.currentUser;

      if (currentUser == null) return;

      Map<String, dynamic>? additionalData;
      bool isDefault = false;
      String name = '';

      switch (_selectedType!) {
        case PaymentMethodType.mobileMoney:
          if (_mobileMoneyNameController.text.isEmpty ||
              _selectedMobileMoneyProvider == null ||
              _phoneNumberController.text.isEmpty) {
            _showError('Veuillez remplir tous les champs Mobile Money');
            return;
          }
          name = _mobileMoneyNameController.text;
          isDefault = _isDefaultMobileMoney;
          additionalData = {
            'mobileMoneyProvider': _selectedMobileMoneyProvider,
            'phoneNumber': _phoneNumberController.text,
          };
          break;

        case PaymentMethodType.bankCard:
          if (_cardNameController.text.isEmpty ||
              _cardNumberController.text.isEmpty ||
              _cardHolderNameController.text.isEmpty ||
              _cardExpiryController.text.isEmpty) {
            _showError('Veuillez remplir tous les champs de la carte');
            return;
          }
          name = _cardNameController.text;
          isDefault = _isDefaultCard;
          additionalData = {
            'cardLastFourDigits': _cardNumberController.text.split(' ').last,
            'cardBrand': _detectCardBrand(_cardNumberController.text),
            'cardHolderName': _cardHolderNameController.text,
            'cardExpiryDate': _parseExpiryDate(_cardExpiryController.text),
          };
          break;

        case PaymentMethodType.bankTransfer:
          if (_bankNameController.text.isEmpty ||
              _accountNumberController.text.isEmpty ||
              _accountHolderNameController.text.isEmpty) {
            _showError('Veuillez remplir tous les champs bancaires');
            return;
          }
          name = 'Virement ${_bankNameController.text}';
          isDefault = _isDefaultBank;
          additionalData = {
            'bankName': _bankNameController.text,
            'accountNumber': _accountNumberController.text,
            'accountHolderName': _accountHolderNameController.text,
          };
          break;

        case PaymentMethodType.cash:
          name = 'Paiement en espèces';
          isDefault = false;
          break;
      }

      final paymentMethod = await paymentService.addPaymentMethod(
        userId: currentUser.uid,
        type: _selectedType!,
        name: name,
        isDefault: isDefault,
        additionalData: additionalData,
      );

      if (mounted) {
        Navigator.of(context).pop(paymentMethod);
      }
    } catch (e) {
      _showError('Erreur: $e');
    }
  }

  String _detectCardBrand(String cardNumber) {
    final cleaned = cardNumber.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleaned.startsWith('4')) return 'Visa';
    if (cleaned.startsWith('5')) return 'Mastercard';
    if (cleaned.startsWith('3')) return 'American Express';
    return 'Carte';
  }

  DateTime? _parseExpiryDate(String expiry) {
    try {
      final parts = expiry.split('/');
      if (parts.length == 2) {
        final month = int.parse(parts[0]);
        final year = 2000 + int.parse(parts[1]);
        return DateTime(year, month);
      }
    } catch (e) {
      // Erreur de parsing
    }
    return null;
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }
}

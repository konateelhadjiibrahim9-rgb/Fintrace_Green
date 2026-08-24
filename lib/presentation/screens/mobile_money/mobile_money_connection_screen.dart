import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_trace/core/constants/app_colors.dart';
import 'package:fin_trace/core/utils/app_snackbar.dart';
import 'package:fin_trace/data/models/mobile_money_provider.dart';
import 'package:fin_trace/data/models/mobile_money_account.dart';
import 'package:fin_trace/presentation/providers/firebase_auth_provider.dart';
import 'package:fin_trace/presentation/providers/mobile_money_provider.dart';
import 'package:fin_trace/presentation/providers/mobile_money_verification_provider.dart';
import 'package:fin_trace/presentation/providers/uniqueness_provider.dart';
import 'package:fin_trace/data/services/payment_integration_status.dart';

class MobileMoneyConnectionScreen extends ConsumerStatefulWidget {
  const MobileMoneyConnectionScreen({super.key});

  @override
  ConsumerState<MobileMoneyConnectionScreen> createState() =>
      _MobileMoneyConnectionScreenState();
}

class _MobileMoneyConnectionScreenState
    extends ConsumerState<MobileMoneyConnectionScreen> {
  MobileMoneyProvider? _selectedProvider;
  final _phoneController = TextEditingController();
  final _balanceController = TextEditingController();
  final _accountNameController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  final _otpControllers = List<TextEditingController>.generate(
    6,
    (index) => TextEditingController(),
  );
  final _otpFocusNodes = List<FocusNode>.generate(6, (index) => FocusNode());
  bool _isLoading = false;
  bool _showOtpDialog = false;
  int _resendTimer = 0;

  @override
  void dispose() {
    _phoneController.dispose();
    _balanceController.dispose();
    _accountNameController.dispose();
    for (var controller in _otpControllers) {
      controller.dispose();
    }
    for (var node in _otpFocusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  /// Initialise la vérification par SMS avant création du compte
  Future<void> _initiateVerification() async {
    if (!_formKey.currentState!.validate() || _selectedProvider == null) {
      return;
    }

    final authState = ref.read(firebaseAuthProvider);
    final userId = authState.maybeWhen(
      data: (user) => user?.uid,
      orElse: () => null,
    );

    if (userId == null) {
      AppSnackbar.showError(context, 'Utilisateur non connecté');
      return;
    }

    final phoneNumber = _phoneController.text.trim();

    // Vérifier l'unicité du numéro de téléphone
    final uniquenessState = ref.read(uniquenessProvider);
    if (uniquenessState.isPhoneTaken(phoneNumber)) {
      AppSnackbar.showError(context, 'Ce numéro de téléphone est déjà utilisé');
      return;
    }

    setState(() => _isLoading = true);

    final initialBalance = double.tryParse(_balanceController.text) ?? 0.0;

    // Préparer les données du compte
    final accountData = {
      'accountName': _accountNameController.text.trim(),
      'initialBalance': initialBalance,
      'currency': 'XOF',
      'createdAt': DateTime.now().toIso8601String(),
    };

    // Envoyer le code de vérification
    final verificationNotifier = ref.read(
      mobileMoneyVerificationProvider.notifier,
    );
    
    // Obtenir le token Firebase pour l'authentification
    final firebaseAuth = ref.read(firebaseAuthProvider);
    final idToken = await firebaseAuth.maybeWhen(
      data: (user) async => user != null ? await user.getIdToken() : null,
      orElse: () => null,
    );
    
    final result = await verificationNotifier.sendVerificationCode(
      userId: userId,
      phoneNumber: phoneNumber,
      provider: _selectedProvider!.backendName,
      accountData: accountData,
      idToken: idToken,
    );

    setState(() => _isLoading = false);

    if (!mounted) return;

    if (result.success) {
      setState(() => _showOtpDialog = true);
      _startResendTimer();
      AppSnackbar.showSuccess(context, result.message);
    } else {
      AppSnackbar.showError(context, result.message);
    }
  }

  /// Démarre le timer pour le renvoi du code
  void _startResendTimer() {
    setState(() => _resendTimer = 60);
    Future.doWhile(() async {
      await Future.delayed(const Duration(seconds: 1));
      if (!mounted) return false;
      setState(() {
        if (_resendTimer > 0) _resendTimer--;
      });
      return _resendTimer > 0;
    });
  }

  /// Vérifie le code OTP saisi et crée le compte
  Future<void> _verifyAndCreateAccount() async {
    final code = _otpControllers.map((c) => c.text).join();
    if (code.length != 6) {
      AppSnackbar.showError(
        context,
        'Veuillez entrer le code complet à 6 chiffres',
      );
      return;
    }

    setState(() => _isLoading = true);

    final verificationNotifier = ref.read(
      mobileMoneyVerificationProvider.notifier,
    );
    
    // Obtenir le token Firebase pour l'authentification
    final firebaseAuth = ref.read(firebaseAuthProvider);
    final idToken = await firebaseAuth.maybeWhen(
      data: (user) async => user != null ? await user.getIdToken() : null,
      orElse: () => null,
    );
    
    final result = await verificationNotifier.verifyCode(code: code, idToken: idToken);

    if (!mounted) return;

    if (result.success) {
      // Code vérifié, créer le compte
      await _createAccount();
    } else {
      setState(() => _isLoading = false);
      AppSnackbar.showError(context, result.message);
      // Effacer les champs si max tentatives atteint
      if (result.data?['remainingAttempts'] == 0) {
        for (var controller in _otpControllers) {
          controller.clear();
        }
      }
    }
  }

  /// Crée le compte Mobile Money après vérification réussie
  Future<void> _createAccount() async {
    final authState = ref.read(firebaseAuthProvider);
    final userId = authState.maybeWhen(
      data: (user) => user?.uid,
      orElse: () => null,
    );

    if (userId == null) {
      setState(() => _isLoading = false);
      AppSnackbar.showError(context, 'Utilisateur non connecté');
      return;
    }

    final initialBalance = double.tryParse(_balanceController.text) ?? 0.0;

    final account = MobileMoneyAccount(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: userId,
      provider: _selectedProvider!,
      phoneNumber: _phoneController.text.trim(),
      accountName: _accountNameController.text.trim(),
      currentBalance: initialBalance,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    final notifier = ref.read(mobileMoneyNotifierProvider.notifier);
    final result = await notifier.connectAccount(
      userId: userId,
      account: account,
      initialBalance: initialBalance,
    );

    setState(() => _isLoading = false);

    if (!mounted) return;

    if (result != null) {
      AppSnackbar.showSuccess(
        context,
        'Compte ${_selectedProvider!.displayName} créé et vérifié avec succès!',
      );
      Navigator.of(context).pop();
    } else {
      AppSnackbar.showError(
        context,
        'Échec de la création du compte. Veuillez réessayer.',
      );
    }
  }

  /// Renvoie le code OTP
  Future<void> _resendCode() async {
    if (_resendTimer > 0) return;

    setState(() => _isLoading = true);

    final verificationNotifier = ref.read(
      mobileMoneyVerificationProvider.notifier,
    );
    
    // Obtenir le token Firebase pour l'authentification
    final firebaseAuth = ref.read(firebaseAuthProvider);
    final idToken = await firebaseAuth.maybeWhen(
      data: (user) async => user != null ? await user.getIdToken() : null,
      orElse: () => null,
    );
    
    final result = await verificationNotifier.resendCode(idToken: idToken);

    setState(() => _isLoading = false);

    if (!mounted) return;

    if (result.success) {
      _startResendTimer();
      AppSnackbar.showSuccess(context, result.message);
    } else {
      AppSnackbar.showError(context, result.message);
    }
  }

  /// Annule la vérification
  void _cancelVerification() {
    setState(() => _showOtpDialog = false);
    for (var controller in _otpControllers) {
      controller.clear();
    }
    ref.read(mobileMoneyVerificationProvider.notifier).reset();
  }

  @override
  Widget build(BuildContext context) {
    if (!PaymentIntegrations.isOperational(PaymentIntegrations.mobileMoney)) {
      return Scaffold(
        appBar: AppBar(title: const Text('Mobile Money')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.pending_actions_outlined, size: 48),
                SizedBox(height: 16),
                Text(
                  'Connexion Mobile Money en attente',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 8),
                Text(
                  'Cette fonctionnalité est préparée, mais aucune connexion opérateur, vérification SMS ou transaction n’est disponible pour le moment.',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      );
    }
    return Stack(
      children: [
        Scaffold(
          appBar: AppBar(
            title: const Text('Connecter Mobile Money'),
            elevation: 0,
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Sélectionnez votre opérateur',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: MobileMoneyProvider.values.map((provider) {
                      final isSelected = _selectedProvider == provider;
                      return GestureDetector(
                        onTap: () =>
                            setState(() => _selectedProvider = provider),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? Color(
                                    int.parse(
                                      provider.brandColor.replaceFirst(
                                        '#',
                                        '0xFF',
                                      ),
                                    ),
                                  )
                                : Colors.grey[200],
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSelected
                                  ? Color(
                                      int.parse(
                                        provider.brandColor.replaceFirst(
                                          '#',
                                          '0xFF',
                                        ),
                                      ),
                                    )
                                  : Colors.grey[300]!,
                              width: 2,
                            ),
                          ),
                          child: Text(
                            provider.displayName,
                            style: TextStyle(
                              color: isSelected ? Colors.white : Colors.black87,
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 32),
                  TextFormField(
                    controller: _accountNameController,
                    decoration: const InputDecoration(
                      labelText: 'Nom du compte',
                      hintText: 'Ex: Mon compte Orange',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.label),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Veuillez entrer un nom pour ce compte';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _phoneController,
                    decoration: const InputDecoration(
                      labelText: 'Numéro de téléphone',
                      hintText: '+225 XX XX XX XX XX',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.phone),
                    ),
                    keyboardType: TextInputType.phone,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Veuillez entrer votre numéro';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _balanceController,
                    decoration: const InputDecoration(
                      labelText: 'Solde initial',
                      hintText: '0.00',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.account_balance_wallet),
                      suffixText: 'FCFA',
                    ),
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Veuillez entrer le solde initial';
                      }
                      if (double.tryParse(value) == null) {
                        return 'Veuillez entrer un montant valide';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blue[50],
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.blue[200]!),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.info_outline, color: Colors.blue[700]),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Le solde initial sera enregistré comme point de départ pour ce compte.',
                            style: TextStyle(
                              color: Colors.blue[900],
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.orange[50],
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.orange[200]!),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.security, color: Colors.orange[700]),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Un code de vérification sera envoyé par SMS au numéro saisi pour confirmer l\'authenticité du compte.',
                            style: TextStyle(
                              color: Colors.orange[900],
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                  ElevatedButton(
                    onPressed: _isLoading ? null : _initiateVerification,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryColor,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _isLoading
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
                        : const Text(
                            'Connecter le compte',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
        // Overlay OTP Dialog
        if (_showOtpDialog) _buildOtpDialog(),
      ],
    );
  }

  /// Widget pour le dialogue de vérification OTP
  Widget _buildOtpDialog() {
    return Container(
      color: Colors.black54,
      child: Center(
        child: Card(
          margin: const EdgeInsets.all(24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.sms, color: AppColors.primaryColor, size: 28),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Vérification par SMS',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: _cancelVerification,
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  'Un code de vérification à 6 chiffres a été envoyé au numéro ${_phoneController.text}',
                  style: const TextStyle(fontSize: 14, color: Colors.grey),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(6, (index) {
                    return Container(
                      width: 45,
                      height: 55,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      child: TextField(
                        controller: _otpControllers[index],
                        focusNode: _otpFocusNodes[index],
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        maxLength: 1,
                        decoration: InputDecoration(
                          counterText: '',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        onChanged: (value) {
                          if (value.length == 1 && index < 5) {
                            _otpFocusNodes[index + 1].requestFocus();
                          } else if (value.isEmpty && index > 0) {
                            _otpFocusNodes[index - 1].requestFocus();
                          }
                        },
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 16),
                Consumer(
                  builder: (context, ref, child) {
                    final verificationState = ref.watch(
                      mobileMoneyVerificationProvider,
                    );
                    if (verificationState.error != null) {
                      return Text(
                        verificationState.error!,
                        style: const TextStyle(color: Colors.red, fontSize: 13),
                        textAlign: TextAlign.center,
                      );
                    }
                    return const SizedBox.shrink();
                  },
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: _isLoading ? null : _verifyAndCreateAccount,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryColor,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isLoading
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
                      : const Text(
                          'Vérifier et créer le compte',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
                const SizedBox(height: 16),
                TextButton(
                  onPressed: _resendTimer > 0 || _isLoading
                      ? null
                      : _resendCode,
                  child: Text(
                    _resendTimer > 0
                        ? 'Renvoyer le code (${_resendTimer}s)'
                        : 'Renvoyer le code',
                    style: TextStyle(
                      color: _resendTimer > 0
                          ? Colors.grey
                          : AppColors.primaryColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

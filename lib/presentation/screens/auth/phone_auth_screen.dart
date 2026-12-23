import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import 'package:intl_phone_field/phone_number.dart';
import 'package:fin_trace/core/constants/app_colors.dart';
import 'package:fin_trace/core/utils/app_snackbar.dart';

class PhoneAuthScreen extends ConsumerStatefulWidget {
  const PhoneAuthScreen({super.key});

  @override
  ConsumerState<PhoneAuthScreen> createState() => _PhoneAuthScreenState();
}

class _PhoneAuthScreenState extends ConsumerState<PhoneAuthScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();

  PhoneNumber? _phoneNumber;
  String? _verificationId;
  bool _codeSent = false;
  bool _isLoading = false;
  int? _resendToken;

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _phoneController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  Future<void> _verifyPhoneNumber() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);

      try {
        // Reconstruire le numéro complet E.164: +225 + numéro local
        // countryCode peut déjà contenir le +, donc on l'ajoute seulement si absent
        final dialCode = _phoneNumber!.countryCode.startsWith('+')
            ? _phoneNumber!.countryCode
            : '+${_phoneNumber!.countryCode}';
        final completeNumber =
            '$dialCode${_phoneNumber!.number.replaceAll(RegExp(r'[^0-9]'), '')}';
        await FirebaseAuth.instance.verifyPhoneNumber(
          phoneNumber: completeNumber,
          verificationCompleted: (PhoneAuthCredential credential) async {
            // Auto-verification on Android
            await _signInWithCredential(credential);
          },
          verificationFailed: (FirebaseAuthException e) {
            setState(() => _isLoading = false);
            String errorMessage = 'Erreur de vérification';
            if (e.code == 'invalid-phone-number') {
              errorMessage = 'Numéro de téléphone invalide';
            } else if (e.code == 'too-many-requests') {
              errorMessage = 'Trop de tentatives. Réessayez plus tard.';
            }
            AppSnackbar.showError(context, errorMessage);
          },
          codeSent: (String verificationId, int? resendToken) {
            setState(() {
              _verificationId = verificationId;
              _resendToken = resendToken;
              _codeSent = true;
              _isLoading = false;
            });
            AppSnackbar.showSuccess(context, 'Code OTP envoyé avec succès');
          },
          codeAutoRetrievalTimeout: (String verificationId) {
            setState(() {
              _verificationId = verificationId;
              _isLoading = false;
            });
          },
          forceResendingToken: _resendToken,
        );
      } catch (e) {
        setState(() => _isLoading = false);
        AppSnackbar.showError(context, 'Erreur: ${e.toString()}');
      }
    }
  }

  Future<void> _verifyOTP() async {
    if (_otpController.text.length == 6 && _verificationId != null) {
      setState(() => _isLoading = true);

      try {
        PhoneAuthCredential credential = PhoneAuthProvider.credential(
          verificationId: _verificationId!,
          smsCode: _otpController.text,
        );
        await _signInWithCredential(credential);
      } catch (e) {
        setState(() => _isLoading = false);
        AppSnackbar.showError(context, 'Code OTP invalide');
      }
    } else {
      AppSnackbar.showError(context, 'Entrez un code OTP à 6 chiffres');
    }
  }

  Future<void> _signInWithCredential(PhoneAuthCredential credential) async {
    try {
      await FirebaseAuth.instance.signInWithCredential(credential);
      setState(() => _isLoading = false);
      AppSnackbar.showSuccess(
        context,
        'Authentification par téléphone réussie',
      );
      // Navigate to home screen
      context.go('/');
    } catch (e) {
      setState(() => _isLoading = false);
      AppSnackbar.showError(
        context,
        'Erreur d\'authentification: ${e.toString()}',
      );
    }
  }

  void _resendCode() {
    if (_phoneNumber != null) {
      _verifyPhoneNumber();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 40),
                    // Logo or Icon
                    Center(
                      child: Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          color: AppColors.primaryColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Icon(
                          Icons.phone_android,
                          size: 40,
                          color: AppColors.primaryColor,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      _codeSent
                          ? 'Vérification OTP'
                          : 'Authentification par Téléphone',
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: AppColors.black,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _codeSent
                          ? 'Entrez le code à 6 chiffres envoyé à votre téléphone'
                          : 'Entrez votre numéro de téléphone pour recevoir un code de vérification',
                      style: TextStyle(fontSize: 14, color: AppColors.grey600),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 32),

                    if (!_codeSent) ...[
                      // Phone Number Input
                      IntlPhoneField(
                        controller: _phoneController,
                        decoration: InputDecoration(
                          labelText: 'Numéro de téléphone',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: AppColors.grey300),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: AppColors.grey300),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                              color: AppColors.primaryColor,
                            ),
                          ),
                          filled: true,
                          fillColor: Colors.white,
                        ),
                        initialCountryCode: 'CI',
                        onChanged: (PhoneNumber phone) {
                          _phoneNumber = phone;
                        },
                        onCountryChanged: (country) {
                          _phoneNumber = null;
                        },
                        validator: (value) {
                          if (value == null || value.number.isEmpty) {
                            return 'Entrez un numéro de téléphone';
                          }
                          // Validation spécifique pour Côte d'Ivoire (+225)
                          // Format mobile: 10 chiffres après le code pays (ex: 0554047121)
                          if (value.countryISOCode == 'CI') {
                            // Nettoyage: retirer code pays, espaces, et tous caracteres non numeriques
                            final cleaned = value.number
                                .replaceAll('+225', '')
                                .replaceAll(RegExp(r'[^0-9]'), '');
                            // Accepter exactement 10 chiffres pour format mobile ivoirien standard
                            if (cleaned.length != 10) {
                              return 'Numéro invalide (10 chiffres requis pour mobile CI)';
                            }
                          }
                          return null;
                        },
                        disableLengthCheck: true,
                      ),
                      const SizedBox(height: 24),

                      // Send OTP Button
                      ElevatedButton(
                        onPressed: _isLoading ? null : _verifyPhoneNumber,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryColor,
                          foregroundColor: Colors.white,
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
                                'Envoyer le code',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                      ),
                    ] else ...[
                      // OTP Input
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: List.generate(
                          6,
                          (index) => SizedBox(
                            width: 45,
                            height: 55,
                            child: TextField(
                              controller: _otpController,
                              autofocus: true,
                              textAlign: TextAlign.center,
                              keyboardType: TextInputType.number,
                              maxLength: 6,
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                              decoration: InputDecoration(
                                counterText: '',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(
                                    color: AppColors.grey300,
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(
                                    color: AppColors.primaryColor,
                                  ),
                                ),
                                filled: true,
                                fillColor: Colors.white,
                              ),
                              onChanged: (value) {
                                if (value.length == 6) {
                                  _verifyOTP();
                                }
                              },
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Verify OTP Button
                      ElevatedButton(
                        onPressed: _isLoading ? null : _verifyOTP,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryColor,
                          foregroundColor: Colors.white,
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
                                'Vérifier',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                      ),
                      const SizedBox(height: 16),

                      // Resend Code
                      TextButton(
                        onPressed: _isLoading ? null : _resendCode,
                        child: Text(
                          'Renvoyer le code',
                          style: TextStyle(
                            color: AppColors.primaryColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 24),

                    // Back Button
                    TextButton.icon(
                      onPressed: () {
                        if (_codeSent) {
                          setState(() {
                            _codeSent = false;
                            _verificationId = null;
                            _otpController.clear();
                          });
                        } else {
                          context.pop();
                        }
                      },
                      icon: const Icon(Icons.arrow_back),
                      label: Text(_codeSent ? 'Changer le numéro' : 'Retour'),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.grey600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

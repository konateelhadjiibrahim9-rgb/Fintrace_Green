import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/utils/app_snackbar.dart';
import '../../providers/verification_provider.dart';

class OTPVerificationScreen extends ConsumerStatefulWidget {
  final String userId;
  final String method; // 'email' ou 'sms'
  final String contact; // email ou numéro de téléphone
  final String? fullName;

  const OTPVerificationScreen({
    super.key,
    required this.userId,
    required this.method,
    required this.contact,
    this.fullName,
  });

  @override
  ConsumerState<OTPVerificationScreen> createState() =>
      _OTPVerificationScreenState();
}

class _OTPVerificationScreenState extends ConsumerState<OTPVerificationScreen> {
  final List<TextEditingController> _controllers = List.generate(
    6,
    (index) => TextEditingController(),
  );
  final List<FocusNode> _focusNodes = List.generate(6, (index) => FocusNode());

  Timer? _resendTimer;
  int _remainingSeconds = 60;
  bool _canResend = false;
  bool _isVerifying = false;

  @override
  void initState() {
    super.initState();
    _startResendTimer();
    // Démarrer automatiquement l'envoi du code
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _sendOTP();
    });
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    for (var controller in _controllers) {
      controller.dispose();
    }
    for (var node in _focusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  void _startResendTimer() {
    setState(() {
      _canResend = false;
      _remainingSeconds = 60;
    });

    _resendTimer?.cancel();
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remainingSeconds > 0) {
        setState(() {
          _remainingSeconds--;
        });
      } else {
        setState(() {
          _canResend = true;
        });
        timer.cancel();
      }
    });
  }

  Future<void> _sendOTP() async {
    final notifier = ref.read(verificationProvider.notifier);

    final result = await notifier.sendOTP(
      userId: widget.userId,
      method: widget.method,
      contact: widget.contact,
      fullName: widget.fullName,
    );

    if (result.success) {
      if (mounted) {
        AppSnackbar.showSuccess(
          context,
          'Code envoyé par ${widget.method == 'email' ? 'email' : 'SMS'}',
        );
      }
    } else {
      if (mounted) {
        AppSnackbar.showError(context, result.message);
      }
    }
  }

  Future<void> _resendOTP() async {
    final sessionId = ref.read(verificationProvider).sessionId;
    if (sessionId == null) {
      // Pas de session existante, envoyer un nouveau code
      await _sendOTP();
      return;
    }

    final notifier = ref.read(verificationProvider.notifier);
    final result = await notifier.resendOTP(
      sessionId: sessionId,
      fullName: widget.fullName,
    );

    if (result.success) {
      _startResendTimer();
      // Réinitialiser les champs
      for (var controller in _controllers) {
        controller.clear();
      }
      _focusNodes[0].requestFocus();

      if (mounted) {
        AppSnackbar.showSuccess(context, 'Nouveau code envoyé');
      }
    } else {
      if (mounted) {
        AppSnackbar.showError(context, result.message);
      }
    }
  }

  Future<void> _verifyOTP() async {
    final code = _controllers.map((c) => c.text).join();

    if (code.length != 6) {
      AppSnackbar.showError(context, 'Veuillez entrer les 6 chiffres du code');
      return;
    }

    setState(() {
      _isVerifying = true;
    });

    final sessionId = ref.read(verificationProvider).sessionId;
    if (sessionId == null) {
      setState(() {
        _isVerifying = false;
      });
      AppSnackbar.showError(
        context,
        'Session invalide. Veuillez demander un nouveau code.',
      );
      return;
    }

    final notifier = ref.read(verificationProvider.notifier);
    final result = await notifier.verifyOTP(sessionId: sessionId, code: code);

    setState(() {
      _isVerifying = false;
    });

    if (result.success) {
      if (mounted) {
        AppSnackbar.showSuccess(context, 'Compte vérifié avec succès !');
        // Rediriger vers le tableau de bord
        Future.delayed(const Duration(seconds: 1), () {
          if (mounted) {
            context.go('/home');
          }
        });
      }
    } else {
      if (mounted) {
        AppSnackbar.showError(context, result.message);
        // Réinitialiser les champs en cas d'erreur
        for (var controller in _controllers) {
          controller.clear();
        }
        _focusNodes[0].requestFocus();
      }
    }
  }

  void _onCodeChanged(int index, String value) {
    if (value.length == 1) {
      // Passer au champ suivant
      if (index < 5) {
        _focusNodes[index + 1].requestFocus();
      } else {
        // Dernier champ, vérifier automatiquement
        _focusNodes[index].unfocus();
        _verifyOTP();
      }
    } else if (value.isEmpty && index > 0) {
      // Revenir au champ précédent
      _focusNodes[index - 1].requestFocus();
    }
  }

  String get _maskedContact {
    if (widget.method == 'email') {
      final parts = widget.contact.split('@');
      if (parts.length == 2) {
        final local = parts[0];
        final masked = local.length > 2
            ? '${local[0]}${'*' * (local.length - 2)}${local[local.length - 1]}'
            : local;
        return '$masked@${parts[1]}';
      }
    } else {
      // Masquer le numéro de téléphone
      final phone = widget.contact;
      if (phone.length > 7) {
        return phone
                .substring(0, phone.length - 4)
                .replaceAll(RegExp(r'.'), '*') +
            phone.substring(phone.length - 4);
      }
    }
    return widget.contact;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF1B5E20)),
          onPressed: () => context.pop(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Icône
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF2E7D32), Color(0xFF4CAF50)],
                  ),
                  borderRadius: BorderRadius.circular(50),
                ),
                child: const Icon(
                  Icons.verified_user,
                  size: 50,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 32),

              // Titre
              Text(
                'Vérification ${widget.method == 'email' ? 'Email' : 'SMS'}',
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1B5E20),
                ),
              ),
              const SizedBox(height: 16),

              // Description
              Text(
                'Nous avons envoyé un code de vérification à 6 chiffres à votre $_maskedContact',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  color: Colors.grey,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 40),

              // Champs de saisie du code
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: List.generate(6, (index) {
                  return SizedBox(
                    width: 50,
                    child: TextField(
                      controller: _controllers[index],
                      focusNode: _focusNodes[index],
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      maxLength: 1,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1B5E20),
                      ),
                      decoration: InputDecoration(
                        counterText: '',
                        filled: true,
                        fillColor: const Color(0xFFE8F5E9),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: Color(0xFF4CAF50),
                            width: 2,
                          ),
                        ),
                      ),
                      onChanged: (value) => _onCodeChanged(index, value),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 32),

              // Bouton de vérification
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _isVerifying ? null : _verifyOTP,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4CAF50),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  child: _isVerifying
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text(
                          'Vérifier',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 24),

              // Renvoyer le code
              if (_canResend)
                TextButton(
                  onPressed: _resendOTP,
                  child: const Text(
                    'Renvoyer le code',
                    style: TextStyle(
                      color: Color(0xFF4CAF50),
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                )
              else
                Text(
                  'Renvoyer le code dans $_remainingSeconds s',
                  style: const TextStyle(color: Colors.grey, fontSize: 14),
                ),

              const SizedBox(height: 16),

              // Changer de méthode
              if (widget.method == 'email')
                TextButton(
                  onPressed: () {
                    // Naviguer vers la vérification par SMS
                    context.pushReplacement(
                      '/verify-sms',
                      extra: {
                        'userId': widget.userId,
                        'contact': widget.contact, // Récupérer le numéro
                        'fullName': widget.fullName,
                      },
                    );
                  },
                  child: const Text(
                    'Utiliser la vérification par SMS',
                    style: TextStyle(color: Color(0xFF2E7D32)),
                  ),
                )
              else
                TextButton(
                  onPressed: () {
                    // Naviguer vers la vérification par email
                    context.pushReplacement(
                      '/verify-email',
                      extra: {
                        'userId': widget.userId,
                        'contact': widget.contact, // Récupérer l'email
                        'fullName': widget.fullName,
                      },
                    );
                  },
                  child: const Text(
                    'Utiliser la vérification par email',
                    style: TextStyle(color: Color(0xFF2E7D32)),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

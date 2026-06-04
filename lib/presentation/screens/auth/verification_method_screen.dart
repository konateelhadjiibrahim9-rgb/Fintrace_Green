import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'otp_verification_screen.dart';

/// Écran de sélection de la méthode de vérification
/// Permet à l'utilisateur de choisir entre email ou SMS pour recevoir le code OTP
class VerificationMethodScreen extends StatelessWidget {
  final String userId;
  final String email;
  final String? phoneNumber;
  final String? fullName;

  const VerificationMethodScreen({
    super.key,
    required this.userId,
    required this.email,
    this.phoneNumber,
    this.fullName,
  });

  String get _maskedEmail {
    final parts = email.split('@');
    if (parts.length == 2) {
      final local = parts[0];
      final masked = local.length > 2
          ? '${local[0]}${'*' * (local.length - 2)}${local[local.length - 1]}'
          : local;
      return '$masked@${parts[1]}';
    }
    return email;
  }

  String get _maskedPhone {
    if (phoneNumber == null || phoneNumber!.isEmpty) return '';
    final phone = phoneNumber!;
    if (phone.length > 7) {
      return phone
              .substring(0, phone.length - 4)
              .replaceAll(RegExp(r'.'), '*') +
          phone.substring(phone.length - 4);
    }
    return phone;
  }

  void _navigateToVerification(
    BuildContext context,
    String method,
    String contact,
  ) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => OTPVerificationScreen(
          userId: userId,
          method: method,
          contact: contact,
          fullName: fullName,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasPhone = phoneNumber != null && phoneNumber!.isNotEmpty;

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
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Icône et titre
              Center(
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF2E7D32), Color(0xFF4CAF50)],
                    ),
                    borderRadius: BorderRadius.circular(40),
                  ),
                  child: const Icon(
                    Icons.verified_user_outlined,
                    size: 40,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 32),

              const Center(
                child: Text(
                  'Vérifier votre compte',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1B5E20),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              const Center(
                child: Text(
                  'Choisissez comment vous souhaitez recevoir votre code de vérification à 6 chiffres',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey,
                    height: 1.5,
                  ),
                ),
              ),
              const SizedBox(height: 48),

              // Option Email
              _buildMethodCard(
                context,
                icon: Icons.email_outlined,
                title: 'Par Email',
                subtitle: _maskedEmail,
                description:
                    'Recevez le code instantanément dans votre boîte mail',
                isAvailable: true,
                onTap: () => _navigateToVerification(context, 'email', email),
              ),
              const SizedBox(height: 16),

              // Option SMS
              _buildMethodCard(
                context,
                icon: Icons.sms_outlined,
                title: 'Par SMS',
                subtitle: hasPhone ? _maskedPhone : 'Aucun numéro enregistré',
                description: hasPhone
                    ? 'Recevez le code par message texte sur votre téléphone'
                    : 'Ajoutez un numéro de téléphone pour utiliser cette option',
                isAvailable: hasPhone,
                onTap: hasPhone
                    ? () =>
                          _navigateToVerification(context, 'sms', phoneNumber!)
                    : null,
              ),

              const Spacer(),

              // Note de sécurité
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F5E9),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(Icons.security, color: Colors.green[700], size: 24),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Votre code est confidentiel et expire après 10 minutes. Ne le partagez avec personne.',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.green[800],
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMethodCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required String description,
    required bool isAvailable,
    required VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isAvailable ? Colors.white : Colors.grey[100],
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isAvailable ? const Color(0xFF4CAF50) : Colors.grey[300]!,
            width: 2,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: isAvailable ? const Color(0xFFE8F5E9) : Colors.grey[200],
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                size: 28,
                color: isAvailable ? const Color(0xFF4CAF50) : Colors.grey[500],
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isAvailable
                          ? const Color(0xFF1B5E20)
                          : Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 14,
                      color: isAvailable ? Colors.grey[700] : Colors.grey[500],
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: TextStyle(
                      fontSize: 12,
                      color: isAvailable ? Colors.grey[600] : Colors.grey[400],
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios,
              size: 20,
              color: isAvailable ? const Color(0xFF4CAF50) : Colors.grey[400],
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fin_trace/core/config/app_info.dart';
import 'package:fin_trace/core/constants/app_colors.dart';
import 'package:url_launcher/url_launcher.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  Future<void> _launchUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _launchPhone(String phone) async {
    final uri = Uri.parse('tel:$phone');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Future<void> _launchEmail(String email) async {
    final uri = Uri.parse('mailto:$email');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  void _copyToClipboard(BuildContext context, String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$label copié dans le presse-papiers')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('À propos'), elevation: 0),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header avec logo
            _buildHeader(),

            // Présentation
            _buildSection(
              context,
              icon: Icons.info_outline,
              title: 'Présentation',
              content: AppInfo.appDescription,
            ),

            // Comment ça marche
            _buildHowItWorksSection(context),

            // Guide d'utilisation
            _buildUserGuideSection(context),

            // Contact Support
            _buildSupportSection(context),

            // Développeur
            _buildDeveloperSection(context),

            // Version et copyright
            _buildFooter(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primaryColor,
            AppColors.primaryColor.withValues(alpha: 0.8),
          ],
        ),
      ),
      child: Column(
        children: [
          // Logo placeholder
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Center(
              child: Icon(
                Icons.account_balance_wallet,
                size: 50,
                color: AppColors.primaryColor,
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            AppInfo.appName,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            AppInfo.appTagline,
            style: TextStyle(
              fontSize: 14,
              color: Colors.white.withValues(alpha: 0.9),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'Version ${AppInfo.appVersion}',
              style: TextStyle(
                fontSize: 12,
                color: Colors.white,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSection(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String content,
  }) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: Colors.grey[200]!),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, color: AppColors.primaryColor, size: 24),
                  const SizedBox(width: 12),
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                content,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[700],
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHowItWorksSection(BuildContext context) {
    final steps = [
      {
        'icon': Icons.person_add,
        'title': '1. Créez votre compte',
        'description':
            'Inscrivez-vous avec votre email et vérifiez votre compte par OTP.',
      },
      {
        'icon': Icons.account_balance,
        'title': '2. Ajoutez vos comptes',
        'description':
            'Connectez vos comptes bancaires et Mobile Money (avec vérification SMS).',
      },
      {
        'icon': Icons.sync_alt,
        'title': '3. Suivez vos transactions',
        'description': 'Enregistrez vos revenus et dépenses en temps réel.',
      },
      {
        'icon': Icons.insights,
        'title': '4. Analysez vos finances',
        'description':
            'Consultez des rapports détaillés et des statistiques intelligentes.',
      },
    ];

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: Colors.grey[200]!),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.lightbulb_outline,
                    color: AppColors.primaryColor,
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'Comment ça marche ?',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              ...steps.map((step) => _buildStepTile(step)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepTile(Map<String, dynamic> step) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primaryColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              step['icon'] as IconData,
              color: AppColors.primaryColor,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  step['title'] as String,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  step['description'] as String,
                  style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserGuideSection(BuildContext context) {
    final guides = [
      {
        'title': 'Gestion des comptes',
        'items': [
          'Ajoutez plusieurs comptes (banque et Mobile Money)',
          'Vérifiez les comptes Mobile Money par SMS',
          'Suivez les soldes en temps réel',
        ],
      },
      {
        'title': 'Transactions',
        'items': [
          'Enregistrez revenus et dépenses rapidement',
          'Catégorisez vos transactions',
          'Ajoutez des notes et des pièces jointes',
        ],
      },
      {
        'title': 'Analyses',
        'items': [
          'Consultez vos statistiques mensuelles',
          'Visualisez vos tendances de dépenses',
          'Exportez vos données en PDF/Excel',
        ],
      },
      {
        'title': 'Sécurité',
        'items': [
          'Authentification sécurisée par Firebase',
          'Vérification OTP pour les opérations sensibles',
          'Données chiffrées et protégées',
        ],
      },
    ];

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: Colors.grey[200]!),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.menu_book,
                    color: AppColors.primaryColor,
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'Guide d\'utilisation',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              ...guides.map((guide) => _buildGuideTile(guide)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGuideTile(Map<String, dynamic> guide) {
    return ExpansionTile(
      title: Text(
        guide['title'] as String,
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
      ),
      children: (guide['items'] as List<String>).map((item) {
        return ListTile(
          leading: const Icon(
            Icons.check_circle,
            size: 18,
            color: Colors.green,
          ),
          title: Text(
            item,
            style: TextStyle(fontSize: 13, color: Colors.grey[700]),
          ),
          dense: true,
        );
      }).toList(),
    );
  }

  Widget _buildSupportSection(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: Colors.grey[200]!),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.support_agent,
                    color: AppColors.primaryColor,
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'Contact Support',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Besoin d\'aide ? Notre équipe est là pour vous !',
                style: TextStyle(fontSize: 13, color: Colors.grey[600]),
              ),
              const SizedBox(height: 16),
              _buildContactTile(
                icon: Icons.email,
                title: 'Email',
                value: AppInfo.supportEmail,
                onTap: () => _launchEmail(AppInfo.supportEmail),
                onLongPress: () =>
                    _copyToClipboard(context, AppInfo.supportEmail, 'Email'),
              ),
              _buildContactTile(
                icon: Icons.phone,
                title: 'Téléphone',
                value: AppInfo.supportPhone,
                onTap: () => _launchPhone(AppInfo.supportPhone),
                onLongPress: () =>
                    _copyToClipboard(context, AppInfo.supportPhone, 'Numéro'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDeveloperSection(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: Colors.grey[200]!),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.code, color: AppColors.primaryColor, size: 24),
                  const SizedBox(width: 12),
                  const Text(
                    'Développeur',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: CircleAvatar(
                  backgroundColor: AppColors.primaryColor.withValues(
                    alpha: 0.1,
                  ),
                  child: Icon(Icons.person, color: AppColors.primaryColor),
                ),
                title: Text(
                  AppInfo.developerName,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(AppInfo.developerRole),
              ),
              const Divider(),
              _buildContactTile(
                icon: Icons.email_outlined,
                title: 'Email',
                value: AppInfo.developerEmail,
                onTap: () => _launchEmail(AppInfo.developerEmail),
                onLongPress: () =>
                    _copyToClipboard(context, AppInfo.developerEmail, 'Email'),
              ),
              ...AppInfo.developerPhones.map(
                (phone) => _buildContactTile(
                  icon: Icons.phone_outlined,
                  title: 'Téléphone',
                  value: phone,
                  onTap: () => _launchPhone(phone),
                  onLongPress: () => _copyToClipboard(context, phone, 'Numéro'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContactTile({
    required IconData icon,
    required String title,
    required String value,
    required VoidCallback onTap,
    required VoidCallback onLongPress,
  }) {
    return ListTile(
      leading: Icon(icon, color: AppColors.primaryColor, size: 20),
      title: Text(
        title,
        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
      ),
      subtitle: Text(
        value,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: Colors.black87,
        ),
      ),
      trailing: Icon(Icons.open_in_new, size: 16, color: Colors.grey[400]),
      onTap: onTap,
      onLongPress: onLongPress,
    );
  }

  Widget _buildFooter() {
    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const Divider(),
          const SizedBox(height: 16),
          Text(
            AppInfo.copyright,
            style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            AppInfo.license,
            style: TextStyle(fontSize: 11, color: Colors.grey[500]),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildSocialButton(
                Icons.facebook,
                () => _launchUrl(AppInfo.facebookUrl),
              ),
              _buildSocialButton(
                Icons.alternate_email,
                () => _launchUrl(AppInfo.twitterUrl),
              ),
              _buildSocialButton(
                Icons.business,
                () => _launchUrl(AppInfo.linkedinUrl),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSocialButton(IconData icon, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.grey[100],
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 20, color: AppColors.primaryColor),
        ),
      ),
    );
  }
}

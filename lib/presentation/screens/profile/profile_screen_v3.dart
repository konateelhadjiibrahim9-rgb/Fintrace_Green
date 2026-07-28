import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image/image.dart' as img;
import 'dart:io';
import 'dart:convert';
import 'package:fin_trace/core/constants/app_colors.dart';
import 'package:fin_trace/core/utils/app_snackbar.dart';
import 'package:fin_trace/core/utils/app_logger.dart';
import 'package:fin_trace/core/services/currency_service.dart';
import 'package:fin_trace/presentation/providers/firebase_auth_provider.dart';
import 'package:fin_trace/presentation/providers/user_preferences_provider.dart';
import 'package:fin_trace/presentation/providers/subscription_provider.dart';
import 'package:fin_trace/presentation/providers/esg_provider.dart';
import 'package:fin_trace/presentation/screens/accounts/accounts_screen.dart';
import 'package:fin_trace/presentation/screens/savings/savings_goals_screen.dart';
import 'package:fin_trace/presentation/screens/invoices/invoices_screen.dart';
import 'package:fin_trace/presentation/screens/premium/premium_screen.dart';
import 'package:fin_trace/presentation/screens/partners/partners_screen.dart';
import 'package:fin_trace/presentation/screens/mobile_money/mobile_money_management_screen.dart';
import 'package:fin_trace/presentation/screens/payment_methods/payment_methods_screen.dart';
import 'package:fin_trace/presentation/screens/esg/carbon_dashboard_screen.dart';
import 'package:fin_trace/presentation/widgets/main_layout.dart';

/// Profile Screen V3 - Modern design with ESG integration
class ProfileScreenV3 extends ConsumerStatefulWidget {
  const ProfileScreenV3({super.key});

  @override
  ConsumerState<ProfileScreenV3> createState() => _ProfileScreenV3State();
}

class _ProfileScreenV3State extends ConsumerState<ProfileScreenV3> {
  final ImagePicker _imagePicker = ImagePicker();
  bool _isUploadingPhoto = false;

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(firebaseAuthProvider);
    final isPremium = ref.watch(isPremiumUserProvider);
    final esgState = ref.watch(esgProvider);

    return MainLayout(
      title: 'Profil',
      selectedIndex: 4,
      child: authState.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, st) => Center(child: Text('Erreur: $error')),
        data: (user) {
          if (user == null) {
            return _buildLoginPrompt(context);
          }

          return CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              // Header avec photo et infos
              SliverToBoxAdapter(child: _buildModernHeader(user, isPremium)),

              // Stats ESG rapides
              SliverToBoxAdapter(child: _buildQuickStats(esgState)),

              // Menu sections
              SliverToBoxAdapter(
                child: _buildMenuSection(
                  title: 'Gestion financière',
                  items: [
                    _MenuItem(
                      icon: Icons.account_balance_wallet_outlined,
                      title: 'Mes comptes',
                      subtitle: 'Gérer vos comptes bancaires',
                      onTap: () => _navigateTo(const AccountsScreen()),
                    ),
                    _MenuItem(
                      icon: Icons.savings_outlined,
                      title: 'Objectifs d\'épargne',
                      subtitle: 'Suivre vos objectifs',
                      onTap: () => _navigateTo(const SavingsGoalsScreen()),
                    ),
                    _MenuItem(
                      icon: Icons.receipt_long_outlined,
                      title: 'Factures & Paiements',
                      subtitle: 'Gérer vos factures',
                      onTap: () => _navigateTo(const InvoicesScreen()),
                    ),
                    _MenuItem(
                      icon: Icons.phone_android_outlined,
                      title: 'Mobile Money',
                      subtitle: 'Synchroniser vos comptes',
                      onTap: () =>
                          _navigateTo(const MobileMoneyManagementScreen()),
                    ),
                  ],
                ),
              ),

              SliverToBoxAdapter(
                child: _buildMenuSection(
                  title: 'Environnement & ESG',
                  items: [
                    _MenuItem(
                      icon: Icons.eco_outlined,
                      title: 'Dashboard Carbone',
                      subtitle: 'Votre empreinte ESG',
                      color: const Color(0xFF10B981),
                      onTap: () => _navigateTo(const CarbonDashboardScreen()),
                    ),
                    _MenuItem(
                      icon: Icons.local_offer_outlined,
                      title: 'Offres partenaires',
                      subtitle: 'Réductions éco-responsables',
                      color: const Color(0xFF10B981),
                      onTap: () => _navigateTo(const PartnersScreen()),
                    ),
                  ],
                ),
              ),

              SliverToBoxAdapter(
                child: _buildMenuSection(
                  title: 'Abonnement',
                  items: [
                    _MenuItem(
                      icon: Icons.workspace_premium_outlined,
                      title: isPremium ? 'Premium Actif' : 'Passer à Premium',
                      subtitle: isPremium
                          ? 'Gérer votre abonnement'
                          : 'Débloquer toutes les fonctionnalités',
                      color: const Color(0xFFF59E0B),
                      trailing: isPremium
                          ? Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF59E0B),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Text(
                                'PRO',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            )
                          : null,
                      onTap: () => _navigateTo(const PremiumScreen()),
                    ),
                    _MenuItem(
                      icon: Icons.payment_outlined,
                      title: 'Moyens de paiement',
                      subtitle: 'Cartes et comptes',
                      onTap: () => _navigateTo(const PaymentMethodsScreen()),
                    ),
                  ],
                ),
              ),

              SliverToBoxAdapter(
                child: _buildMenuSection(
                  title: 'Préférences',
                  items: [
                    _MenuItem(
                      icon: Icons.notifications_outlined,
                      title: 'Notifications',
                      subtitle: 'Gérer les alertes',
                      trailing: Consumer(
                        builder: (context, ref, child) {
                          final notificationsEnabled = ref.watch(
                            notificationsEnabledProvider,
                          );
                          return Switch(
                            value: notificationsEnabled,
                            onChanged: (value) {
                              ref
                                  .read(
                                    userPreferencesNotifierProvider.notifier,
                                  )
                                  .toggleNotifications(value);
                            },
                          );
                        },
                      ),
                      onTap: null,
                    ),
                    _MenuItem(
                      icon: Icons.language_outlined,
                      title: 'Langue',
                      subtitle: ref.watch(languageProvider) == 'fr'
                          ? 'Français'
                          : 'English',
                      onTap: () => _showLanguageDialog(),
                    ),
                    _MenuItem(
                      icon: Icons.attach_money_outlined,
                      title: 'Devise',
                      subtitle: CurrencyService.getCurrencyName(
                        ref.watch(currencyProvider),
                      ),
                      onTap: () => _showCurrencyDialog(),
                    ),
                    _MenuItem(
                      icon: Icons.security_outlined,
                      title: 'Sécurité',
                      subtitle: 'Mot de passe & authentification',
                      onTap: () => _showSecurityDialog(user),
                    ),
                  ],
                ),
              ),

              // Section Compte avec actions destructrices
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _buildDestructiveButton(
                        icon: Icons.logout,
                        label: 'Se déconnecter',
                        onTap: () => _logout(context),
                      ),
                      const SizedBox(height: 12),
                      _buildDestructiveButton(
                        icon: Icons.delete_forever_outlined,
                        label: 'Supprimer le compte',
                        isDelete: true,
                        onTap: () => _showDeleteAccountDialog(context),
                      ),
                    ],
                  ),
                ),
              ),

              const SliverPadding(padding: EdgeInsets.only(bottom: 32)),
            ],
          );
        },
      ),
    );
  }

  Widget _buildLoginPrompt(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: AppColors.primaryColor.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.account_circle_outlined,
              size: 40,
              color: AppColors.primaryColor,
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Connectez-vous pour accéder à votre profil',
            style: TextStyle(fontSize: 16, color: AppColors.grey600),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () => context.go('/login'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Se connecter'),
          ),
        ],
      ),
    );
  }

  Widget _buildModernHeader(User user, bool isPremium) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primaryColor, AppColors.primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryColor.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          // Photo de profil
          GestureDetector(
            onTap: _isUploadingPhoto ? null : _pickProfileImage,
            child: Stack(
              children: [
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 4),
                    color: Colors.white.withValues(alpha: 0.2),
                  ),
                  child: _isUploadingPhoto
                      ? const Center(
                          child: CircularProgressIndicator(
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        )
                      : FutureBuilder<DocumentSnapshot>(
                          future: FirebaseFirestore.instance
                              .collection('users')
                              .doc(user.uid)
                              .get(),
                          builder: (context, snapshot) {
                            if (snapshot.hasData && snapshot.data!.exists) {
                              final userData =
                                  snapshot.data!.data()
                                      as Map<String, dynamic>?;
                              final base64Photo =
                                  userData?['profilePhoto'] as String?;

                              if (base64Photo != null &&
                                  base64Photo.isNotEmpty) {
                                try {
                                  final imageBytes = base64Decode(base64Photo);
                                  return ClipOval(
                                    child: Image.memory(
                                      imageBytes,
                                      fit: BoxFit.cover,
                                    ),
                                  );
                                } catch (e) {
                                  AppLogger.error(
                                    'Image decode error',
                                    e,
                                    StackTrace.current,
                                  );
                                }
                              }
                            }
                            return const Center(
                              child: Icon(
                                Icons.person,
                                size: 50,
                                color: Colors.white,
                              ),
                            );
                          },
                        ),
                ),
                if (!_isUploadingPhoto)
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      padding: const EdgeInsets.all(6),
                      child: Icon(
                        Icons.camera_alt,
                        color: AppColors.primaryColor,
                        size: 18,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Email
          Text(
            user.email ?? 'Utilisateur',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),

          // Badge premium
          if (isPremium)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFF59E0B),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.star, size: 14, color: Colors.white),
                  SizedBox(width: 4),
                  Text(
                    'Premium',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            )
          else
            TextButton(
              onPressed: () => _navigateTo(const PremiumScreen()),
              style: TextButton.styleFrom(
                foregroundColor: Colors.white.withValues(alpha: 0.9),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.workspace_premium, size: 16),
                  SizedBox(width: 4),
                  Text('Passer à Premium'),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildQuickStats(ESGState esgState) {
    final hasESGData = esgState.score != null;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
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
                  color: const Color(0xFF10B981).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.eco,
                  color: Color(0xFF10B981),
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                'Impact Environnemental',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.grey800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  value: hasESGData
                      ? esgState.score!.overallScore.toStringAsFixed(0)
                      : '--',
                  label: 'Score ESG',
                  color: const Color(0xFF10B981),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatCard(
                  value: hasESGData
                      ? esgState.score!.totalCarbonFootprint.toStringAsFixed(1)
                      : '--',
                  label: 'kg CO2e',
                  color: const Color(0xFF6366F1),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatCard(
                  value: hasESGData ? esgState.score!.grade : '--',
                  label: 'Note',
                  color: const Color(0xFFF59E0B),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard({
    required String value,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(label, style: TextStyle(fontSize: 11, color: AppColors.grey600)),
        ],
      ),
    );
  }

  Widget _buildMenuSection({
    required String title,
    required List<_MenuItem> items,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 12, top: 8),
            child: Text(
              title.toUpperCase(),
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.grey500,
                letterSpacing: 0.8,
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Column(
                children: items.asMap().entries.map((entry) {
                  final index = entry.key;
                  final item = entry.value;
                  return Column(
                    children: [
                      _buildMenuListTile(item),
                      if (index < items.length - 1)
                        Divider(
                          height: 1,
                          indent: 68,
                          color: AppColors.grey200,
                        ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuListTile(_MenuItem item) {
    final effectiveColor = item.color ?? AppColors.primaryColor;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: item.onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: effectiveColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(item.icon, color: effectiveColor, size: 22),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.grey800,
                      ),
                    ),
                    if (item.subtitle != null)
                      Text(
                        item.subtitle!,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.grey500,
                        ),
                      ),
                  ],
                ),
              ),
              item.trailing ??
                  (item.onTap != null
                      ? Icon(
                          Icons.chevron_right,
                          color: AppColors.grey400,
                          size: 22,
                        )
                      : const SizedBox.shrink()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDestructiveButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool isDelete = false,
  }) {
    final color = isDelete ? AppColors.errorColor : AppColors.grey600;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: isDelete
                ? AppColors.errorColor.withValues(alpha: 0.05)
                : AppColors.grey100,
            borderRadius: BorderRadius.circular(16),
            border: isDelete
                ? Border.all(color: AppColors.errorColor.withValues(alpha: 0.2))
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _navigateTo(Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (context) => screen));
  }

  Future<void> _pickProfileImage() async {
    try {
      final image = await _imagePicker.pickImage(source: ImageSource.gallery);
      if (image != null) {
        setState(() => _isUploadingPhoto = true);

        try {
          final user = FirebaseAuth.instance.currentUser;
          if (user == null) throw Exception('User not authenticated');

          final imageBytes = await File(image.path).readAsBytes();
          final decodedImage = img.decodeImage(imageBytes);
          if (decodedImage == null) throw Exception('Failed to decode image');

          final compressedBytes = img.encodeJpg(decodedImage, quality: 85);
          final base64Image = base64Encode(compressedBytes);

          await FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .set({
                'profilePhoto': base64Image,
                'photoUpdatedAt': FieldValue.serverTimestamp(),
              }, SetOptions(merge: true));

          if (mounted) {
            setState(() => _isUploadingPhoto = false);
            AppSnackbar.showSuccess(context, 'Photo mise à jour');
          }
        } catch (e) {
          if (mounted) {
            AppSnackbar.showError(context, 'Erreur upload');
          }
        } finally {
          if (mounted) {
            setState(() => _isUploadingPhoto = false);
          }
        }
      }
    } catch (e) {
      if (mounted) {
        AppSnackbar.showError(context, 'Erreur sélection image');
      }
    }
  }

  void _showCurrencyDialog() {
    final currencies = CurrencyService.getAvailableCurrencies();
    final currentCurrency = ref.read(currencyProvider);
    final language = ref.read(languageProvider);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.grey300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  language == 'fr'
                      ? 'Sélectionner une devise'
                      : 'Select Currency',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              ...currencies.map((currency) {
                final currencyInfo = CurrencyService.getCurrencyInfo(currency);
                final isSelected = currency == currentCurrency;

                return ListTile(
                  leading: isSelected
                      ? Icon(Icons.check_circle, color: AppColors.primaryColor)
                      : const Icon(
                          Icons.circle_outlined,
                          color: AppColors.grey400,
                        ),
                  title: Text(currencyInfo.name),
                  subtitle: Text('${currencyInfo.symbol} ($currency)'),
                  onTap: () async {
                    await ref
                        .read(userPreferencesNotifierProvider.notifier)
                        .updateCurrency(currency);
                    if (mounted && context.mounted) {
                      Navigator.pop(context);
                      AppSnackbar.showSuccess(
                        context,
                        language == 'fr'
                            ? 'Devise mise à jour'
                            : 'Currency updated',
                      );
                    }
                  },
                );
              }),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  void _showLanguageDialog() {
    final languages = [
      {'code': 'fr', 'name': 'Français', 'flag': '🇫🇷'},
      {'code': 'en', 'name': 'English', 'flag': '🇬🇧'},
    ];
    final currentLanguage = ref.read(languageProvider);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.grey300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  currentLanguage == 'fr'
                      ? 'Sélectionner une langue'
                      : 'Select Language',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              ...languages.map((lang) {
                final isSelected = lang['code']! == currentLanguage;

                return ListTile(
                  leading: Text(
                    lang['flag']!,
                    style: const TextStyle(fontSize: 24),
                  ),
                  title: Text(lang['name']!),
                  trailing: isSelected
                      ? Icon(Icons.check_circle, color: AppColors.primaryColor)
                      : null,
                  onTap: () async {
                    final value = lang['code']!;
                    await ref
                        .read(userPreferencesNotifierProvider.notifier)
                        .updateLanguage(value);
                    if (mounted && context.mounted) {
                      Navigator.pop(context);
                      AppSnackbar.showSuccess(
                        context,
                        value == 'fr'
                            ? 'Langue mise à jour'
                            : 'Language updated',
                      );
                    }
                  },
                );
              }),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  void _showSecurityDialog(User user) {
    final currentPasswordController = TextEditingController();
    final newPasswordController = TextEditingController();
    final confirmPasswordController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.grey300,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Changer le mot de passe',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 24),
                  TextField(
                    controller: currentPasswordController,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: 'Mot de passe actuel',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      prefixIcon: const Icon(Icons.lock_outline),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: newPasswordController,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: 'Nouveau mot de passe',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      prefixIcon: const Icon(Icons.lock_open_outlined),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: confirmPasswordController,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: 'Confirmer le mot de passe',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      prefixIcon: const Icon(Icons.lock_outline),
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () async {
                        if (newPasswordController.text !=
                            confirmPasswordController.text) {
                          AppSnackbar.showError(
                            context,
                            'Les mots de passe ne correspondent pas',
                          );
                          return;
                        }

                        if (newPasswordController.text.length < 6) {
                          AppSnackbar.showError(
                            context,
                            'Minimum 6 caractères',
                          );
                          return;
                        }

                        try {
                          final credential = EmailAuthProvider.credential(
                            email: user.email!,
                            password: currentPasswordController.text,
                          );
                          await user.reauthenticateWithCredential(credential);
                          await user.updatePassword(newPasswordController.text);

                          if (mounted && context.mounted) {
                            Navigator.pop(context);
                            AppSnackbar.showSuccess(
                              context,
                              'Mot de passe mis à jour',
                            );
                          }
                        } catch (e) {
                          if (mounted && context.mounted) {
                            AppSnackbar.showError(
                              context,
                              'Erreur: mot de passe incorrect',
                            );
                          }
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Confirmer'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Annuler'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _logout(BuildContext context) {
    final parentContext = context;
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Déconnexion'),
        content: const Text('Êtes-vous sûr de vouloir vous déconnecter ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              await ref.read(firebaseAuthProvider.notifier).logout();
              if (parentContext.mounted) {
                parentContext.go('/login');
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.errorColor,
              foregroundColor: Colors.white,
            ),
            child: const Text('Déconnexion'),
          ),
        ],
      ),
    );
  }

  void _showDeleteAccountDialog(BuildContext context) {
    final parentContext = context;
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Supprimer le compte'),
        content: const Text(
          'Cette action est irréversible. Toutes vos données seront définitivement supprimées.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                final user = FirebaseAuth.instance.currentUser;
                Navigator.pop(dialogContext);
                if (user != null) {
                  await user.delete();
                }
                if (parentContext.mounted) {
                  parentContext.go('/login');
                }
              } catch (e) {
                if (parentContext.mounted) {
                  AppSnackbar.showError(
                    parentContext,
                    'Erreur: ${e.toString()}',
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.errorColor,
              foregroundColor: Colors.white,
            ),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }
}

class _MenuItem {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color? color;

  _MenuItem({
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.color,
  });
}

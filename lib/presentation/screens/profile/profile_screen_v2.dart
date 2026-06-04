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
import 'package:fin_trace/presentation/screens/accounts/accounts_screen.dart';
import 'package:fin_trace/presentation/screens/savings/savings_goals_screen.dart';
import 'package:fin_trace/presentation/screens/invoices/invoices_screen.dart';
import 'package:fin_trace/presentation/screens/premium/premium_screen.dart';
import 'package:fin_trace/presentation/screens/partners/partners_screen.dart';
import 'package:fin_trace/presentation/screens/mobile_money/mobile_money_management_screen.dart';
import 'package:fin_trace/presentation/screens/payment_methods/payment_methods_screen.dart';
import 'package:fin_trace/presentation/widgets/premium_aware_widget.dart';

class ProfileScreenV2 extends ConsumerStatefulWidget {
  const ProfileScreenV2({super.key});

  @override
  ConsumerState<ProfileScreenV2> createState() => _ProfileScreenV2State();
}

class _ProfileScreenV2State extends ConsumerState<ProfileScreenV2> {
  final ImagePicker _imagePicker = ImagePicker();
  bool _isUploadingPhoto = false;

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(firebaseAuthProvider);
    final isPremium = ref.watch(isPremiumUserProvider);

    return Scaffold(
      appBar: const PremiumAwareAppBar(title: 'Profil'),
      body: authState.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, st) => Center(child: Text('Erreur: $error')),
        data: (user) {
          if (user == null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.login, size: 48, color: AppColors.grey300),
                  const SizedBox(height: 16),
                  const Text('Veuillez vous connecter'),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => context.go('/login'),
                    child: const Text('Se connecter'),
                  ),
                ],
              ),
            );
          }

          return SingleChildScrollView(
            child: Column(
              children: [
                _buildProfileHeader(user, isPremium),
                const SizedBox(height: 8),
                _buildMenuSection(context, 'Gestion financière', [
                  _MenuItem(
                    icon: Icons.account_balance,
                    title: 'Mes comptes',
                    subtitle: 'Gérer vos comptes bancaires',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const AccountsScreen(),
                      ),
                    ),
                  ),
                  _MenuItem(
                    icon: Icons.savings,
                    title: 'Objectifs d\'épargne',
                    subtitle: 'Suivre vos objectifs',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const SavingsGoalsScreen(),
                      ),
                    ),
                  ),
                  _MenuItem(
                    icon: Icons.receipt_long,
                    title: 'Factures',
                    subtitle: 'Gérer vos factures',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const InvoicesScreen(),
                      ),
                    ),
                  ),
                  _MenuItem(
                    icon: Icons.phone_android,
                    title: 'Mobile Money',
                    subtitle: 'Synchroniser vos comptes',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            const MobileMoneyManagementScreen(),
                      ),
                    ),
                  ),
                ]),
                const Divider(height: 1),
                _buildMenuSection(context, 'Abonnement & Offres', [
                  _MenuItem(
                    icon: Icons.star,
                    title: 'Premium',
                    subtitle: isPremium
                        ? 'Gérer mon abonnement'
                        : 'Passer à Premium',
                    trailing: isPremium
                        ? Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.amber,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text(
                              'ACTIF',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          )
                        : null,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const PremiumScreen(),
                      ),
                    ),
                  ),
                  _MenuItem(
                    icon: Icons.card_giftcard,
                    title: 'Offres partenaires',
                    subtitle: 'Découvrir les réductions',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const PartnersScreen(),
                      ),
                    ),
                  ),
                  _MenuItem(
                    icon: Icons.payment,
                    title: 'Moyens de paiement',
                    subtitle: 'Gérer vos paiements',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const PaymentMethodsScreen(),
                      ),
                    ),
                  ),
                ]),
                const Divider(height: 1),
                _buildMenuSection(context, 'Paramètres', [
                  _MenuItem(
                    icon: Icons.notifications,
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
                                .read(userPreferencesNotifierProvider.notifier)
                                .toggleNotifications(value);
                          },
                        );
                      },
                    ),
                    onTap: null,
                  ),
                  _MenuItem(
                    icon: Icons.language,
                    title: 'Langue',
                    subtitle: ref.watch(languageProvider) == 'fr'
                        ? 'Français'
                        : 'English',
                    onTap: () => _showLanguageDialog(),
                  ),
                  _MenuItem(
                    icon: Icons.attach_money,
                    title: 'Devise',
                    subtitle: CurrencyService.getCurrencyName(
                      ref.watch(currencyProvider),
                    ),
                    onTap: () => _showCurrencyDialog(),
                  ),
                  _MenuItem(
                    icon: Icons.lock,
                    title: 'Sécurité',
                    subtitle: 'Changer le mot de passe',
                    onTap: () => _showSecurityDialog(user),
                  ),
                ]),
                const Divider(height: 1),
                _buildMenuSection(context, 'Compte', [
                  _MenuItem(
                    icon: Icons.logout,
                    title: 'Se déconnecter',
                    subtitle: null,
                    titleColor: Colors.red,
                    onTap: () => _logout(context),
                  ),
                  _MenuItem(
                    icon: Icons.delete_forever,
                    title: 'Supprimer le compte',
                    subtitle: null,
                    titleColor: Colors.red,
                    onTap: () => _showDeleteAccountDialog(context),
                  ),
                ]),
                const SizedBox(height: 24),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildProfileHeader(User user, bool isPremium) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primaryColor,
            AppColors.primaryColor.withValues(alpha: 0.7),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        children: [
          GestureDetector(
            onTap: _isUploadingPhoto ? null : _pickProfileImage,
            child: Stack(
              children: [
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 3),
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
          Text(
            user.email ?? 'Utilisateur',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          if (isPremium)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.amber,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.star, size: 16, color: Colors.white),
                  SizedBox(width: 4),
                  Text(
                    'Membre Premium',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                'Compte gratuit',
                style: TextStyle(color: Colors.white, fontSize: 12),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMenuSection(
    BuildContext context,
    String title,
    List<_MenuItem> items,
  ) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 8, bottom: 12),
            child: Row(
              children: [
                Container(
                  width: 4,
                  height: 16,
                  decoration: BoxDecoration(
                    color: AppColors.primaryColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[600],
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              children: items.asMap().entries.map((entry) {
                final index = entry.key;
                final item = entry.value;
                return Column(
                  children: [
                    _buildMenuItem(item),
                    if (index < items.length - 1)
                      Divider(
                        height: 1,
                        indent: 56,
                        endIndent: 16,
                        color: Colors.grey[200],
                      ),
                  ],
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuItem(_MenuItem item) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: item.onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: item.titleColor != null
                      ? item.titleColor!.withValues(alpha: 0.1)
                      : AppColors.primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  item.icon,
                  color: item.titleColor ?? AppColors.primaryColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: item.titleColor ?? Colors.grey[800],
                      ),
                    ),
                    if (item.subtitle != null)
                      Text(
                        item.subtitle!,
                        style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                      ),
                  ],
                ),
              ),
              item.trailing ??
                  (item.onTap != null
                      ? Icon(
                          Icons.chevron_right,
                          color: Colors.grey[400],
                          size: 20,
                        )
                      : const SizedBox.shrink()),
            ],
          ),
        ),
      ),
    );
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

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          language == 'fr' ? 'Sélectionner une devise' : 'Select Currency',
        ),
        content: StatefulBuilder(
          builder: (context, setState) {
            String selectedCurrency = currentCurrency;
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: currencies.map((currency) {
                final currencyInfo = CurrencyService.getCurrencyInfo(currency);
                final isSelected = currency == selectedCurrency;
                return ListTile(
                  title: Text('${currencyInfo.name} (${currencyInfo.symbol})'),
                  subtitle: Text(currency),
                  leading: Icon(
                    isSelected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    color: isSelected
                        ? Theme.of(context).primaryColor
                        : Colors.grey,
                  ),
                  onTap: () async {
                    final value = currency;
                    setState(() {
                      selectedCurrency = value;
                    });
                    await ref
                        .read(userPreferencesNotifierProvider.notifier)
                        .updateCurrency(value);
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
                  selected: isSelected,
                );
              }).toList(),
            );
          },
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

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          currentLanguage == 'fr'
              ? 'Sélectionner une langue'
              : 'Select Language',
        ),
        content: StatefulBuilder(
          builder: (context, setState) {
            String selectedLanguage = currentLanguage;
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: languages.map((lang) {
                final isSelected = lang['code']! == selectedLanguage;
                return ListTile(
                  title: Row(
                    children: [
                      Text(lang['flag']!, style: const TextStyle(fontSize: 24)),
                      const SizedBox(width: 12),
                      Text(lang['name']!),
                    ],
                  ),
                  leading: Icon(
                    isSelected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    color: isSelected
                        ? Theme.of(context).primaryColor
                        : Colors.grey,
                  ),
                  onTap: () async {
                    final value = lang['code']!;
                    setState(() {
                      selectedLanguage = value;
                    });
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
                  selected: isSelected,
                );
              }).toList(),
            );
          },
        ),
      ),
    );
  }

  void _showSecurityDialog(User user) {
    final currentPasswordController = TextEditingController();
    final newPasswordController = TextEditingController();
    final confirmPasswordController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Changer le mot de passe'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: currentPasswordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Mot de passe actuel',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: newPasswordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Nouveau mot de passe',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: confirmPasswordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Confirmer le mot de passe',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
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
                AppSnackbar.showError(context, 'Minimum 6 caractères');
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
                  AppSnackbar.showSuccess(context, 'Mot de passe mis à jour');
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
            child: const Text('Confirmer'),
          ),
        ],
      ),
    );
  }

  void _logout(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Déconnexion'),
        content: const Text('Êtes-vous sûr de vouloir vous déconnecter ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () {
              ref.read(firebaseAuthProvider.notifier).logout();
              if (mounted) {
                context.go('/login');
              }
            },
            child: const Text(
              'Déconnexion',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }

  void _showDeleteAccountDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer le compte'),
        content: const Text(
          'Cette action est irréversible. Toutes vos données seront supprimées.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () async {
              try {
                final user = FirebaseAuth.instance.currentUser;
                if (user != null) {
                  await user.delete();
                }
                if (mounted && context.mounted) {
                  Navigator.pop(context);
                  context.go('/login');
                }
              } catch (e) {
                if (mounted && context.mounted) {
                  AppSnackbar.showError(context, 'Erreur: ${e.toString()}');
                }
              }
            },
            child: const Text('Supprimer', style: TextStyle(color: Colors.red)),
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
  final Color? titleColor;

  _MenuItem({
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.titleColor,
  });
}

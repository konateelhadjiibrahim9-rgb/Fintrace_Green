import 'package:flutter/material.dart';
import '../../../core/utils/app_logger.dart';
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
import 'package:fin_trace/data/services/database_reset_service.dart';
import 'package:fin_trace/presentation/providers/firebase_auth_provider.dart';
import 'package:fin_trace/presentation/providers/user_preferences_provider.dart';
import 'package:fin_trace/presentation/providers/unified_transaction_provider.dart';
import 'package:fin_trace/presentation/providers/account_provider.dart';
import 'package:fin_trace/presentation/providers/mobile_money_provider.dart';
import 'package:fin_trace/presentation/providers/savings_goal_provider.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  late TextEditingController _emailController;
  late TextEditingController _currentPasswordController;
  late TextEditingController _newPasswordController;
  late TextEditingController _confirmPasswordController;
  final ImagePicker _imagePicker = ImagePicker();
  bool _showChangePassword = false;
  bool _isUploadingPhoto = false;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController();
    _currentPasswordController = TextEditingController();
    _newPasswordController = TextEditingController();
    _confirmPasswordController = TextEditingController();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(firebaseAuthProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('👤 Profil'), centerTitle: true),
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

          _emailController.text = user.email ?? '';

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Photo de profil
                Center(
                  child: GestureDetector(
                    onTap: _isUploadingPhoto ? null : _pickProfileImage,
                    child: Stack(
                      children: [
                        Container(
                          width: 120,
                          height: 120,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.primaryColor,
                              width: 2,
                            ),
                            color: AppColors.grey100,
                          ),
                          child: _isUploadingPhoto
                              ? const Center(child: CircularProgressIndicator())
                              : FutureBuilder<DocumentSnapshot>(
                                  future: FirebaseFirestore.instance
                                      .collection('users')
                                      .doc(user.uid)
                                      .get(),
                                  builder: (context, snapshot) {
                                    if (snapshot.hasData &&
                                        snapshot.data!.exists) {
                                      final userData =
                                          snapshot.data!.data()
                                              as Map<String, dynamic>?;
                                      final base64Photo =
                                          userData?['profilePhoto'] as String?;

                                      if (base64Photo != null &&
                                          base64Photo.isNotEmpty) {
                                        try {
                                          final imageBytes = base64Decode(
                                            base64Photo,
                                          );
                                          return ClipOval(
                                            child: Image.memory(
                                              imageBytes,
                                              fit: BoxFit.cover,
                                            ),
                                          );
                                        } catch (e) {
                                          AppLogger.error(
                                            '❌ Image decode error',
                                            e,
                                            StackTrace.current,
                                          );
                                        }
                                      }
                                    }
                                    return const Center(
                                      child: Icon(
                                        Icons.person,
                                        size: 60,
                                        color: AppColors.grey400,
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
                              decoration: BoxDecoration(
                                color: AppColors.primaryColor,
                                shape: BoxShape.circle,
                              ),
                              padding: const EdgeInsets.all(8),
                              child: const Icon(
                                Icons.camera_alt,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Informations utilisateur
                Text(
                  'Informations personnelles',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 16),

                // Email (lecture seule)
                TextFormField(
                  controller: _emailController,
                  readOnly: true,
                  decoration: InputDecoration(
                    labelText: 'Email',
                    prefixIcon: const Icon(Icons.email),
                    suffixIcon: const Icon(
                      Icons.check_circle,
                      color: Colors.green,
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Sécurité
                Text(
                  'Sécurité',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 16),

                // Changer le mot de passe
                if (!_showChangePassword)
                  ElevatedButton.icon(
                    onPressed: () {
                      setState(() => _showChangePassword = true);
                    },
                    icon: const Icon(Icons.lock),
                    label: const Text('Changer le mot de passe'),
                  )
                else ...[
                  TextFormField(
                    controller: _currentPasswordController,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: 'Mot de passe actuel',
                      prefixIcon: const Icon(Icons.lock),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _newPasswordController,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: 'Nouveau mot de passe',
                      prefixIcon: const Icon(Icons.lock_open),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _confirmPasswordController,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: 'Confirmer le mot de passe',
                      prefixIcon: const Icon(Icons.lock_open),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => _changePassword(user),
                          child: const Text('Confirmer'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            setState(() => _showChangePassword = false);
                            _currentPasswordController.clear();
                            _newPasswordController.clear();
                            _confirmPasswordController.clear();
                          },
                          child: const Text('Annuler'),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 24),

                // Paramètres
                Text(
                  'Paramètres',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 16),

                // Notifications
                Builder(
                  builder: (context) {
                    final notificationsEnabled = ref.watch(
                      notificationsEnabledProvider,
                    );
                    return SwitchListTile(
                      title: const Text('Activer les notifications'),
                      subtitle: const Text(
                        'Recevoir des alertes sur votre budget',
                      ),
                      value: notificationsEnabled,
                      onChanged: (value) {
                        ref
                            .read(userPreferencesNotifierProvider.notifier)
                            .toggleNotifications(value);
                      },
                    );
                  },
                ),
                const SizedBox(height: 12),

                // Devise
                Builder(
                  builder: (context) {
                    final currency = ref.watch(currencyProvider);
                    return ListTile(
                      title: const Text('Devise'),
                      subtitle: Text(currency),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _showCurrencyDialog(currency),
                    );
                  },
                ),
                const SizedBox(height: 12),

                // Langue
                Builder(
                  builder: (context) {
                    final language = ref.watch(languageProvider);
                    return ListTile(
                      title: const Text('Langue'),
                      subtitle: Text(language == 'fr' ? 'Français' : 'English'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _showLanguageDialog(language),
                    );
                  },
                ),
                const SizedBox(height: 24),

                // À propos
                Text(
                  'Application',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 16),
                ListTile(
                  leading: Icon(
                    Icons.info_outline,
                    color: AppColors.primaryColor,
                  ),
                  title: const Text('À propos'),
                  subtitle: const Text(
                    'Présentation, guide d\'utilisation et contact',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/about'),
                ),
                const SizedBox(height: 24),

                // Gestion des données
                Text(
                  'Gestion des données',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 16),

                // Réinitialiser la base de données
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () =>
                        _showResetDatabaseDialog(context, ref, user.uid),
                    icon: const Icon(Icons.delete_sweep),
                    label: const Text('Réinitialiser les données'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Cette action supprime toutes vos données financières (comptes, transactions, épargnes) mais conserve votre compte utilisateur.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.grey,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 24),

                // Déconnexion
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => _logout(context, ref),
                    icon: const Icon(Icons.logout),
                    label: const Text('Se déconnecter'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Supprimer le compte
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => _showDeleteAccountDialog(context, ref),
                    icon: const Icon(Icons.delete_forever, color: Colors.red),
                    label: const Text(
                      'Supprimer le compte',
                      style: TextStyle(color: Colors.red),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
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

          AppLogger.info('📸 Converting image to base64...');
          // Read image file
          final imageBytes = await File(image.path).readAsBytes();

          // Decode and compress image to reduce size
          AppLogger.info('🔧 Compressing image...');
          final decodedImage = img.decodeImage(imageBytes);
          if (decodedImage == null) throw Exception('Failed to decode image');

          // Compress to 85% quality JPEG (reduces size by ~70-80%)
          final compressedBytes = img.encodeJpg(decodedImage, quality: 85);
          final base64Image = base64Encode(compressedBytes);
          AppLogger.info(
            '✅ Image compressed and converted: ${(compressedBytes.length / 1024).toStringAsFixed(2)} KB (base64: ${(base64Image.length / 1024).toStringAsFixed(2)} KB)',
          );

          // Save to Firestore
          AppLogger.info('⚙️ Saving to Firestore...');
          await FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .set({
                'profilePhoto': base64Image,
                'photoUpdatedAt': FieldValue.serverTimestamp(),
              }, SetOptions(merge: true));
          AppLogger.info('✅ Photo saved to Firestore');

          if (mounted) {
            setState(() => _isUploadingPhoto = false);
            AppSnackbar.showSuccess(context, 'Photo mise à jour avec succès');
          }
        } catch (e) {
          AppLogger.error('❌ Upload error', e, StackTrace.current);
          if (mounted) {
            AppSnackbar.showError(context, 'Erreur upload: ${e.toString()}');
          }
        } finally {
          if (mounted) {
            setState(() => _isUploadingPhoto = false);
          }
        }
      }
    } catch (e) {
      AppLogger.error('❌ Image picker error', e, StackTrace.current);
      if (mounted) {
        AppSnackbar.showError(
          context,
          'Erreur sélection image: ${e.toString()}',
        );
      }
    }
  }

  Future<void> _changePassword(User user) async {
    if (_newPasswordController.text != _confirmPasswordController.text) {
      AppSnackbar.showError(context, 'Les mots de passe ne correspondent pas');
      return;
    }

    if (_newPasswordController.text.length < 6) {
      AppSnackbar.showError(
        context,
        'Le mot de passe doit contenir au moins 6 caractères',
      );
      return;
    }

    try {
      AppLogger.info('🔐 Attempting password change...');

      // Re-authenticate user
      final credential = EmailAuthProvider.credential(
        email: user.email!,
        password: _currentPasswordController.text,
      );

      await user.reauthenticateWithCredential(credential);

      // Update password
      await user.updatePassword(_newPasswordController.text);

      AppLogger.info('✅ Password changed successfully');

      if (mounted) {
        AppSnackbar.showSuccess(context, 'Mot de passe mis à jour');
        setState(() => _showChangePassword = false);
        _currentPasswordController.clear();
        _newPasswordController.clear();
        _confirmPasswordController.clear();
      }
    } on FirebaseAuthException catch (e) {
      AppLogger.error('❌ Password change error', e, StackTrace.current);
      if (mounted) {
        String errorMsg = 'Erreur: ';
        if (e.code == 'wrong-password') {
          errorMsg += 'Mot de passe actuel incorrect';
        } else if (e.code == 'weak-password') {
          errorMsg += 'Le mot de passe est trop faible';
        } else if (e.code == 'requires-recent-login') {
          // Afficher dialog de re-authentification
          _showReauthenticationDialog(user);
          return; // Ne pas afficher d'erreur, le dialog gère tout
        } else {
          errorMsg += e.message ?? 'Erreur inconnue';
        }
        AppSnackbar.showError(context, errorMsg);
      }
    } catch (e) {
      AppLogger.error('❌ Unexpected error', e, StackTrace.current);
      if (mounted) {
        AppSnackbar.showError(context, 'Erreur: ${e.toString()}');
      }
    }
  }

  void _showReauthenticationDialog(User user) {
    final TextEditingController reauthController = TextEditingController();

    showDialog(
      context: context,
      barrierDismissible: false, // Empêcher la fermeture
      builder: (context) => AlertDialog(
        title: const Text('🔐 Confirmation requise'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Pour votre sécurité, veuillez confirmer votre mot de passe actuel pour continuer.',
              style: TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: reauthController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Mot de passe actuel',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.lock),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              // Réinitialiser les champs
              setState(() {
                _showChangePassword = false;
                _currentPasswordController.clear();
                _newPasswordController.clear();
                _confirmPasswordController.clear();
              });
            },
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (reauthController.text.isEmpty) {
                AppSnackbar.showError(
                  context,
                  'Veuillez saisir votre mot de passe',
                );
                return;
              }

              // Capturer le contexte avant les opérations asynchrones
              final dialogContext = context;
              try {
                // Re-authentifier avec le mot de passe saisi
                final credential = EmailAuthProvider.credential(
                  email: user.email!,
                  password: reauthController.text,
                );

                await user.reauthenticateWithCredential(credential);

                // Maintenant réessayer de changer le mot de passe
                await user.updatePassword(_newPasswordController.text);

                AppLogger.info('✅ Password changed successfully after re-auth');

                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop(); // Fermer le dialog
                  AppSnackbar.showSuccess(
                    dialogContext,
                    'Mot de passe mis à jour',
                  );
                  setState(() => _showChangePassword = false);
                  _currentPasswordController.clear();
                  _newPasswordController.clear();
                  _confirmPasswordController.clear();
                }
              } on FirebaseAuthException catch (e) {
                if (dialogContext.mounted) {
                  if (e.code == 'wrong-password') {
                    AppSnackbar.showError(
                      dialogContext,
                      'Mot de passe incorrect',
                    );
                  } else {
                    AppSnackbar.showError(
                      dialogContext,
                      'Erreur: ${e.message}',
                    );
                  }
                }
              } catch (e) {
                if (dialogContext.mounted) {
                  AppSnackbar.showError(
                    dialogContext,
                    'Erreur: ${e.toString()}',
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

  void _showCurrencyDialog(String currentCurrency) {
    final currencies = ['XOF', 'EUR', 'USD'];

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sélectionner une devise'),
        content: StatefulBuilder(
          builder: (context, setState) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: currencies.map((currency) {
                final isSelected = currentCurrency == currency;
                return ListTile(
                  title: Text(currency),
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
                    try {
                      await ref
                          .read(userPreferencesNotifierProvider.notifier)
                          .updateCurrency(value);
                      if (mounted && context.mounted) {
                        Navigator.pop(context);
                        AppSnackbar.showSuccess(context, 'Devise mise à jour');
                      }
                    } catch (e) {
                      if (mounted && context.mounted) {
                        AppSnackbar.showError(
                          context,
                          'Erreur: ${e.toString()}',
                        );
                      }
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

  void _showLanguageDialog(String currentLanguage) {
    final languages = [
      {'code': 'fr', 'name': 'Français'},
      {'code': 'en', 'name': 'English'},
    ];

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sélectionner une langue'),
        content: StatefulBuilder(
          builder: (context, setState) {
            String selectedLanguage = currentLanguage;
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: languages.map((lang) {
                final isSelected = lang['code']! == selectedLanguage;
                return ListTile(
                  title: Text(lang['name']!),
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
                    try {
                      await ref
                          .read(userPreferencesNotifierProvider.notifier)
                          .updateLanguage(value);
                      if (mounted && context.mounted) {
                        Navigator.pop(context);
                        AppSnackbar.showSuccess(context, 'Langue mise à jour');
                      }
                    } catch (e) {
                      if (mounted && context.mounted) {
                        AppSnackbar.showError(
                          context,
                          'Erreur: ${e.toString()}',
                        );
                      }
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

  void _showResetDatabaseDialog(
    BuildContext context,
    WidgetRef ref,
    String userId,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber, color: Colors.orange),
            SizedBox(width: 8),
            Text('Réinitialiser les données'),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Cette action va supprimer définitivement :',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 12),
            Text('• Tous vos comptes bancaires'),
            Text('• Tous vos comptes Mobile Money'),
            Text('• Toutes vos transactions'),
            Text('• Tous vos objectifs d\'épargne'),
            Text('• Vos méthodes de paiement'),
            SizedBox(height: 16),
            Text(
              '⚠️ Cette action est irréversible.',
              style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Text(
              'Votre compte utilisateur et vos préférences seront conservés.',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await _resetDatabase(context, ref, userId);
            },
            child: const Text(
              'Réinitialiser',
              style: TextStyle(
                color: Colors.orange,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _resetDatabase(
    BuildContext context,
    WidgetRef ref,
    String userId,
  ) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 20),
            Text('Réinitialisation en cours...'),
          ],
        ),
      ),
    );

    try {
      AppLogger.info('🗑️ Début réinitialisation base de données pour $userId');

      final resetService = DatabaseResetService();
      final report = await resetService.resetUserDatabase(userId);

      // Fermer le dialogue de chargement
      if (context.mounted) {
        Navigator.pop(context);
      }

      if (report.success) {
        // Rafraîchir tous les providers
        ref.invalidate(unifiedTotalBalanceProvider(userId));
        ref.invalidate(accountsProvider(userId));
        ref.invalidate(mobileMoneyAccountsProvider(userId));
        ref.invalidate(savingsGoalNotifierProvider);

        AppLogger.info('✅ Réinitialisation terminée: ${report.summary}');

        if (context.mounted) {
          // Afficher le rapport de suppression
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: const Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.green),
                  SizedBox(width: 8),
                  Text('Réinitialisation terminée'),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(report.summary),
                    const SizedBox(height: 16),
                    const Text(
                      'Total éléments supprimés:',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text('${report.totalDeleted} élément(s)'),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('OK'),
                ),
              ],
            ),
          );
        }
      } else {
        AppLogger.error('❌ Échec réinitialisation: ${report.errorMessage}');
        if (context.mounted) {
          AppSnackbar.showError(
            context,
            'Erreur lors de la réinitialisation: ${report.errorMessage}',
          );
        }
      }
    } catch (e, stackTrace) {
      AppLogger.error(
        '❌ Erreur réinitialisation base de données',
        e,
        stackTrace,
      );

      // Fermer le dialogue de chargement
      if (context.mounted) {
        Navigator.pop(context);
      }

      if (context.mounted) {
        AppSnackbar.showError(
          context,
          'Erreur lors de la réinitialisation: ${e.toString()}',
        );
      }
    }
  }

  void _logout(BuildContext context, WidgetRef ref) {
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

  void _showDeleteAccountDialog(BuildContext context, WidgetRef ref) {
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
                AppLogger.info('🗑️ Deleting user account...');
                final user = FirebaseAuth.instance.currentUser;
                if (user != null) {
                  await user.delete();
                  AppLogger.info('✅ Account deleted');
                }
                if (mounted && context.mounted) {
                  Navigator.pop(context);
                  context.go('/login');
                }
              } catch (e) {
                AppLogger.error(
                  '❌ Account deletion error',
                  e,
                  StackTrace.current,
                );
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

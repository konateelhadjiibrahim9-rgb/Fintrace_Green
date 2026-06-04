import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_trace/data/models/settings_model.dart' as settings_model;
import 'package:fin_trace/presentation/providers/settings_provider.dart';
import 'package:fin_trace/core/constants/app_colors.dart';

class AdvancedSettingsScreen extends ConsumerStatefulWidget {
  const AdvancedSettingsScreen({super.key});

  @override
  ConsumerState<AdvancedSettingsScreen> createState() =>
      _AdvancedSettingsScreenState();
}

class _AdvancedSettingsScreenState extends ConsumerState<AdvancedSettingsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(userSettingsStreamProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Paramètres Avancés'),
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.visibility_outlined), text: 'Apparence'),
            Tab(icon: Icon(Icons.security_outlined), text: 'Sécurité'),
            Tab(icon: Icon(Icons.backup_outlined), text: 'Données'),
            Tab(icon: Icon(Icons.info_outlined), text: 'À propos'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildAppearanceTab(settings),
          _buildSecurityTab(settings),
          _buildDataTab(settings),
          _buildAboutTab(),
        ],
      ),
    );
  }

  Widget _buildAppearanceTab(
    AsyncValue<settings_model.SettingsModel> settings,
  ) {
    return settings.when(
      data: (settingsData) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildSectionTitle('Thème'),
          _buildDropdownTile(
            'Mode d\'affichage',
            settingsData.getThemeModeLabel(),
            [
              _DropdownOption('Clair', settings_model.ThemeMode.light),
              _DropdownOption('Sombre', settings_model.ThemeMode.dark),
              _DropdownOption('Système', settings_model.ThemeMode.system),
            ],
            onChanged: (value) {
              if (value is settings_model.ThemeMode) {
                ref.read(settingsNotifierProvider.notifier).setThemeMode(value);
              }
            },
          ),
          const SizedBox(height: 24),
          _buildSectionTitle('Format'),
          _buildDropdownTile(
            'Format de date',
            settingsData.getDateFormatLabel(),
            [
              _DropdownOption('dd/MM/yyyy', settings_model.DateFormat.ddMMyyyy),
              _DropdownOption('mm/dd/yyyy', settings_model.DateFormat.mmDdyyyy),
              _DropdownOption('yyyy/mm/dd', settings_model.DateFormat.yyyyMmDd),
            ],
            onChanged: (value) {
              if (value is settings_model.DateFormat) {
                ref
                    .read(settingsNotifierProvider.notifier)
                    .setDateFormat(value);
              }
            },
          ),
          _buildDropdownTile(
            'Affichage de la devise',
            settingsData.getCurrencyDisplayLabel(),
            [
              _DropdownOption(
                'Symbole (XOF)',
                settings_model.CurrencyDisplay.symbol,
              ),
              _DropdownOption(
                'Code (XOF)',
                settings_model.CurrencyDisplay.code,
              ),
              _DropdownOption('Les deux', settings_model.CurrencyDisplay.both),
            ],
            onChanged: (value) {
              if (value is settings_model.CurrencyDisplay) {
                ref
                    .read(settingsNotifierProvider.notifier)
                    .setCurrencyDisplay(value);
              }
            },
          ),
        ],
      ),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(child: Text('Erreur: $error')),
    );
  }

  Widget _buildSecurityTab(AsyncValue<settings_model.SettingsModel> settings) {
    return settings.when(
      data: (settingsData) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildSectionTitle('Authentification'),
          SwitchListTile(
            title: const Text('Authentification biométrique'),
            subtitle: const Text('Empreinte/Reconnaissance faciale'),
            value: settingsData.enableBiometric,
            onChanged: (value) {
              ref
                  .read(settingsNotifierProvider.notifier)
                  .setBiometricEnabled(value);
            },
          ),
          const Divider(),
          _buildSectionTitle('Session'),
          ListTile(
            title: const Text('Timeout inactivité'),
            subtitle: const Text('5 minutes'),
            trailing: const Icon(Icons.navigate_next),
            onTap: () {},
          ),
          ListTile(
            title: const Text('Sessions actives'),
            subtitle: const Text('1 appareil'),
            trailing: const Icon(Icons.navigate_next),
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Gestion des sessions')),
              );
            },
          ),
          const SizedBox(height: 24),
          _buildSectionTitle('Confidentialité'),
          SwitchListTile(
            title: const Text('Partage d\'analytics anonymes'),
            subtitle: const Text('Aide à améliorer l\'application'),
            value: settingsData.shareAnonymousAnalytics,
            onChanged: (value) {
              // Handle analytics toggle
            },
          ),
        ],
      ),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(child: Text('Erreur: $error')),
    );
  }

  Widget _buildDataTab(AsyncValue<settings_model.SettingsModel> settings) {
    return settings.when(
      data: (settingsData) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildSectionTitle('Sauvegarde automatique'),
          SwitchListTile(
            title: const Text('Sauvegarde automatique'),
            subtitle: const Text('Sauvegarder régulièrement vos données'),
            value: settingsData.autoBackup,
            onChanged: (value) {
              ref.read(settingsNotifierProvider.notifier).setAutoBackup(value);
            },
          ),
          if (settingsData.autoBackup) ...[
            ListTile(
              title: const Text('Fréquence de sauvegarde'),
              subtitle: Text(
                'Tous les ${settingsData.autoBackupFrequencyDays} jours',
              ),
              trailing: const Icon(Icons.navigate_next),
              onTap: () {
                _showFrequencyDialog(settingsData);
              },
            ),
          ],
          const Divider(),
          _buildSectionTitle('Opérations'),
          ListTile(
            leading: Icon(
              Icons.cloud_upload_outlined,
              color: AppColors.primaryColor,
            ),
            title: const Text('Sauvegarder maintenant'),
            onTap: () {
              ref.read(settingsNotifierProvider.notifier).performBackup();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Sauvegarde en cours...')),
              );
            },
          ),
          ListTile(
            leading: Icon(
              Icons.cloud_download_outlined,
              color: AppColors.primaryColor,
            ),
            title: const Text('Restaurer à partir d\'une sauvegarde'),
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Restauration en cours...')),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.download_outlined, color: Colors.orange),
            title: const Text('Exporter les paramètres'),
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Export en cours...')),
              );
            },
          ),
          const Divider(),
          _buildSectionTitle('Danger'),
          ListTile(
            leading: const Icon(Icons.delete_outlined, color: Colors.red),
            title: const Text('Supprimer toutes les données'),
            subtitle: const Text('Cette action est irréversible'),
            onTap: () {
              _showDeleteConfirmation();
            },
          ),
        ],
      ),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(child: Text('Erreur: $error')),
    );
  }

  Widget _buildAboutTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Center(
          child: Column(
            children: [
              const SizedBox(height: 24),
              Icon(
                Icons.account_balance_wallet_outlined,
                size: 64,
                color: AppColors.primaryColor,
              ),
              const SizedBox(height: 16),
              Text(
                'FinTrace',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                'Version 1.0.0',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ),
        const SizedBox(height: 32),
        _buildSectionTitle('Informations'),
        ListTile(
          title: const Text('À propos'),
          subtitle: const Text('En savoir plus sur FinTrace'),
          trailing: const Icon(Icons.navigate_next),
          onTap: () {
            _showAboutDialog();
          },
        ),
        ListTile(
          title: const Text('Conditions d\'utilisation'),
          trailing: const Icon(Icons.navigate_next),
          onTap: () {},
        ),
        ListTile(
          title: const Text('Politique de confidentialité'),
          trailing: const Icon(Icons.navigate_next),
          onTap: () {},
        ),
        const SizedBox(height: 16),
        _buildSectionTitle('Support'),
        ListTile(
          title: const Text('Contacter le support'),
          trailing: const Icon(Icons.navigate_next),
          onTap: () {},
        ),
        ListTile(
          title: const Text('Signaler un problème'),
          trailing: const Icon(Icons.navigate_next),
          onTap: () {},
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Text(
        title,
        style: Theme.of(
          context,
        ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildDropdownTile(
    String title,
    String value,
    List<_DropdownOption> options, {
    required ValueChanged<dynamic> onChanged,
  }) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey[300]!),
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        title: Text(title),
        trailing: PopupMenuButton(
          onSelected: onChanged,
          itemBuilder: (context) => options
              .map(
                (option) => PopupMenuItem(
                  value: option.value,
                  child: Text(option.label),
                ),
              )
              .toList(),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(value, style: Theme.of(context).textTheme.bodyMedium),
                const Icon(Icons.arrow_drop_down),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showFrequencyDialog(settings_model.SettingsModel settings) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Fréquence de sauvegarde'),
        content: StatefulBuilder(
          builder: (context, setState) {
            int selectedFrequency = settings.autoBackupFrequencyDays;
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildFrequencyOption(
                  context,
                  label: 'Quotidienne',
                  value: 1,
                  selectedValue: selectedFrequency,
                  onSelect: (value) {
                    setState(() {
                      selectedFrequency = value;
                    });
                    ref
                        .read(settingsNotifierProvider.notifier)
                        .setAutoBackupFrequency(value);
                    Navigator.pop(context);
                  },
                ),
                _buildFrequencyOption(
                  context,
                  label: 'Hebdomadaire',
                  value: 7,
                  selectedValue: selectedFrequency,
                  onSelect: (value) {
                    setState(() {
                      selectedFrequency = value;
                    });
                    ref
                        .read(settingsNotifierProvider.notifier)
                        .setAutoBackupFrequency(value);
                    Navigator.pop(context);
                  },
                ),
                _buildFrequencyOption(
                  context,
                  label: 'Mensuelle',
                  value: 30,
                  selectedValue: selectedFrequency,
                  onSelect: (value) {
                    setState(() {
                      selectedFrequency = value;
                    });
                    ref
                        .read(settingsNotifierProvider.notifier)
                        .setAutoBackupFrequency(value);
                    Navigator.pop(context);
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildFrequencyOption(
    BuildContext context, {
    required String label,
    required int value,
    required int selectedValue,
    required Function(int) onSelect,
  }) {
    final isSelected = value == selectedValue;
    return ListTile(
      title: Text(label),
      leading: Icon(
        isSelected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
        color: isSelected ? Theme.of(context).primaryColor : Colors.grey,
      ),
      onTap: () => onSelect(value),
      selected: isSelected,
    );
  }

  void _showDeleteConfirmation() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer toutes les données'),
        content: const Text(
          'Êtes-vous sûr(e)? Cette action supprimera tous vos paramètres et données. '
          'Cette action est irréversible.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () {
              ref.read(settingsNotifierProvider.notifier).deleteAllUserData();
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Données supprimées')),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }

  void _showAboutDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('À propos de FinTrace'),
        content: const Text(
          'FinTrace est une application de gestion financière personnelle '
          'conçue pour le marché ivoirien. Elle offre des outils complets '
          'de suivi des transactions, budgets et analyses financières.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }
}

class _DropdownOption<T> {
  final String label;
  final T value;

  _DropdownOption(this.label, this.value);
}

/// EXEMPLE D'INTÉGRATION DU SDK DE TRACKING
///
/// Ce fichier montre comment intégrer le tracking dans les écrans existants
/// de FinTrace. Copiez ces patterns dans vos écrans.
// ignore_for_file: dangling_library_doc_comments

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/user_tracking_provider.dart';
import '../../widgets/tracking/tracking_widgets.dart';
import '../../../data/services/user_tracking_service.dart';

// =============================================================================
// EXEMPLE 1: Écran avec TrackingMixin (StatefulWidget)
// =============================================================================

class ExampleHomeScreen extends ConsumerStatefulWidget {
  const ExampleHomeScreen({super.key});

  @override
  ConsumerState<ExampleHomeScreen> createState() => _ExampleHomeScreenState();
}

class _ExampleHomeScreenState extends ConsumerState<ExampleHomeScreen>
    with TrackingMixin {
  @override
  String get pageName => '/home';

  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    // Track automatique de la vue de page via le mixin
    trackPageView();
  }

  void _onAddTransaction() {
    // Track le clic sur le bouton
    trackElementClick('add_transaction_fab');

    // Navigation
    Navigator.pushNamed(context, '/transactions/add');
  }

  void _onViewProfile() {
    // Track la navigation
    trackNavigation(
      fromPage: '/home',
      toPage: '/profile',
      navigationType: 'push',
    );

    Navigator.pushNamed(context, '/profile');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Accueil'),
        actions: [
          // IconButton avec tracking
          TrackedIconButton(
            elementId: 'profile_button',
            pageName: pageName,
            onPressed: _onViewProfile,
            icon: const Icon(Icons.person),
          ),
        ],
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: [
          // Dashboard
          _buildDashboard(),
          // Transactions
          _buildTransactionsList(),
          // Settings
          _buildSettings(),
        ],
      ),
      floatingActionButton: TrackedFAB(
        elementId: 'add_transaction_fab',
        pageName: pageName,
        onPressed: _onAddTransaction,
        tooltip: 'Ajouter une transaction',
        child: const Icon(Icons.add),
      ),
      bottomNavigationBar: TrackedBottomNavBar(
        pageName: pageName,
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.list),
            label: 'Transactions',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings),
            label: 'Paramètres',
          ),
        ],
      ),
    );
  }

  Widget _buildDashboard() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Card avec tracking
        TrackedGestureDetector(
          elementId: 'balance_card',
          pageName: pageName,
          onTap: () => _showBalanceDetails(),
          child: Card(
            child: ListTile(
              title: const Text('Solde total'),
              subtitle: const Text('500,000 FCFA'),
              trailing: const Icon(Icons.arrow_forward_ios),
            ),
          ),
        ),

        // Bouton avec tracking
        TrackedButton(
          elementId: 'view_analytics_button',
          pageName: pageName,
          onPressed: () => _navigateToAnalytics(),
          metadata: {'button_type': 'secondary'},
          child: const Text('Voir les statistiques'),
        ),
      ],
    );
  }

  Widget _buildTransactionsList() {
    return ListView.builder(
      itemCount: 10,
      itemBuilder: (context, index) {
        return TrackedListTile(
          elementId: 'transaction_item_$index',
          pageName: pageName,
          title: Text('Transaction #$index'),
          subtitle: Text('${index * 1000} FCFA'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => _viewTransactionDetails(index),
        );
      },
    );
  }

  Widget _buildSettings() {
    return ListView(
      children: [
        // Switch avec tracking
        ListTile(
          title: const Text('Notifications'),
          trailing: TrackedSwitch(
            elementId: 'notifications_switch',
            pageName: pageName,
            value: true,
            onChanged: (value) => _toggleNotifications(value),
          ),
        ),

        // Dropdown avec tracking
        ListTile(
          title: const Text('Devise'),
          trailing: TrackedDropdownButton<String>(
            elementId: 'currency_dropdown',
            pageName: pageName,
            value: 'XOF',
            items: const [
              DropdownMenuItem(value: 'XOF', child: Text('FCFA')),
              DropdownMenuItem(value: 'EUR', child: Text('EUR')),
              DropdownMenuItem(value: 'USD', child: Text('USD')),
            ],
            onChanged: (value) => _changeCurrency(value),
          ),
        ),
      ],
    );
  }

  void _showBalanceDetails() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Détails du solde'),
        content: const Text('Votre solde total est de 500,000 FCFA'),
        actions: [
          TrackedButton(
            elementId: 'close_dialog_button',
            pageName: pageName,
            onPressed: () => Navigator.pop(context),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  void _navigateToAnalytics() {
    Navigator.pushNamed(context, '/analytics');
  }

  void _viewTransactionDetails(int index) {
    Navigator.pushNamed(context, '/transactions/$index');
  }

  void _toggleNotifications(bool value) {
    // Logique de toggle
  }

  void _changeCurrency(String? value) {
    // Logique de changement de devise
  }
}

// =============================================================================
// EXEMPLE 2: Écran avec Tracking complet (ajout de transaction)
// =============================================================================

class ExampleAddTransactionScreen extends ConsumerStatefulWidget {
  const ExampleAddTransactionScreen({super.key});

  @override
  ConsumerState<ExampleAddTransactionScreen> createState() =>
      _ExampleAddTransactionScreenState();
}

class _ExampleAddTransactionScreenState
    extends ConsumerState<ExampleAddTransactionScreen>
    with TrackingMixin {
  @override
  String get pageName => '/transactions/add';

  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();
  String _selectedType = 'expense';
  String? _currentActionId;

  @override
  void initState() {
    super.initState();
    trackPageView();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _createTransaction() async {
    // Validation
    final amount = double.tryParse(_amountController.text);
    if (amount == null || amount <= 0) {
      // Track l'erreur de validation
      trackError(
        'VALIDATION_ERROR',
        'Montant invalide',
        component: 'amount_field',
      );

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez entrer un montant valide')),
      );
      return;
    }

    // Démarrer le tracking de l'action
    _currentActionId = await trackActionStart(
      actionType: 'create_transaction',
      metadata: {
        'amount': amount,
        'type': _selectedType,
        'has_description': _descriptionController.text.isNotEmpty,
      },
    );

    final stopwatch = Stopwatch()..start();

    try {
      // Simuler la création (remplacez par votre logique)
      await Future.delayed(const Duration(seconds: 1));

      // Succès
      stopwatch.stop();

      await tracking.trackActionEnd(
        actionId: _currentActionId!,
        actionType: 'create_transaction',
        status: ActionStatus.success,
        page: pageName,
        duration: stopwatch.elapsedMilliseconds,
        result: {
          'transactionId': 'tx_${DateTime.now().millisecondsSinceEpoch}',
          'amount': amount,
          'type': _selectedType,
        },
      );

      // Méthode de convenance
      await tracking.trackTransactionSuccess(
        transactionId: 'tx_${DateTime.now().millisecondsSinceEpoch}',
        amount: amount,
        type: _selectedType,
        category: 'general',
        duration: stopwatch.elapsedMilliseconds,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Transaction créée avec succès!')),
        );
        Navigator.pop(context);
      }
    } catch (error) {
      // Échec
      stopwatch.stop();

      await tracking.trackActionEnd(
        actionId: _currentActionId!,
        actionType: 'create_transaction',
        status: ActionStatus.failure,
        page: pageName,
        duration: stopwatch.elapsedMilliseconds,
        errorCode: 'CREATE_FAILED',
        errorMessage: error.toString(),
      );

      await tracking.trackTransactionFailure(
        errorCode: 'CREATE_FAILED',
        errorMessage: error.toString(),
        duration: stopwatch.elapsedMilliseconds,
      );

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Erreur: $error')));
      }
    }
  }

  TrackingNotifier get tracking => ref.read(trackingProvider);

  @override
  Widget build(BuildContext context) {
    return TrackedScreen(
      pageName: pageName,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Nouvelle Transaction'),
          leading: TrackedIconButton(
            elementId: 'back_button',
            pageName: pageName,
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back),
          ),
        ),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Type de transaction (SegmentedButton avec tracking)
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                    value: 'expense',
                    label: Text('Dépense'),
                    icon: Icon(Icons.arrow_downward),
                  ),
                  ButtonSegment(
                    value: 'income',
                    label: Text('Revenu'),
                    icon: Icon(Icons.arrow_upward),
                  ),
                ],
                selected: {_selectedType},
                onSelectionChanged: (Set<String> newSelection) {
                  trackElementClick(
                    'type_selector_${newSelection.first}',
                    metadata: {'previous_type': _selectedType},
                  );
                  setState(() {
                    _selectedType = newSelection.first;
                  });
                },
              ),

              const SizedBox(height: 16),

              // Montant
              TextField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Montant',
                  suffixText: 'FCFA',
                  border: OutlineInputBorder(),
                ),
                onChanged: (value) {
                  // Track l'input (optionnel - attention aux performances)
                  // tracking.trackEvent(
                  //   eventType: TrackingEventType.input,
                  //   eventName: 'amount_input',
                  //   page: pageName,
                  // );
                },
              ),

              const SizedBox(height: 16),

              // Description
              TextField(
                controller: _descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Description (optionnel)',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),

              const Spacer(),

              // Bouton de création
              TrackedButton(
                elementId: 'create_transaction_button',
                pageName: pageName,
                onPressed: _createTransaction,
                metadata: {
                  'button_type': 'primary',
                  'form_valid': _amountController.text.isNotEmpty,
                },
                child: const Text('Créer la transaction'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// EXEMPLE 3: Écran avec TrackedScreen wrapper (simple)
// =============================================================================

class ExampleSimpleScreen extends ConsumerWidget {
  const ExampleSimpleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return TrackedScreen(
      pageName: '/simple',
      child: Scaffold(
        appBar: AppBar(title: const Text('Écran Simple')),
        body: Center(
          child: TrackedButton(
            elementId: 'simple_button',
            pageName: '/simple',
            onPressed: () {
              // Action
            },
            child: const Text('Cliquez-moi'),
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// EXEMPLE 4: Utilisation avancée avec navigation
// =============================================================================

class ExampleNavigationScreen extends ConsumerStatefulWidget {
  const ExampleNavigationScreen({super.key});

  @override
  ConsumerState<ExampleNavigationScreen> createState() =>
      _ExampleNavigationScreenState();
}

class _ExampleNavigationScreenState
    extends ConsumerState<ExampleNavigationScreen>
    with TrackingMixin {
  @override
  String get pageName => '/navigation_demo';

  @override
  void initState() {
    super.initState();
    trackPageView();
  }

  void _navigateTo(String route) {
    // Track la navigation avant de naviguer
    trackNavigation(fromPage: pageName, toPage: route, navigationType: 'push');

    Navigator.pushNamed(context, route);
  }

  void _showBottomSheet() {
    trackElementClick('show_bottom_sheet_button');

    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Options'),
            TrackedListTile(
              elementId: 'bottom_sheet_option_1',
              pageName: pageName,
              title: const Text('Option 1'),
              onTap: () {
                Navigator.pop(context);
                // Action
              },
            ),
            TrackedListTile(
              elementId: 'bottom_sheet_option_2',
              pageName: pageName,
              title: const Text('Option 2'),
              onTap: () {
                Navigator.pop(context);
                // Action
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showDialog() {
    trackElementClick('show_dialog_button');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmer'),
        content: const Text('Êtes-vous sûr ?'),
        actions: [
          TrackedButton(
            elementId: 'dialog_cancel',
            pageName: pageName,
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          TrackedButton(
            elementId: 'dialog_confirm',
            pageName: pageName,
            onPressed: () {
              Navigator.pop(context);
              // Action
            },
            child: const Text('Confirmer'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Navigation Demo')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TrackedListTile(
            elementId: 'navigate_to_profile',
            pageName: pageName,
            title: const Text('Aller au profil'),
            trailing: const Icon(Icons.arrow_forward),
            onTap: () => _navigateTo('/profile'),
          ),
          TrackedListTile(
            elementId: 'navigate_to_settings',
            pageName: pageName,
            title: const Text('Aller aux paramètres'),
            trailing: const Icon(Icons.arrow_forward),
            onTap: () => _navigateTo('/settings'),
          ),
          TrackedListTile(
            elementId: 'show_bottom_sheet',
            pageName: pageName,
            title: const Text('Afficher le bottom sheet'),
            trailing: const Icon(Icons.arrow_upward),
            onTap: _showBottomSheet,
          ),
          TrackedListTile(
            elementId: 'show_dialog',
            pageName: pageName,
            title: const Text('Afficher le dialog'),
            trailing: const Icon(Icons.chat_bubble),
            onTap: _showDialog,
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// EXEMPLE 5: Tracking des erreurs
// =============================================================================

class ExampleErrorTrackingScreen extends ConsumerStatefulWidget {
  const ExampleErrorTrackingScreen({super.key});

  @override
  ConsumerState<ExampleErrorTrackingScreen> createState() =>
      _ExampleErrorTrackingScreenState();
}

class _ExampleErrorTrackingScreenState
    extends ConsumerState<ExampleErrorTrackingScreen>
    with TrackingMixin {
  @override
  String get pageName => '/error_demo';

  @override
  void initState() {
    super.initState();
    trackPageView();
  }

  void _simulateNetworkError() {
    try {
      throw Exception('Network timeout');
    } catch (e) {
      trackError(
        'NETWORK_ERROR',
        'Connexion internet instable',
        component: 'network_request',
      );

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Erreur réseau simulée')));
    }
  }

  void _simulateValidationError() {
    trackError(
      'VALIDATION_ERROR',
      'Champ email requis',
      component: 'email_field',
    );

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Erreur de validation simulée')),
    );
  }

  void _simulateServerError() {
    trackError(
      'SERVER_ERROR',
      'Erreur interne du serveur',
      component: 'api_request',
    );

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Erreur serveur simulée')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Error Tracking Demo')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TrackedButton(
              elementId: 'simulate_network_error',
              pageName: pageName,
              onPressed: _simulateNetworkError,
              child: const Text('Simuler erreur réseau'),
            ),
            const SizedBox(height: 16),
            TrackedButton(
              elementId: 'simulate_validation_error',
              pageName: pageName,
              onPressed: _simulateValidationError,
              child: const Text('Simuler erreur validation'),
            ),
            const SizedBox(height: 16),
            TrackedButton(
              elementId: 'simulate_server_error',
              pageName: pageName,
              onPressed: _simulateServerError,
              child: const Text('Simuler erreur serveur'),
            ),
          ],
        ),
      ),
    );
  }
}

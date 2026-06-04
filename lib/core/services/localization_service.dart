class LocalizationService {
  static final Map<String, Map<String, String>> _translations = {
    'fr': {
      // Navigation
      'home': 'Accueil',
      'transactions': 'Transactions',
      'budget': 'Budget',
      'ai_analytics': 'Analyses IA',
      'profile': 'Profil',

      // Dashboard
      'welcome': 'Bienvenue',
      'balance': 'Solde',
      'income': 'Revenus',
      'expenses': 'Dépenses',
      'recent_transactions': 'Transactions récentes',
      'budget_overview': 'Aperçu du budget',
      'view_all': 'Voir tout',

      // Transactions
      'add_transaction': 'Ajouter une transaction',
      'all_transactions': 'Toutes les transactions',
      'filter': 'Filtrer',
      'search': 'Rechercher',
      'amount': 'Montant',
      'category': 'Catégorie',
      'date': 'Date',
      'description': 'Description',
      'type': 'Type',

      // Budget
      'add_budget': 'Ajouter un budget',
      'budget_limit': 'Limite budgétaire',
      'spent': 'Dépensé',
      'remaining': 'Restant',
      'budget_exceeded': 'Budget dépassé',
      'on_track': 'Sur la bonne voie',

      // Profile
      'my_profile': 'Mon profil',
      'financial_management': 'Gestion financière',
      'my_accounts': 'Mes comptes',
      'savings_goals': 'Objectifs d\'épargne',
      'invoices': 'Factures',
      'mobile_money': 'Mobile Money',
      'subscription_offers': 'Abonnement & Offres',
      'premium': 'Premium',
      'partner_offers': 'Offres partenaires',
      'payment_methods': 'Moyens de paiement',
      'settings': 'Paramètres',
      'notifications': 'Notifications',
      'language': 'Langue',
      'currency': 'Devise',
      'security': 'Sécurité',
      'account': 'Compte',
      'logout': 'Se déconnecter',
      'delete_account': 'Supprimer le compte',

      // AI Analytics
      'insights': 'Insights',
      'predictions': 'Prédictions',
      'trends': 'Tendances',
      'recommendations': 'Conseils',
      'ai_analysis': 'Analyse IA',
      'spending_patterns': 'Habitudes de dépenses',
      'financial_forecast': 'Prévisions financières',

      // Premium
      'upgrade_to_premium': 'Passer à Premium',
      'monthly': 'Mensuel',
      'yearly': 'Annuel',
      'subscribe': 'S\'abonner',
      'current_plan': 'Plan actuel',
      'features': 'Fonctionnalités',

      // Partners
      'partners': 'Partenaires',
      'search_partner': 'Rechercher un partenaire',
      'all': 'Tous',
      'restaurants': 'Restaurants',
      'shopping': 'Shopping',
      'view_offer': 'Voir l\'offre',
      'redeem': 'Utiliser',

      // Payment Methods
      'add_payment_method': 'Ajouter un moyen de paiement',
      'card_number': 'Numéro de carte',
      'expiry_date': 'Date d\'expiration',
      'cvv': 'CVV',
      'default': 'Par défaut',

      // Common
      'save': 'Enregistrer',
      'cancel': 'Annuler',
      'delete': 'Supprimer',
      'edit': 'Modifier',
      'confirm': 'Confirmer',
      'close': 'Fermer',
      'loading': 'Chargement...',
      'error': 'Erreur',
      'success': 'Succès',
      'warning': 'Attention',
      'info': 'Information',
      'yes': 'Oui',
      'no': 'Non',
      'ok': 'OK',

      // Categories
      'food': 'Nourriture',
      'transport': 'Transport',
      'entertainment': 'Divertissement',
      'shopping_cat': 'Shopping',
      'health': 'Santé',
      'services': 'Services',
      'other': 'Autre',

      // Messages
      'no_data': 'Aucune donnée disponible',
      'no_transactions': 'Aucune transaction',
      'no_budgets': 'Aucun budget',
      'transaction_added': 'Transaction ajoutée',
      'budget_added': 'Budget ajouté',
      'changes_saved': 'Modifications enregistrées',
      'are_you_sure': 'Êtes-vous sûr ?',
      'cannot_undo': 'Cette action est irréversible',
    },
    'en': {
      // Navigation
      'home': 'Home',
      'transactions': 'Transactions',
      'budget': 'Budget',
      'ai_analytics': 'AI Analytics',
      'profile': 'Profile',

      // Dashboard
      'welcome': 'Welcome',
      'balance': 'Balance',
      'income': 'Income',
      'expenses': 'Expenses',
      'recent_transactions': 'Recent Transactions',
      'budget_overview': 'Budget Overview',
      'view_all': 'View All',

      // Transactions
      'add_transaction': 'Add Transaction',
      'all_transactions': 'All Transactions',
      'filter': 'Filter',
      'search': 'Search',
      'amount': 'Amount',
      'category': 'Category',
      'date': 'Date',
      'description': 'Description',
      'type': 'Type',

      // Budget
      'add_budget': 'Add Budget',
      'budget_limit': 'Budget Limit',
      'spent': 'Spent',
      'remaining': 'Remaining',
      'budget_exceeded': 'Budget Exceeded',
      'on_track': 'On Track',

      // Profile
      'my_profile': 'My Profile',
      'financial_management': 'Financial Management',
      'my_accounts': 'My Accounts',
      'savings_goals': 'Savings Goals',
      'invoices': 'Invoices',
      'mobile_money': 'Mobile Money',
      'subscription_offers': 'Subscription & Offers',
      'premium': 'Premium',
      'partner_offers': 'Partner Offers',
      'payment_methods': 'Payment Methods',
      'settings': 'Settings',
      'notifications': 'Notifications',
      'language': 'Language',
      'currency': 'Currency',
      'security': 'Security',
      'account': 'Account',
      'logout': 'Logout',
      'delete_account': 'Delete Account',

      // AI Analytics
      'insights': 'Insights',
      'predictions': 'Predictions',
      'trends': 'Trends',
      'recommendations': 'Recommendations',
      'ai_analysis': 'AI Analysis',
      'spending_patterns': 'Spending Patterns',
      'financial_forecast': 'Financial Forecast',

      // Premium
      'upgrade_to_premium': 'Upgrade to Premium',
      'monthly': 'Monthly',
      'yearly': 'Yearly',
      'subscribe': 'Subscribe',
      'current_plan': 'Current Plan',
      'features': 'Features',

      // Partners
      'partners': 'Partners',
      'search_partner': 'Search Partner',
      'all': 'All',
      'restaurants': 'Restaurants',
      'shopping': 'Shopping',
      'view_offer': 'View Offer',
      'redeem': 'Redeem',

      // Payment Methods
      'add_payment_method': 'Add Payment Method',
      'card_number': 'Card Number',
      'expiry_date': 'Expiry Date',
      'cvv': 'CVV',
      'default': 'Default',

      // Common
      'save': 'Save',
      'cancel': 'Cancel',
      'delete': 'Delete',
      'edit': 'Edit',
      'confirm': 'Confirm',
      'close': 'Close',
      'loading': 'Loading...',
      'error': 'Error',
      'success': 'Success',
      'warning': 'Warning',
      'info': 'Information',
      'yes': 'Yes',
      'no': 'No',
      'ok': 'OK',

      // Categories
      'food': 'Food',
      'transport': 'Transport',
      'entertainment': 'Entertainment',
      'shopping_cat': 'Shopping',
      'health': 'Health',
      'services': 'Services',
      'other': 'Other',

      // Messages
      'no_data': 'No data available',
      'no_transactions': 'No transactions',
      'no_budgets': 'No budgets',
      'transaction_added': 'Transaction added',
      'budget_added': 'Budget added',
      'changes_saved': 'Changes saved',
      'are_you_sure': 'Are you sure?',
      'cannot_undo': 'This action cannot be undone',
    },
  };

  static String translate(String key, String language) {
    return _translations[language]?[key] ?? key;
  }

  static Map<String, String> getTranslations(String language) {
    return _translations[language] ?? _translations['fr']!;
  }
}

class LocalIntegrationData {
  /// Ivorian banks
  static const List<Map<String, String>> ivorianBanks = [
    {'name': 'SGBCI', 'code': 'SGBCI', 'country': 'CI'},
    {'name': 'Ecobank', 'code': 'ECOBANK', 'country': 'CI'},
    {'name': 'BOA', 'code': 'BOA', 'country': 'CI'},
    {
      'name': 'Société Générale Côte d\'Ivoire',
      'code': 'SGCI',
      'country': 'CI',
    },
    {'name': 'Banque Atlantique', 'code': 'BA', 'country': 'CI'},
    {'name': 'BNI', 'code': 'BNI', 'country': 'CI'},
    {'name': 'UBA', 'code': 'UBA', 'country': 'CI'},
    {'name': 'Banque de l\'Habitat', 'code': 'BH', 'country': 'CI'},
    {'name': 'Coris Bank', 'code': 'CORIS', 'country': 'CI'},
    {'name': 'Nsia Banque', 'code': 'NSIA', 'country': 'CI'},
  ];

  /// Mobile money operators (West Africa)
  static const List<Map<String, String>> mobileMoneyOperators = [
    {
      'name': 'Orange Money',
      'code': 'ORANGE_MONEY',
      'country': 'CI',
      'operator': 'Orange',
    },
    {
      'name': 'Moov Money',
      'code': 'MOOV_MONEY',
      'country': 'CI',
      'operator': 'Moov',
    },
    {
      'name': 'MTN Mobile Money',
      'code': 'MTN_MONEY',
      'country': 'CI',
      'operator': 'MTN',
    },
    {'name': 'Wave', 'code': 'WAVE', 'country': 'CI', 'operator': 'Wave'},
    {
      'name': 'Airtel Money',
      'code': 'AIRTEL_MONEY',
      'country': 'CI',
      'operator': 'Airtel',
    },
  ];

  /// Common merchant categories in Côte d'Ivoire
  static const List<Map<String, String>> merchantCategories = [
    {'category': 'Alimentation', 'icon': '🛒', 'color': '#FF6B6B'},
    {'category': 'Transport', 'icon': '🚗', 'color': '#4ECDC4'},
    {'category': 'Logement', 'icon': '🏠', 'color': '#95E1D3'},
    {'category': 'Santé', 'icon': '⚕️', 'color': '#FFD93D'},
    {'category': 'Éducation', 'icon': '📚', 'color': '#6BCB77'},
    {'category': 'Loisir', 'icon': '🎬', 'color': '#A8E6CF'},
    {'category': 'Utilitaires', 'icon': '💡', 'color': '#FFB6B9'},
    {'category': 'Télécom', 'icon': '📱', 'color': '#FEC8D8'},
    {'category': 'Vêtements', 'icon': '👕', 'color': '#FFDDC1'},
    {'category': 'Restaurant', 'icon': '🍽️', 'color': '#FF8B94'},
    {'category': 'Bancaire', 'icon': '🏦', 'color': '#C7CEEA'},
    {'category': 'Autre', 'icon': '📌', 'color': '#B0B0B0'},
  ];

  /// Popular merchants in Abidjan
  static const List<Map<String, String>> abidjanMerchants = [
    {'name': 'Carrefour Cocody', 'category': 'Alimentation', 'city': 'Cocody'},
    {
      'name': 'Carrefour Riviera',
      'category': 'Alimentation',
      'city': 'Riviera',
    },
    {'name': 'Yamassol', 'category': 'Alimentation', 'city': 'Plateau'},
    {'name': 'Shell Plateau', 'category': 'Transport', 'city': 'Plateau'},
    {'name': 'Total Marcory', 'category': 'Transport', 'city': 'Marcory'},
    {'name': 'CHU Cocody', 'category': 'Santé', 'city': 'Cocody'},
    {'name': 'Institut Pasteur', 'category': 'Santé', 'city': 'Plateau'},
    {
      'name': 'Lycée Classique d\'Abidjan',
      'category': 'Éducation',
      'city': 'Plateau',
    },
    {
      'name': 'Université Félix Houphouët-Boigny',
      'category': 'Éducation',
      'city': 'Cocody',
    },
  ];

  /// Financial advice tips for Ivorians
  static const List<Map<String, String>> financialTips = [
    {
      'title': 'Épargne progressive',
      'content': 'Commencez par épargner 10% de vos revenus chaque mois',
    },
    {
      'title': 'Budget mensuel',
      'content': 'Planifiez vos dépenses par catégorie pour mieux contrôler',
    },
    {
      'title': 'Fonds d\'urgence',
      'content': 'Gardez 3-6 mois de dépenses en réserve',
    },
    {
      'title': 'Diversification',
      'content': 'N\'investissez pas tout en une seule source',
    },
    {
      'title': 'Dépôt automatique',
      'content': 'Programmez des virements automatiques vers votre épargne',
    },
    {
      'title': 'Suivi mensuel',
      'content':
          'Analysez vos dépenses mensuelles pour identifier les économies',
    },
    {
      'title': 'Objectifs clairs',
      'content': 'Fixez des objectifs financiers réalistes et mesurables',
    },
    {
      'title': 'Réduction des coûts',
      'content':
          'Éliminez les abonnements inutilisés et les dépenses superflues',
    },
  ];

  /// Get bank by name
  static Map<String, String>? getBankByName(String name) {
    try {
      return ivorianBanks.firstWhere(
        (bank) =>
            bank['name']?.toLowerCase().contains(name.toLowerCase()) ?? false,
      );
    } catch (_) {
      return null;
    }
  }

  /// Get operator by name
  static Map<String, String>? getOperatorByName(String name) {
    try {
      return mobileMoneyOperators.firstWhere(
        (op) => op['name']?.toLowerCase().contains(name.toLowerCase()) ?? false,
      );
    } catch (_) {
      return null;
    }
  }

  /// Search merchants
  static List<Map<String, String>> searchMerchants(String query) {
    return abidjanMerchants
        .where(
          (m) =>
              m['name']?.toLowerCase().contains(query.toLowerCase()) ?? false,
        )
        .toList();
  }

  /// Get random tip
  static Map<String, String> getRandomTip() {
    return financialTips[DateTime.now().millisecondsSinceEpoch %
        financialTips.length];
  }
}

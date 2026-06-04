import 'dart:math';
import '../../core/utils/app_logger.dart';

/// Message du chatbot
class ChatbotMessage {
  final String id;
  final String text;
  final bool isUser;
  final DateTime timestamp;
  final String? category;
  final Map<String, dynamic>? metadata;

  ChatbotMessage({
    required this.id,
    required this.text,
    required this.isUser,
    required this.timestamp,
    this.category,
    this.metadata,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'text': text,
      'isUser': isUser,
      'timestamp': timestamp.toIso8601String(),
      'category': category,
      'metadata': metadata,
    };
  }

  factory ChatbotMessage.fromJson(Map<String, dynamic> json) {
    return ChatbotMessage(
      id: json['id'],
      text: json['text'],
      isUser: json['isUser'],
      timestamp: DateTime.parse(json['timestamp']),
      category: json['category'],
      metadata: json['metadata'],
    );
  }
}

/// Catégories de questions du chatbot
enum ChatbotCategory {
  greeting,
  budget,
  savings,
  expenses,
  investments,
  advice,
  help,
  unknown,
}

/// Service de chatbot financier intelligent
class ChatbotService {
  static const Map<String, List<String>> _greetings = {
    'fr': [
      'Bonjour ! Je suis votre assistant financier FinTrace. Comment puis-je vous aider aujourd\'hui ?',
      'Salut ! Je suis là pour vous conseiller sur vos finances. Posez-moi vos questions !',
      'Bonjour ! Ensemble, nous allons améliorer votre santé financière. Que souhaitez-vous savoir ?',
    ],
    'en': [
      'Hello! I\'m your FinTrace financial assistant. How can I help you today?',
      'Hi! I\'m here to advise you on your finances. Ask me anything!',
      'Hello! Together, we\'ll improve your financial health. What would you like to know?',
    ],
  };

  static const Map<String, Map<String, List<String>>> _keywords = {
    'fr': {
      'budget': [
        'budget',
        'budgeter',
        'dépenses',
        'dépense',
        'limite',
        'contrôle',
      ],
      'savings': [
        'épargne',
        'économiser',
        'économies',
        'mettre de côté',
        'cagnotte',
      ],
      'expenses': [
        'dépenses',
        'dépense',
        'coûts',
        'dépenser',
        'argent dépensé',
      ],
      'investments': [
        'investir',
        'investissement',
        'placement',
        'bourse',
        'actions',
      ],
      'advice': ['conseil', 'conseils', 'aide', 'suggestion', 'recommandation'],
      'help': ['aide', 'comment', 'comment faire', 'aide-moi'],
    },
    'en': {
      'budget': ['budget', 'spending limit', 'control expenses'],
      'savings': ['save', 'savings', 'put aside', 'emergency fund'],
      'expenses': ['expenses', 'costs', 'spending'],
      'investments': ['invest', 'investment', 'stocks', 'portfolio'],
      'advice': ['advice', 'tips', 'suggestions', 'recommendations'],
      'help': ['help', 'how to', 'assist'],
    },
  };

  /// Génère une réponse intelligente à la question de l'utilisateur
  Future<ChatbotMessage> generateResponse(
    String userMessage,
    Map<String, dynamic> userProfile,
    List<Map<String, dynamic>> recentTransactions,
  ) async {
    try {
      AppLogger.info('💬 Chatbot: Génération réponse pour: "$userMessage"');

      final messageId = _generateMessageId();
      final category = _categorizeMessage(userMessage);
      final response = await _generateCategoryResponse(
        category,
        userMessage,
        userProfile,
        recentTransactions,
      );

      return ChatbotMessage(
        id: messageId,
        text: response,
        isUser: false,
        timestamp: DateTime.now(),
        category: category.name,
        metadata: {'category': category.name},
      );
    } catch (e) {
      AppLogger.error(
        '❌ Erreur génération réponse chatbot',
        e,
        StackTrace.current,
      );
      return _getErrorResponse();
    }
  }

  /// Catégorise le message de l'utilisateur
  ChatbotCategory _categorizeMessage(String message) {
    final lowerMessage = message.toLowerCase();

    // Détection des salutations
    if (_isGreeting(lowerMessage)) {
      return ChatbotCategory.greeting;
    }

    // Détection par mots-clés
    final frenchKeywords = _keywords['fr']!;
    for (final category in frenchKeywords.entries) {
      for (final keyword in category.value) {
        if (lowerMessage.contains(keyword)) {
          return _getCategoryFromString(category.key);
        }
      }
    }

    return ChatbotCategory.unknown;
  }

  /// Vérifie si c'est une salutation
  bool _isGreeting(String message) {
    final greetings = ['bonjour', 'salut', 'hello', 'hi', 'coucou', 'bonsoir'];
    return greetings.any((greeting) => message.contains(greeting));
  }

  /// Convertit une chaîne en catégorie
  ChatbotCategory _getCategoryFromString(String categoryStr) {
    switch (categoryStr) {
      case 'budget':
        return ChatbotCategory.budget;
      case 'savings':
        return ChatbotCategory.savings;
      case 'expenses':
        return ChatbotCategory.expenses;
      case 'investments':
        return ChatbotCategory.investments;
      case 'advice':
        return ChatbotCategory.advice;
      case 'help':
        return ChatbotCategory.help;
      default:
        return ChatbotCategory.unknown;
    }
  }

  /// Génère une réponse selon la catégorie
  Future<String> _generateCategoryResponse(
    ChatbotCategory category,
    String userMessage,
    Map<String, dynamic> userProfile,
    List<Map<String, dynamic>> recentTransactions,
  ) async {
    switch (category) {
      case ChatbotCategory.greeting:
        return _getGreetingResponse();
      case ChatbotCategory.budget:
        return await _getBudgetResponse(
          userMessage,
          userProfile,
          recentTransactions,
        );
      case ChatbotCategory.savings:
        return await _getSavingsResponse(
          userMessage,
          userProfile,
          recentTransactions,
        );
      case ChatbotCategory.expenses:
        return await _getExpensesResponse(
          userMessage,
          userProfile,
          recentTransactions,
        );
      case ChatbotCategory.investments:
        return await _getInvestmentsResponse(userMessage, userProfile);
      case ChatbotCategory.advice:
        return await _getAdviceResponse(
          userMessage,
          userProfile,
          recentTransactions,
        );
      case ChatbotCategory.help:
        return _getHelpResponse();
      case ChatbotCategory.unknown:
        return await _getUnknownResponse(
          userMessage,
          userProfile,
          recentTransactions,
        );
    }
  }

  /// Réponse de salutation
  String _getGreetingResponse() {
    final greetings = _greetings['fr']!;
    return greetings[Random().nextInt(greetings.length)];
  }

  /// Réponse sur le budget
  Future<String> _getBudgetResponse(
    String message,
    Map<String, dynamic> userProfile,
    List<Map<String, dynamic>> transactions,
  ) async {
    final analysis = _analyzeUserSpending(transactions);

    if (message.contains('combien') || message.contains('montant')) {
      return '''📊 Analyse de votre budget:

💰 Total dépenses ce mois: ${analysis['totalSpent']}F
📈 Moyenne par transaction: ${analysis['avgTransaction']}F
🔝 Catégorie principale: ${analysis['topCategory']}

Souhaitez-vous des conseils pour optimiser votre budget ?''';
    }

    if (message.contains('conseil') || message.contains('aide')) {
      return '''💡 Conseils budget personnalisés:

${_getBudgetAdvice(analysis)}

Voulez-vous que je vous crée un plan d'action détaillé ?''';
    }

    return '''🎯 Gestion de budget:

Je peux vous aider avec:
• Analyse de vos dépenses actuelles
• Création d'un budget personnalisé
• Optimisation de vos dépenses
• Suivi de vos objectifs budgetaires

Quelle aspect vous intéresse le plus ?''';
  }

  /// Réponse sur l'épargne
  Future<String> _getSavingsResponse(
    String message,
    Map<String, dynamic> userProfile,
    List<Map<String, dynamic>> transactions,
  ) async {
    final monthlyIncome = userProfile['monthlyIncome'] ?? 0.0;
    final totalSpent = transactions.fold<double>(
      0,
      (sum, t) => sum + (t['amount'] as double),
    );
    final savingsRate = monthlyIncome > 0
        ? ((monthlyIncome - totalSpent) / monthlyIncome) * 100
        : 0;

    if (message.contains('combien') || message.contains('montant')) {
      return '''💰 Analyse de votre épargne:

📊 Taux d'épargne actuel: ${savingsRate.toStringAsFixed(1)}%
💵 Montant épargné ce mois: ${(monthlyIncome - totalSpent).round()}F
🎯 Objectif idéal: 10-20% de vos revenus

${savingsRate < 10 ? '⚠️ Votre taux d\'épargne est faible. Visez au moins 10% !' : '👍 Bon taux d\'épargne ! Continuez ainsi !'}''';
    }

    if (message.contains('comment') || message.contains('faire')) {
      return '''🚀 Comment améliorer votre épargne:

1️⃣ Automatisez: Programmez un virement automatique chaque mois
2️⃣ Commencez petit: Même 5% de votre salaire, c'est un début
3️⃣ Augmentez progressivement: Ajoutez 1% chaque trimestre
4️⃣ Objectif clair: Fixez-vous un but précis (urgence, voyage, retraite)

🎯 Je vous recommande de commencer avec ${(monthlyIncome * 0.05).round()}F par mois.''';
    }

    return '''💬 Épargne:

Je peux vous aider à:
• Calculer votre capacité d'épargne
• Créer un plan d'épargne personnalisé
• Choisir les meilleurs produits d'épargne
• Suivre vos progrès

Dites-moi ce que vous souhaitez savoir !''';
  }

  /// Réponse sur les dépenses
  Future<String> _getExpensesResponse(
    String message,
    Map<String, dynamic> userProfile,
    List<Map<String, dynamic>> transactions,
  ) async {
    final analysis = _analyzeUserSpending(transactions);

    if (message.contains('réduire') || message.contains('diminuer')) {
      return '''📉 Réduire vos dépenses:

${_getExpenseReductionTips(analysis)}

Les économies potentielles: ${analysis['potentialSavings']}F par mois

Voulez-vous un plan détaillé ?''';
    }

    if (message.contains('catégorie') || message.contains('type')) {
      return '''📊 Vos dépenses par catégorie:

${_formatCategoryBreakdown(analysis['categoryBreakdown'])}

🔍 La catégorie ${analysis['topCategory']} représente ${analysis['topCategoryPercentage']}% de vos dépenses.

Besoin de conseils pour optimiser une catégorie spécifique ?''';
    }

    return '''💳 Analyse des dépenses:

Vos données montrent:
• Total: ${analysis['totalSpent']}F ce mois
• Moyenne: ${analysis['avgTransaction']}F par transaction
• Top catégorie: ${analysis['topCategory']}

Comment puis-je vous aider avec vos dépenses ?''';
  }

  /// Réponse sur les investissements
  Future<String> _getInvestmentsResponse(
    String message,
    Map<String, dynamic> userProfile,
  ) async {
    final age = userProfile['age'] ?? 30;
    final monthlyIncome = userProfile['monthlyIncome'] ?? 0.0;

    if (message.contains('commencer') || message.contains('débuter')) {
      return '''🌅 Commencer à investir:

Pour votre profil ($age ans), je recommande:

1️⃣ Fonds d'urgence d'abord (3-6 mois de dépenses)
2️⃣ Investissements progressifs:
   • Actions: 60% de votre portefeuille
   • Obligations: 30%
   • Immobilier: 10%

💰 Montant initial: ${(monthlyIncome * 0.1).round()}F par mois

Voulez-vous des recommandations spécifiques ?''';
    }

    return '''📈 Investissements:

L'investissement est essentiel pour:
• Faire fructifier votre argent
• Lutter contre l'inflation
• Préparer votre retraite
• Atteindre vos objectifs financiers

Je peux vous aider avec:
• Choix des premiers investissements
• Diversification de portefeuille
• Stratégies selon votre âge
• Calcul de rendements

Quelle sujet vous intéresse ?''';
  }

  /// Réponse de conseils généraux
  Future<String> _getAdviceResponse(
    String message,
    Map<String, dynamic> userProfile,
    List<Map<String, dynamic>> transactions,
  ) async {
    final analysis = _analyzeUserSpending(transactions);

    return '''💡 Conseils financiers personnalisés:

🎯 VOS POINTS FORTS:
${_getStrengths(analysis)}

⚠️ POINTS D'AMÉLIORATION:
${_getImprovements(analysis)}

🚀 PLAN D'ACTION:
1. ${_getFirstAction(analysis)}
2. ${_getSecondAction(analysis)}
3. ${_getThirdAction(analysis)}

Souhaitez-vous que je détaille l'une de ces actions ?''';
  }

  /// Réponse d'aide
  String _getHelpResponse() {
    return '''🤖 Comment je peux vous aider:

💰 **BUDGET**: Analyse et optimisation de vos dépenses
💳 **DÉPENSES**: Réduction et contrôle des coûts
💎 **ÉPARGNE**: Stratégies et objectifs d'épargne
📈 **INVESTISSEMENTS**: Conseils pour débutants
🎯 **OBJECTIFS**: Planification financière personnelle
📊 **ANALYSE**: Rapports et tendances

Exemples de questions:
• "Combien ai-je dépensé ce mois ?"
• "Comment réduire mes dépenses alimentaires ?"
• "Quel montant devrais-je épargner ?"
• "Comment commencer à investir ?"

Demandez-moi n'importe quoi sur vos finances !''';
  }

  /// Réponse pour les questions inconnues
  Future<String> _getUnknownResponse(
    String message,
    Map<String, dynamic> userProfile,
    List<Map<String, dynamic>> transactions,
  ) async {
    // Essayer de comprendre avec l'analyse contextuelle
    if (message.contains('argent') || message.contains('finances')) {
      return '''💬 Je comprends que vous avez une question sur vos finances.

Voici ce que je peux faire pour vous:
• Analyser vos dépenses et revenus
• Donner des conseils personnalisés
• Aider à créer un budget
• Suggérer des stratégies d'épargne

Pourriez-vous reformuler votre question ou choisir un sujet ci-dessus ?''';
    }

    return '''🤔 Je ne suis pas sûr de comprendre. Voici comment je peux vous aider:

📊 **Analyse financière**: "Combien ai-je dépensé ?"
💰 **Conseils budget**: "Comment réduire mes dépenses ?"
💎 **Épargne**: "Quel montant épargner chaque mois ?"
📈 **Investissements**: "Comment commencer à investir ?"

N'hésitez pas à me poser une question dans ces domaines !''';
  }

  /// Analyse les dépenses de l'utilisateur
  Map<String, dynamic> _analyzeUserSpending(
    List<Map<String, dynamic>> transactions,
  ) {
    if (transactions.isEmpty) {
      return {
        'totalSpent': 0.0,
        'avgTransaction': 0.0,
        'topCategory': 'Aucune',
        'topCategoryPercentage': 0.0,
        'categoryBreakdown': {},
        'potentialSavings': 0.0,
      };
    }

    final amounts = transactions.map((t) => t['amount'] as double).toList();
    final totalSpent = amounts.reduce((a, b) => a + b);
    final avgTransaction = totalSpent / amounts.length;

    // Analyse par catégorie
    final categoryTotals = <String, double>{};
    for (final transaction in transactions) {
      final category = transaction['category'] as String? ?? 'other';
      final amount = transaction['amount'] as double;
      categoryTotals[category] = (categoryTotals[category] ?? 0) + amount;
    }

    // Trouver la catégorie principale
    final sortedCategories = categoryTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final topCategory = sortedCategories.first.key;
    final topCategoryPercentage =
        (sortedCategories.first.value / totalSpent) * 100;

    return {
      'totalSpent': totalSpent,
      'avgTransaction': avgTransaction,
      'topCategory': topCategory,
      'topCategoryPercentage': topCategoryPercentage,
      'categoryBreakdown': categoryTotals,
      'potentialSavings': totalSpent * 0.2, // 20% d'économie potentielle
    };
  }

  /// Obtient des conseils budget
  String _getBudgetAdvice(Map<String, dynamic> analysis) {
    final totalSpent = analysis['totalSpent'] as double;
    final topCategory = analysis['topCategory'] as String;

    String advice = '';

    if (totalSpent > 200000) {
      advice +=
          '• Vos dépenses sont élevées. Essayez de réduire les dépenses non essentielles.\n';
    }

    advice +=
        '• Votre catégorie principale est $topCategory. Optimisez-la en priorité.\n';
    advice +=
        '• Visez la règle 50/30/20: 50% besoins, 30% loisirs, 20% épargne.\n';

    return advice;
  }

  /// Obtient des conseils de réduction de dépenses
  String _getExpenseReductionTips(Map<String, dynamic> analysis) {
    final topCategory = analysis['topCategory'] as String;

    switch (topCategory.toLowerCase()) {
      case 'food':
        return '''• Planifiez vos repas à la semaine
• Faites une liste de courses et respectez-la
• Cuisinez maison plus souvent
• Comparez les prix entre supermarchés''';
      case 'transport':
        return '''• Utilisez les transports en commun
• Covoiturez quand possible
• Regroupez vos déplacements
• Entretenez régulièrement votre véhicule''';
      case 'shopping':
        return '''• Faites une liste avant d'acheter
• Attendez 24h avant les gros achats
• Comparez les prix en ligne
• Achetez d'occasion quand possible''';
      default:
        return '''• Analysez vos habitudes dans cette catégorie
• Cherchez des alternatives moins chères
        • Fixez des limites mensuelles
        • Suivez vos dépenses régulièrement''';
    }
  }

  /// Formate la ventilation des catégories
  String _formatCategoryBreakdown(Map<String, double> categoryBreakdown) {
    final lines = <String>[];
    final sortedCategories = categoryBreakdown.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    for (final entry in sortedCategories.take(5)) {
      lines.add('• ${entry.key}: ${entry.value.round()}F');
    }

    return lines.join('\n');
  }

  /// Obtient les points forts de l'utilisateur
  String _getStrengths(Map<String, dynamic> analysis) {
    final totalSpent = analysis['totalSpent'] as double;
    final avgTransaction = analysis['avgTransaction'] as double;

    String strengths = '';

    if (avgTransaction < 10000) {
      strengths +=
          '• Transactions maîtrisées (moyenne: ${avgTransaction.round()}F)\n';
    }

    if (totalSpent < 150000) {
      strengths += '• Dépenses globales raisonnables\n';
    }

    if (strengths.isEmpty) {
      strengths = '• Continuez à suivre vos finances régulièrement\n';
    }

    return strengths;
  }

  /// Obtient les points d'amélioration
  String _getImprovements(Map<String, dynamic> analysis) {
    final totalSpent = analysis['totalSpent'] as double;
    final topCategoryPercentage = analysis['topCategoryPercentage'] as double;

    String improvements = '';

    if (totalSpent > 200000) {
      improvements += '• Réduire les dépenses globales\n';
    }

    if (topCategoryPercentage > 40) {
      improvements +=
          '• Diversifier les dépenses (trop concentrées en ${analysis['topCategory']})\n';
    }

    if (improvements.isEmpty) {
      improvements = '• Augmenter le taux d\'épargne\n';
    }

    return improvements;
  }

  /// Obtient la première action recommandée
  String _getFirstAction(Map<String, dynamic> analysis) {
    final topCategory = analysis['topCategory'] as String;
    return 'Optimisez vos dépenses $topCategory';
  }

  /// Obtient la deuxième action recommandée
  String _getSecondAction(Map<String, dynamic> analysis) {
    return 'Créez un fonds d\'urgence de 3 mois de dépenses';
  }

  /// Obtient la troisième action recommandée
  String _getThirdAction(Map<String, dynamic> analysis) {
    return 'Automatisez vos épargnes mensuelles';
  }

  /// Génère un ID de message unique
  String _generateMessageId() {
    return 'msg_${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(1000)}';
  }

  /// Message d'erreur par défaut
  ChatbotMessage _getErrorResponse() {
    return ChatbotMessage(
      id: _generateMessageId(),
      text:
          'Désolé, j\'ai rencontré un problème. Pouvez-vous reformuler votre question ?',
      isUser: false,
      timestamp: DateTime.now(),
      category: 'error',
    );
  }

  /// Sauvegarde une conversation
  Future<void> saveConversation(
    String userId,
    List<ChatbotMessage> messages,
  ) async {
    try {
      AppLogger.info('💾 Sauvegarde conversation: ${messages.length} messages');

      // Implémenter la sauvegarde dans Firestore
      // Pour l'instant, juste logger l'action
    } catch (e) {
      AppLogger.error(
        '❌ Erreur sauvegarde conversation',
        e,
        StackTrace.current,
      );
    }
  }

  /// Charge l'historique des conversations
  Future<List<ChatbotMessage>> loadConversationHistory(String userId) async {
    try {
      AppLogger.info('📂 Chargement historique conversation pour: $userId');

      // Implémenter le chargement depuis Firestore
      // Pour l'instant, retourner une liste vide
      return [];
    } catch (e) {
      AppLogger.error(
        '❌ Erreur chargement conversation',
        e,
        StackTrace.current,
      );
      return [];
    }
  }

  /// Efface l'historique des conversations
  Future<void> clearConversationHistory(String userId) async {
    try {
      AppLogger.info('🗑️ Effacement historique conversation pour: $userId');

      // Implémenter l'effacement dans Firestore
    } catch (e) {
      AppLogger.error(
        '❌ Erreur effacement conversation',
        e,
        StackTrace.current,
      );
    }
  }
}

import 'package:fin_trace/core/utils/app_logger.dart';
import 'package:fin_trace/data/models/transaction_rule_model.dart';

class AutoCategoryService {
  // Default rules for common merchants
  static const Map<String, String> _commonPatterns = {
    'CARREFOUR|SUPER': 'Alimentation',
    'ESSENCE|FUEL|SHELL|TOTAL': 'Transport',
    'ORANGE|MOOV|MTN': 'Télécom',
    'BANQUE|VIREMENT': 'Bancaire',
    'SALAIRE|PAIE': 'Revenu',
    'LOYER|RENT': 'Logement',
    'EDF|ELECTRICITE': 'Utilitaires',
    'PHARMACIE|SANTE': 'Santé',
    'CINEMA|RESTO|CAFE': 'Loisir',
    'TRANSPORT|UBER|TAXI': 'Transport',
  };

  /// Suggest category based on transaction description
  static String suggestCategory(String description) {
    try {
      final lowerDesc = description.toUpperCase();

      for (var pattern in _commonPatterns.entries) {
        if (RegExp(pattern.key).hasMatch(lowerDesc)) {
          return pattern.value;
        }
      }

      return 'Autre'; // Default
    } catch (e) {
      AppLogger.error('Error suggesting category', e, StackTrace.current);
      return 'Autre';
    }
  }

  /// Apply auto-categorization rules
  static String applyCategorization(
    String description,
    List<TransactionRuleModel> rules,
  ) {
    try {
      // Sort by priority
      final sortedRules = [...rules]
        ..sort((a, b) => b.priority.compareTo(a.priority));

      for (var rule in sortedRules) {
        if (!rule.isActive) continue;

        try {
          if (RegExp(
            rule.conditionValue,
            caseSensitive: false,
          ).hasMatch(description)) {
            if (rule.targetCategory != null) {
              AppLogger.info(
                'Applied rule: ${rule.name} -> ${rule.targetCategory}',
              );
              return rule.targetCategory!;
            }
          }
        } catch (e) {
          AppLogger.error(
            'Error processing rule pattern',
            e,
            StackTrace.current,
          );
        }
      }

      // Fall back to default suggestions
      return suggestCategory(description);
    } catch (e) {
      AppLogger.error('Error applying categorization', e, StackTrace.current);
      return 'Autre';
    }
  }

  /// Get category suggestions for merchant
  static List<String> getSuggestions(String merchant) {
    final suggestions = <String>{};

    final lowerMerchant = merchant.toLowerCase();

    for (var pattern in _commonPatterns.entries) {
      if (RegExp(pattern.key.toLowerCase()).hasMatch(lowerMerchant)) {
        suggestions.add(pattern.value);
      }
    }

    return suggestions.toList();
  }
}

import 'package:fin_trace/data/models/mobile_money_account.dart';
import 'package:fin_trace/data/models/account_model.dart';
import 'package:fin_trace/core/utils/app_logger.dart';

/// Service de logique métier qui priorise Mobile Money comme comptes principaux
/// Les comptes bancaires sont traités comme secondaires
class MobileMoneyPriorityService {
  /// Retourne le compte principal (Mobile Money prioritaire)
  /// Si aucun compte Mobile Money n'existe, retourne le premier compte bancaire
  static dynamic getPrimaryAccount({
    required List<MobileMoneyAccount> mobileMoneyAccounts,
    required List<AccountModel> bankAccounts,
  }) {
    AppLogger.info(
      '📱 Recherche compte principal - MM: ${mobileMoneyAccounts.length}, Banques: ${bankAccounts.length}',
    );

    // Priorité 1: Compte Mobile Money par défaut
    final defaultMM = mobileMoneyAccounts.where((a) => a.isDefault).toList();
    if (defaultMM.isNotEmpty) {
      AppLogger.info(
        '✅ Compte principal: Mobile Money par défaut (${defaultMM.first.accountName})',
      );
      return defaultMM.first;
    }

    // Priorité 2: Premier compte Mobile Money
    if (mobileMoneyAccounts.isNotEmpty) {
      AppLogger.info(
        '✅ Compte principal: Premier Mobile Money (${mobileMoneyAccounts.first.accountName})',
      );
      return mobileMoneyAccounts.first;
    }

    // Priorité 3: Compte bancaire par défaut (fallback)
    final defaultBank = bankAccounts.where((a) => a.isDefault).toList();
    if (defaultBank.isNotEmpty) {
      AppLogger.info(
        '⚠️ Compte principal: Banque par défaut (${defaultBank.first.name}) - MM non disponible',
      );
      return defaultBank.first;
    }

    // Priorité 4: Premier compte bancaire (fallback)
    if (bankAccounts.isNotEmpty) {
      AppLogger.info(
        '⚠️ Compte principal: Première banque (${bankAccounts.first.name}) - MM non disponible',
      );
      return bankAccounts.first;
    }

    AppLogger.warning('❌ Aucun compte disponible');
    return null;
  }

  /// Calcule le solde total en priorisant Mobile Money
  /// Affiche d'abord le solde Mobile Money, puis bancaire
  static Map<String, double> calculatePrioritizedBalance({
    required List<MobileMoneyAccount> mobileMoneyAccounts,
    required List<AccountModel> bankAccounts,
  }) {
    double mobileMoneyBalance = 0;
    for (var account in mobileMoneyAccounts) {
      mobileMoneyBalance += account.currentBalance;
    }

    double bankBalance = 0;
    for (var account in bankAccounts) {
      bankBalance += account.currentBalance;
    }

    final total = mobileMoneyBalance + bankBalance;

    AppLogger.info(
      '💰 Solde priorisé - Mobile Money: $mobileMoneyBalance FCFA, Banque: $bankBalance FCFA, Total: $total FCFA',
    );

    return {
      'mobileMoney': mobileMoneyBalance,
      'bank': bankBalance,
      'total': total,
    };
  }

  /// Vérifie si l'utilisateur a au moins un compte Mobile Money
  static bool hasMobileMoneyAccount(List<MobileMoneyAccount> accounts) {
    final hasMM = accounts.isNotEmpty;
    AppLogger.info('📱 Vérification compte MM: ${hasMM ? "OUI" : "NON"}');
    return hasMM;
  }

  /// Retourne les comptes triés par priorité (Mobile Money d'abord)
  static List<dynamic> getPrioritizedAccounts({
    required List<MobileMoneyAccount> mobileMoneyAccounts,
    required List<AccountModel> bankAccounts,
  }) {
    final prioritized = <dynamic>[];

    // Ajouter tous les comptes Mobile Money d'abord
    prioritized.addAll(mobileMoneyAccounts);

    // Puis les comptes bancaires
    prioritized.addAll(bankAccounts);

    AppLogger.info(
      '📊 Comptes priorisés: ${prioritized.length} (MM: ${mobileMoneyAccounts.length}, Banques: ${bankAccounts.length})',
    );

    return prioritized;
  }

  /// Détermine si une transaction doit être traitée comme Mobile Money ou bancaire
  /// Priorité: Si compte source est MM -> transaction MM, sinon -> transaction bancaire
  static String determineTransactionPriority({required dynamic sourceAccount}) {
    if (sourceAccount is MobileMoneyAccount) {
      AppLogger.info('📱 Transaction priorisée: Mobile Money');
      return 'mobile_money';
    } else if (sourceAccount is AccountModel) {
      AppLogger.info('🏦 Transaction priorisée: Banque');
      return 'bank';
    }

    AppLogger.warning('❌ Type de compte inconnu');
    return 'unknown';
  }

  /// Valide si une action est autorisée (Mobile Money prioritaire)
  static bool validateAction({
    required List<MobileMoneyAccount> mobileMoneyAccounts,
    required String action,
  }) {
    // Pour les actions critiques, un compte Mobile Money est requis
    final criticalActions = [
      'subscription_payment',
      'premium_upgrade',
      'marketplace_purchase',
    ];

    if (criticalActions.contains(action)) {
      final hasMM = hasMobileMoneyAccount(mobileMoneyAccounts);
      if (!hasMM) {
        AppLogger.warning(
          '⚠️ Action "$action" refusée: Compte Mobile Money requis',
        );
        return false;
      }
      AppLogger.info(
        '✅ Action "$action" autorisée: Compte Mobile Money disponible',
      );
    }

    return true;
  }
}

import '../models/transaction_model.dart';

/// Financial rules shared by Firestore writes and unit tests.
///
/// `currentBalance` on a bank account is the canonical current balance. A
/// transaction changes one or two account balances; the historical ledger is
/// retained for audit, reports and period analytics.
abstract final class AccountBalanceLedger {
  static Map<String, double> deltasFor(TransactionModel transaction) {
    final accountId = transaction.accountId?.trim() ?? '';
    if (accountId.isEmpty) {
      throw ArgumentError.value(accountId, 'accountId', 'Un compte est requis');
    }
    if (transaction.amount <= 0 || !transaction.amount.isFinite) {
      throw ArgumentError.value(
        transaction.amount,
        'amount',
        'Le montant doit être strictement positif',
      );
    }

    switch (transaction.type) {
      case TransactionType.income:
        return {accountId: transaction.amount};
      case TransactionType.expense:
        return {accountId: -transaction.amount};
      case TransactionType.transfer:
        final destinationId = transaction.toAccountId?.trim() ?? '';
        if (destinationId.isEmpty || destinationId == accountId) {
          throw ArgumentError.value(
            transaction.toAccountId,
            'toAccountId',
            'Un compte de destination différent est requis pour un transfert',
          );
        }
        return {
          accountId: -transaction.amount,
          destinationId: transaction.amount,
        };
    }
  }

  static Map<String, double> reversedDeltasFor(TransactionModel transaction) {
    return deltasFor(
      transaction,
    ).map((accountId, delta) => MapEntry(accountId, -delta));
  }

  static Map<String, double> combine(
    Map<String, double> first,
    Map<String, double> second,
  ) {
    final result = <String, double>{...first};
    second.forEach((accountId, delta) {
      result[accountId] = (result[accountId] ?? 0) + delta;
    });
    return result..removeWhere((_, delta) => delta == 0);
  }

  static Map<String, double> apply(
    Map<String, double> balances,
    Map<String, double> deltas,
  ) {
    final result = <String, double>{...balances};
    deltas.forEach((accountId, delta) {
      final next = (result[accountId] ?? 0) + delta;
      if (next < 0) {
        throw StateError('Solde insuffisant pour le compte $accountId');
      }
      result[accountId] = next;
    });
    return result;
  }
}

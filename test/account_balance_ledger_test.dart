import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fin_trace/data/models/transaction_model.dart';
import 'package:fin_trace/data/services/account_balance_ledger.dart';
import 'package:flutter_test/flutter_test.dart';

TransactionModel transaction({
  required String id,
  required String accountId,
  String? toAccountId,
  required double amount,
  required TransactionType type,
}) {
  final now = Timestamp.fromDate(DateTime.utc(2026, 1, 1));
  return TransactionModel(
    id: id,
    userId: 'user-1',
    accountId: accountId,
    toAccountId: toAccountId,
    title: id,
    description: id,
    amount: amount,
    type: type,
    category: 'Test',
    date: now,
    createdAt: now,
  );
}

void main() {
  group('AccountBalanceLedger', () {
    test('represents an opening balance as a single ledger movement', () {
      final opening = transaction(
        id: 'opening-account-1',
        accountId: 'account-1',
        amount: 1250,
        type: TransactionType.income,
      );

      expect(AccountBalanceLedger.deltasFor(opening), {'account-1': 1250});
      expect(
        AccountBalanceLedger.apply({'account-1': 0}, AccountBalanceLedger.deltasFor(opening)),
        {'account-1': 1250},
      );
    });

    test('keeps exact balances beyond 50 and 500 transactions', () {
      var balances = <String, double>{'account-1': 0};
      for (var index = 0; index < 750; index++) {
        balances = AccountBalanceLedger.apply(
          balances,
          AccountBalanceLedger.deltasFor(
            transaction(
              id: 'income-$index',
              accountId: 'account-1',
              amount: 10,
              type: TransactionType.income,
            ),
          ),
        );
      }

      expect(balances['account-1'], 7500);
    });

    test('handles income, expense and an internal transfer atomically', () {
      var balances = <String, double>{'source': 1000, 'target': 250};
      balances = AccountBalanceLedger.apply(
        balances,
        AccountBalanceLedger.deltasFor(
          transaction(
            id: 'transfer',
            accountId: 'source',
            toAccountId: 'target',
            amount: 400,
            type: TransactionType.transfer,
          ),
        ),
      );
      balances = AccountBalanceLedger.apply(
        balances,
        AccountBalanceLedger.deltasFor(
          transaction(
            id: 'expense',
            accountId: 'target',
            amount: 50,
            type: TransactionType.expense,
          ),
        ),
      );

      expect(balances, {'source': 600, 'target': 600});
    });

    test('reverses an edited or deleted transaction without losing precision', () {
      final original = transaction(
        id: 'original',
        accountId: 'account-1',
        amount: 200,
        type: TransactionType.expense,
      );
      final replacement = transaction(
        id: 'original',
        accountId: 'account-1',
        amount: 80,
        type: TransactionType.expense,
      );
      var balances = <String, double>{'account-1': 1000};
      balances = AccountBalanceLedger.apply(
        balances,
        AccountBalanceLedger.deltasFor(original),
      );
      balances = AccountBalanceLedger.apply(
        balances,
        AccountBalanceLedger.combine(
          AccountBalanceLedger.reversedDeltasFor(original),
          AccountBalanceLedger.deltasFor(replacement),
        ),
      );
      balances = AccountBalanceLedger.apply(
        balances,
        AccountBalanceLedger.reversedDeltasFor(replacement),
      );

      expect(balances['account-1'], 1000);
    });

    test('rejects a debit that would make an account negative', () {
      expect(
        () => AccountBalanceLedger.apply(
          {'account-1': 10},
          AccountBalanceLedger.deltasFor(
            transaction(
              id: 'too-much',
              accountId: 'account-1',
              amount: 11,
              type: TransactionType.expense,
            ),
          ),
        ),
        throwsStateError,
      );
    });
  });
}

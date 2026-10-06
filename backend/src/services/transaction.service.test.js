const transactionService = require('./transaction.service');

describe('TransactionService ledger delta reconciliation', () => {
  test('applies next transaction delta minus previous delta', () => {
    expect(transactionService.deltaDifference({ account: 10 }, { account: 20 })).toEqual({ account: 10 });
    expect(transactionService.deltaDifference({ source: -10, destination: 10 }, { source: -5 })).toEqual({ source: 5, destination: -10 });
  });
});

const {
  PAYMENT_METHODS,
  PAYMENT_METHOD_STATE,
  CANONICAL_PAYMENT_TRANSACTION_COLLECTION,
  getPublicPaymentMethods,
} = require('./paymentConfig');

describe('payment architecture', () => {
  test('uses one canonical payment transaction collection', () => {
    expect(CANONICAL_PAYMENT_TRANSACTION_COLLECTION).toBe('payment_transactions');
  });

  test('does not expose an enabled payment method before server integration', () => {
    const methods = getPublicPaymentMethods();
    expect(methods).toHaveLength(Object.keys(PAYMENT_METHODS).length);
    expect(methods.every((method) => method.enabled === false)).toBe(true);
    expect(PAYMENT_METHODS.mobile_money.state).toBe(PAYMENT_METHOD_STATE.PREPARED);
    expect(PAYMENT_METHODS.cinetpay.state).toBe(PAYMENT_METHOD_STATE.PREPARED);
    expect(PAYMENT_METHODS.bank_card.state).toBe(PAYMENT_METHOD_STATE.TEMPORARILY_UNAVAILABLE);
  });
});

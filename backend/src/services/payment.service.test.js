const paymentService = require('./payment.service');

describe('payment service safeguards', () => {
  test('rejects unknown methods without touching Firebase', () => {
    expect(() => paymentService.createPaymentIntent({
      userId: 'user-a',
      methodId: 'unknown',
    })).toThrow(expect.objectContaining({ code: 'PAYMENT_METHOD_UNKNOWN' }));
  });

  test('rejects Mobile Money intents while the connector is only prepared', () => {
    expect(() => paymentService.createPaymentIntent({
      userId: 'user-a',
      methodId: 'mobile_money',
    })).toThrow(expect.objectContaining({ code: 'PAYMENT_METHOD_UNAVAILABLE' }));
  });

  test('rejects a client intent for every currently disabled method', () => {
    for (const methodId of ['cinetpay', 'bank_card', 'bank_transfer', 'cash']) {
      expect(() => paymentService.createPaymentIntent({
        userId: 'user-a',
        methodId,
      })).toThrow(expect.objectContaining({ code: 'PAYMENT_METHOD_UNAVAILABLE' }));
    }
  });
});

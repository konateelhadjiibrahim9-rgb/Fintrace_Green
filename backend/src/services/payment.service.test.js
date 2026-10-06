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

  test('normalizes payment method metadata without accepting an owner or secret', () => {
    const normalized = paymentService.normalizePaymentMethodInput({
      type: 'mobileMoney',
      name: 'Compte test',
      isDefault: true,
      phoneNumber: '+2250701020304',
    });

    // The service rejects owner fields before this assertion; this payload is
    // intentionally checked separately below to keep the contract explicit.
    expect(normalized.phoneNumber).toBe('••••0304');
    expect(normalized).not.toHaveProperty('userId');
  });

  test('rejects client-controlled ownership and secret fields', () => {
    expect(() => paymentService.normalizePaymentMethodInput({
      type: 'bankCard',
      name: 'Carte',
      userId: 'other-user',
    })).toThrow(expect.objectContaining({ code: 'PAYMENT_METHOD_FIELD_FORBIDDEN' }));

    expect(() => paymentService.normalizePaymentMethodInput({
      type: 'bankCard',
      name: 'Carte',
      cardNumber: '4111111111111111',
    })).toThrow(expect.objectContaining({ code: 'PAYMENT_METHOD_FIELD_FORBIDDEN' }));
  });

  test('accepts only supported method types and masks account identifiers', () => {
    expect(() => paymentService.normalizePaymentMethodInput({
      type: 'provider_magic',
      name: 'Inconnu',
    })).toThrow(expect.objectContaining({ code: 'PAYMENT_METHOD_INVALID_TYPE' }));

    const normalized = paymentService.normalizePaymentMethodInput({
      type: 'bankTransfer',
      name: 'Compte bancaire',
      accountNumber: 'CI1234567890',
      accountHolderName: 'Utilisateur',
    });
    expect(normalized.accountNumber).toBe('••••7890');
  });
});

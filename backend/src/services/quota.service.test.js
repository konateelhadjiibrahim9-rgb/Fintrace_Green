const {
  FREE_ACTIVE_BUDGET_LIMIT,
  FREE_TRANSACTION_LIMIT,
  assertBudgetQuota,
  assertIdempotency,
  assertTransactionQuota,
  canonicalizeForFingerprint,
  effectiveSubscription,
  operationDocumentId,
  payloadFingerprint,
  periodKey,
} = require('./quota.service');

describe('QuotaService', () => {
  test('uses the current active subscription and falls back to Free after expiry', () => {
    const now = new Date('2026-09-30T12:00:00.000Z');
    expect(effectiveSubscription([
      { tier: 'premium', status: 'active', endDate: { toDate: () => new Date('2026-09-29T12:00:00.000Z') } },
    ], now).isPremium).toBe(false);
    expect(effectiveSubscription([
      { tier: 'premium', status: 'active', endDate: { toDate: () => new Date('2026-10-01T12:00:00.000Z') } },
    ], now).isPremium).toBe(true);
  });

  test('periods follow the civil UTC month and operation ids are deterministic', () => {
    expect(periodKey(new Date('2026-01-01T00:00:00.000Z'))).toBe('2026-01');
    expect(periodKey(new Date('2026-12-31T23:59:59.000Z'))).toBe('2026-12');
    expect(operationDocumentId('same-key')).toBe(operationDocumentId('same-key'));
    expect(operationDocumentId('same-key')).not.toBe(operationDocumentId('other-key'));
  });

  test('Free transactions allow the tenth creation and reject the eleventh', () => {
    const context = { entitlement: { isPremium: false }, transactionQuotaDoc: { exists: true, data: () => ({ transactionCreates: FREE_TRANSACTION_LIMIT - 1 }) } };
    expect(() => assertTransactionQuota(context)).not.toThrow();
    context.transactionQuotaDoc = { exists: true, data: () => ({ transactionCreates: FREE_TRANSACTION_LIMIT }) };
    expect(() => assertTransactionQuota(context)).toThrow('limite mensuelle');
  });

  test('Premium bypasses both Free limits', () => {
    const context = { entitlement: { isPremium: true }, transactionQuotaDoc: { exists: true, data: () => ({ transactionCreates: 999 }) } };
    expect(() => assertTransactionQuota(context)).not.toThrow();
    expect(() => assertBudgetQuota(context, FREE_ACTIVE_BUDGET_LIMIT + 1)).not.toThrow();
  });

  test('Free budgets reject a third active budget', () => {
    const context = { entitlement: { isPremium: false } };
    expect(() => assertBudgetQuota(context, FREE_ACTIVE_BUDGET_LIMIT - 1)).not.toThrow();
    expect(() => assertBudgetQuota(context, FREE_ACTIVE_BUDGET_LIMIT)).toThrow('2 budgets');
  });

  test('retries replay and payload or user conflicts are rejected', () => {
    const existing = { exists: true, data: () => ({ userId: 'user-1', operation: 'transaction.create', fingerprint: 'fp', result: { id: 'tx-1' } }) };
    expect(assertIdempotency(existing, { userId: 'user-1', operation: 'transaction.create', fingerprint: 'fp' })).toEqual({ replay: true, result: { id: 'tx-1' } });
    expect(() => assertIdempotency(existing, { userId: 'user-1', operation: 'transaction.create', fingerprint: 'other' })).toThrow('clé d’idempotence');
    expect(() => assertIdempotency(existing, { userId: 'user-2', operation: 'transaction.create', fingerprint: 'fp' })).toThrow('clé d’idempotence');
  });

  test('canonicalizes temporal payloads at backend millisecond precision', () => {
    const beforeRoundTrip = {
      id: 'tx-1',
      accountId: 'account-1',
      amount: 1700000,
      date: '2026-09-30T13:20:39.876389Z',
    };
    const afterRoundTrip = {
      ...beforeRoundTrip,
      date: '2026-09-30T13:20:39.876Z',
    };

    expect(canonicalizeForFingerprint(beforeRoundTrip).date).toBe('2026-09-30T13:20:39.876Z');
    expect(payloadFingerprint(beforeRoundTrip)).toBe(payloadFingerprint(afterRoundTrip));
    expect(payloadFingerprint({ ...afterRoundTrip, amount: 1700001 })).not.toBe(payloadFingerprint(afterRoundTrip));
    expect(payloadFingerprint({ ...afterRoundTrip, accountId: 'account-2' })).not.toBe(payloadFingerprint(afterRoundTrip));
    expect(payloadFingerprint({ ...afterRoundTrip, date: '2026-09-30T13:20:39.877Z' })).not.toBe(payloadFingerprint(afterRoundTrip));
  });

  test('a canonicalized replay returns the existing result and rejects a changed payload', () => {
    const originalPayload = {
      accountId: 'account-1',
      amount: 1700000,
      date: '2026-09-30T13:20:39.876389Z',
    };
    const replayFingerprint = payloadFingerprint({
      ...originalPayload,
      date: '2026-09-30T13:20:39.876Z',
    });
    const existing = {
      exists: true,
      data: () => ({
        userId: 'user-1',
        operation: 'transaction.create',
        fingerprint: payloadFingerprint(originalPayload),
        result: { id: 'tx-1', amount: 1700000 },
      }),
    };

    expect(assertIdempotency(existing, {
      userId: 'user-1',
      operation: 'transaction.create',
      fingerprint: replayFingerprint,
    })).toEqual({ replay: true, result: { id: 'tx-1', amount: 1700000 } });
    expect(() => assertIdempotency(existing, {
      userId: 'user-1',
      operation: 'transaction.create',
      fingerprint: payloadFingerprint({ ...originalPayload, amount: 1 }),
    })).toThrow('clé d’idempotence');
  });
});

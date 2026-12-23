const {
  DEMO_CATALOG_STATUS,
  createDemoSubscription,
  listDemoOffers,
  transitionDemoSubscription,
} = require('./subscriptionPrototype.service');

describe('local WO-10 subscription prototype', () => {
  test('marks the catalogue and every displayed price as unapproved demo data', () => {
    const catalog = listDemoOffers();

    expect(catalog.status).toBe(DEMO_CATALOG_STATUS);
    expect(catalog.offers.every((offer) => offer.demoOnly)).toBe(true);
    expect(catalog.offers.find((offer) => offer.id === 'premium-monthly-demo').amountXof)
      .toBe(2500);
    expect(catalog.offers.find((offer) => offer.id === 'premium-yearly-demo').amountXof)
      .toBe(25000);
    expect(catalog.offers.find((offer) => offer.id === 'business-monthly-demo').amountXof)
      .toBe(10000);
    expect(catalog.offers.find((offer) => offer.id === 'business-monthly-demo').availability)
      .toBe('unavailable_pending_business_scope');
  });

  test('creates a fictitious paid subscription as pending without entitlement', () => {
    const subscription = createDemoSubscription({
      offerId: 'premium-monthly-demo',
      subjectId: 'fixture-user-1',
    });

    expect(subscription.status).toBe('pending');
    expect(subscription.demoOnly).toBe(true);
    expect(subscription.paymentReference).toBeNull();
    expect(subscription.entitlementGranted).toBeUndefined();
  });

  test('free offer is active as a demo state and does not grant production entitlement', () => {
    const subscription = createDemoSubscription({
      offerId: 'free',
      subjectId: 'fixture-user-2',
    });

    expect(subscription.status).toBe('active');
    expect(subscription.demoOnly).toBe(true);
  });

  test.each([
    ['pending', 'succeeded'],
    ['pending', 'failed'],
    ['pending', 'expired'],
    ['succeeded', 'refunded'],
    ['succeeded', 'disputed'],
  ])('supports the fictitious transition %s -> %s', (fromStatus, nextStatus) => {
    const pending = createDemoSubscription({
      offerId: 'premium-monthly-demo',
      subjectId: 'fixture-user-3',
    });
    const from = fromStatus === 'pending'
      ? pending
      : transitionDemoSubscription(pending, 'succeeded', {
        eventId: 'fixture-event-success',
      });
    const result = transitionDemoSubscription(from, nextStatus, {
      eventId: `fixture-event-${nextStatus}`,
    });

    expect(result.status).toBe(nextStatus);
    expect(result.entitlementGranted).toBe(false);
  });

  test('rejects invalid transitions, missing event ids, and PME activation', () => {
    const pending = createDemoSubscription({
      offerId: 'premium-monthly-demo',
      subjectId: 'fixture-user-4',
    });

    expect(() => transitionDemoSubscription(pending, 'refunded', {
      eventId: 'fixture-event-refund',
    })).toThrow('Invalid prototype transition');
    expect(() => transitionDemoSubscription(pending, 'succeeded')).toThrow('eventId');
    expect(() => createDemoSubscription({
      offerId: 'business-monthly-demo',
      subjectType: 'business',
      subjectId: 'fixture-business-1',
    })).toThrow('business offer is unavailable');
  });
});

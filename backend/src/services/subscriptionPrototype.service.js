const DEMO_CATALOG_STATUS = 'UNAPPROVED_DEMO_ONLY';

// Demonstration amounts reproduce the current WO text. They are not approved
// prices and must never be used to create payment intents or entitlements.
const DEMO_OFFERS = Object.freeze([
  Object.freeze({
    id: 'free',
    label: 'Gratuit',
    amountXof: 0,
    currency: 'XOF',
    interval: 'month',
    demoOnly: true,
  }),
  Object.freeze({
    id: 'premium-monthly-demo',
    label: 'Premium particulier · mensuel (exemple non validé)',
    amountXof: 2500,
    currency: 'XOF',
    interval: 'month',
    demoOnly: true,
  }),
  Object.freeze({
    id: 'premium-yearly-demo',
    label: 'Premium particulier · annuel (exemple non validé)',
    amountXof: 25000,
    currency: 'XOF',
    interval: 'year',
    demoOnly: true,
  }),
  Object.freeze({
    id: 'business-monthly-demo',
    label: 'Pack PME · mensuel (exemple non validé)',
    amountXof: 10000,
    currency: 'XOF',
    interval: 'month',
    demoOnly: true,
    availability: 'unavailable_pending_business_scope',
  }),
]);

const TRANSITIONS = Object.freeze({
  pending: new Set(['succeeded', 'failed', 'expired']),
  succeeded: new Set(['refunded', 'disputed']),
  failed: new Set(),
  expired: new Set(),
  refunded: new Set(),
  disputed: new Set(['succeeded', 'refunded']),
});

function listDemoOffers() {
  return { status: DEMO_CATALOG_STATUS, offers: DEMO_OFFERS };
}

function createDemoSubscription({ offerId, subjectType = 'user', subjectId }) {
  if (!subjectId || typeof subjectId !== 'string') {
    throw new TypeError('A fictitious subjectId is required.');
  }
  const offer = DEMO_OFFERS.find((item) => item.id === offerId);
  if (!offer) throw new RangeError('Unknown demo offer.');
  if (offer.availability) {
    throw new Error('The business offer is unavailable until its scope is approved.');
  }
  if (subjectType !== 'user') {
    throw new Error('Only fictitious individual subjects are supported in this prototype.');
  }

  return {
    id: `demo-${subjectId}-${offer.id}`,
    subject: { type: subjectType, id: subjectId },
    offerId: offer.id,
    amountXof: offer.amountXof,
    currency: offer.currency,
    status: offer.id === 'free' ? 'active' : 'pending',
    paymentReference: null,
    demoOnly: true,
  };
}

function transitionDemoSubscription(subscription, nextStatus, { eventId } = {}) {
  if (!subscription?.demoOnly) {
    throw new TypeError('Only prototype subscriptions can be transitioned.');
  }
  if (typeof eventId !== 'string' || eventId.trim().length === 0) {
    throw new TypeError('A fictitious eventId is required.');
  }
  if (!TRANSITIONS[subscription.status]?.has(nextStatus)) {
    throw new Error(`Invalid prototype transition: ${subscription.status} -> ${nextStatus}`);
  }

  return {
    ...subscription,
    status: nextStatus,
    lastDemoEventId: eventId,
    // This prototype never creates entitlements, regardless of the state.
    entitlementGranted: false,
  };
}

module.exports = {
  DEMO_CATALOG_STATUS,
  listDemoOffers,
  createDemoSubscription,
  transitionDemoSubscription,
};

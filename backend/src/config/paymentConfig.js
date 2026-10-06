const PAYMENT_METHOD_STATE = Object.freeze({
  AVAILABLE: 'available',
  PREPARED: 'prepared',
  TEMPORARILY_UNAVAILABLE: 'temporarily_unavailable',
});

// This catalogue is deliberately conservative. A method is not available
// until a server connector and a verified settlement callback exist.
const PAYMENT_METHODS = Object.freeze({
  mobile_money: {
    id: 'mobile_money',
    label: 'Mobile Money',
    state: PAYMENT_METHOD_STATE.PREPARED,
    enabled: false,
    reason: 'pending_provider_integration',
  },
  cinetpay: {
    id: 'cinetpay',
    label: 'CinetPay',
    state: PAYMENT_METHOD_STATE.PREPARED,
    enabled: false,
    reason: 'pending_provider_integration',
  },
  bank_card: {
    id: 'bank_card',
    label: 'Carte bancaire',
    state: PAYMENT_METHOD_STATE.TEMPORARILY_UNAVAILABLE,
    enabled: false,
    reason: 'server_connector_not_configured',
  },
  bank_transfer: {
    id: 'bank_transfer',
    label: 'Virement bancaire',
    state: PAYMENT_METHOD_STATE.TEMPORARILY_UNAVAILABLE,
    enabled: false,
    reason: 'manual_reconciliation_not_available',
  },
  cash: {
    id: 'cash',
    label: 'Espèces',
    state: PAYMENT_METHOD_STATE.TEMPORARILY_UNAVAILABLE,
    enabled: false,
    reason: 'manual_reconciliation_not_available',
  },
});

const CANONICAL_PAYMENT_TRANSACTION_COLLECTION = 'payment_transactions';

function getPublicPaymentMethods() {
  return Object.values(PAYMENT_METHODS).map(({ id, label, state, enabled, reason }) => ({
    id, label, state, enabled, reason,
  }));
}

module.exports = {
  PAYMENT_METHOD_STATE,
  PAYMENT_METHODS,
  CANONICAL_PAYMENT_TRANSACTION_COLLECTION,
  getPublicPaymentMethods,
};

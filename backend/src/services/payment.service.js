const { getDb } = require('../config/firebase');
const { AppError } = require('../middleware/errorHandler');
const {
  PAYMENT_METHODS,
  CANONICAL_PAYMENT_TRANSACTION_COLLECTION,
  getPublicPaymentMethods,
} = require('../config/paymentConfig');

class PaymentService {
  getMethods() {
    return getPublicPaymentMethods();
  }

  createPaymentIntent({ userId, methodId }) {
    if (!userId) {
      throw new AppError('Utilisateur authentifié requis', 401, 'AUTH_REQUIRED');
    }
    const method = PAYMENT_METHODS[methodId];
    if (!method) {
      throw new AppError('Moyen de paiement inconnu', 400, 'PAYMENT_METHOD_UNKNOWN');
    }

    // There is intentionally no Firestore write here. An intent can only be
    // persisted once a real server connector and signed callback are enabled.
    if (!method.enabled) {
      throw new AppError(
        `Le moyen de paiement ${method.label} n'est pas disponible.`,
        409,
        'PAYMENT_METHOD_UNAVAILABLE',
      );
    }

    throw new AppError('Aucun connecteur de paiement actif', 503, 'PAYMENT_CONNECTOR_UNAVAILABLE');
  }

  async getUserTransactions(userId) {
    const snapshot = await getDb()
      .collection(CANONICAL_PAYMENT_TRANSACTION_COLLECTION)
      .where('userId', '==', userId)
      .orderBy('createdAt', 'desc')
      .limit(50)
      .get();

    return snapshot.docs.map((doc) => ({ id: doc.id, ...doc.data() }));
  }
}

module.exports = new PaymentService();

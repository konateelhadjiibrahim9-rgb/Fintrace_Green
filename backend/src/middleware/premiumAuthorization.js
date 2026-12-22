const { getDb } = require('../config/firebase');
const { effectiveSubscription } = require('../services/quota.service');
const { AppError } = require('./errorHandler');

/** Require a current Premium entitlement from the server-owned subscription records. */
async function requirePremium(req, res, next) {
  try {
    const userId = req.user?.uid;
    if (!userId) {
      throw new AppError('Authentification requise', 401, 'AUTH_REQUIRED');
    }

    const snapshot = await getDb()
      .collection('subscriptions')
      .where('userId', '==', userId)
      .get();
    const entitlement = effectiveSubscription(
      snapshot.docs.map((doc) => doc.data()),
    );

    if (!entitlement.isPremium) {
      throw new AppError(
        'Cette fonctionnalité nécessite un abonnement Premium actif.',
        403,
        'PREMIUM_REQUIRED',
      );
    }

    req.entitlement = entitlement;
    return next();
  } catch (error) {
    return next(error);
  }
}

module.exports = { requirePremium };

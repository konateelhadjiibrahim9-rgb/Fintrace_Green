const admin = require('firebase-admin');
const { getDb } = require('../config/firebase');
const { AppError } = require('../middleware/errorHandler');

class TransactionRuleService {
  async incrementExecutionCount(userId, ruleId) {
    const ref = getDb()
      .collection('users')
      .doc(userId)
      .collection('transactionRules')
      .doc(ruleId);
    const snapshot = await ref.get();
    if (!snapshot.exists || snapshot.data()?.userId !== userId) {
      throw new AppError('Règle introuvable', 404, 'TRANSACTION_RULE_NOT_FOUND');
    }
    await ref.update({
      executionCount: admin.firestore.FieldValue.increment(1),
      updatedAt: admin.firestore.Timestamp.now(),
    });
    return { ruleId, updated: true };
  }
}

module.exports = new TransactionRuleService();

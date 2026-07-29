const { getDb, getMessaging } = require('../config/firebase');
const logger = require('../utils/logger');

class FCMService {
  /**
   * Envoyer une notification push à un utilisateur spécifique
   * @param {string} userId - ID de l'utilisateur Firebase Auth
   * @param {string} title - Titre de la notification
   * @param {string} body - Corps de la notification
   * @param {object} data - Données supplémentaires (optionnel)
   * @returns {Promise<boolean>} - Succès ou échec
   */
  async sendNotificationToUser(userId, title, body, data = {}) {
    try {
      const db = getDb();
      const messaging = getMessaging();

      // Récupérer le FCM token de l'utilisateur
      const userDoc = await db.collection('users').doc(userId).get();
      
      if (!userDoc.exists) {
        logger.warn(`⚠️ User ${userId} not found for FCM notification`);
        return false;
      }

      const userData = userDoc.data();
      const fcmToken = userData.fcmToken;

      if (!fcmToken) {
        logger.warn(`⚠️ No FCM token for user ${userId}`);
        return false;
      }

      // Construire le message
      const message = {
        token: fcmToken,
        notification: {
          title,
          body,
        },
        data: {
          ...data,
          userId,
          timestamp: new Date().toISOString(),
        },
        android: {
          priority: 'high',
          notification: {
            channel_id: 'fintrace_transactions',
            sound: 'default',
          },
        },
        apns: {
          payload: {
            aps: {
              alert: {
                title,
                body,
              },
              sound: 'default',
              badge: 1,
            },
          },
        },
      };

      // Envoyer la notification
      const response = await messaging.send(message);
      logger.info(`✅ FCM notification sent to user ${userId}: ${response}`);
      return true;
    } catch (error) {
      logger.error(`❌ FCM notification error for user ${userId}:`, error.message);

      // Gérer les erreurs de token invalide
      if (error.code === 'messaging/registration-token-not-registered' ||
          error.code === 'messaging/invalid-registration-token') {
        logger.warn(`⚠️ Invalid FCM token for user ${userId}, removing from database`);
        await this.removeInvalidToken(userId);
      }

      return false;
    }
  }

  /**
   * Envoyer une notification de transaction personnalisée
   * @param {string} userId - ID de l'utilisateur
   * @param {object} transaction - Données de la transaction
   * @returns {Promise<boolean>} - Succès ou échec
   */
  async sendTransactionNotification(userId, transaction) {
    try {
      const amount = transaction.amount || 0;
      const formattedAmount = new Intl.NumberFormat('fr-FR', {
        style: 'currency',
        currency: 'XOF',
      }).format(amount);

      const title = 'Transaction réussie';
      const body = `${formattedAmount} validé`;

      const data = {
        type: 'transaction',
        transactionId: transaction.id || transaction._id,
        amount: amount.toString(),
        category: transaction.category || 'Autre',
      };

      return await this.sendNotificationToUser(userId, title, body, data);
    } catch (error) {
      logger.error(`❌ Transaction notification error:`, error.message);
      return false;
    }
  }

  /**
   * Envoyer des notifications en bulk à plusieurs utilisateurs
   * @param {Array<string>} userIds - Liste des IDs utilisateur
   * @param {string} title - Titre de la notification
   * @param {string} body - Corps de la notification
   * @param {object} data - Données supplémentaires (optionnel)
   * @returns {Promise<object>} - Résultats par utilisateur
   */
  async sendBulkNotifications(userIds, title, body, data = {}) {
    const results = {
      success: [],
      failed: [],
    };

    // Envoyer les notifications en parallèle
    const promises = userIds.map(async (userId) => {
      const success = await this.sendNotificationToUser(userId, title, body, data);
      if (success) {
        results.success.push(userId);
      } else {
        results.failed.push(userId);
      }
    });

    await Promise.all(promises);

    logger.info(`📊 Bulk FCM notification results: ${results.success.length} success, ${results.failed.length} failed`);
    return results;
  }

  /**
   * Supprimer un token FCM invalide de la base de données
   * @param {string} userId - ID de l'utilisateur
   * @returns {Promise<void>}
   */
  async removeInvalidToken(userId) {
    try {
      const db = getDb();
      await db.collection('users').doc(userId).update({
        fcmToken: null,
      });
      logger.info(`✅ Removed invalid FCM token for user ${userId}`);
    } catch (error) {
      logger.error(`❌ Error removing invalid FCM token for user ${userId}:`, error.message);
    }
  }

  /**
   * Mettre à jour le FCM token d'un utilisateur
   * @param {string} userId - ID de l'utilisateur
   * @param {string} fcmToken - Nouveau FCM token
   * @returns {Promise<boolean>} - Succès ou échec
   */
  async updateFCMToken(userId, fcmToken) {
    try {
      const db = getDb();
      console.log(`[FCM Service] Attempting to update FCM token for user ${userId}`);
      console.log(`[FCM Service] FCM token: ${fcmToken.substring(0, 20)}...`);
      console.log(`[FCM Service] DB instance:`, db ? 'initialized' : 'null');
      
      await db.collection('users').doc(userId).set({
        fcmToken,
        fcmTokenUpdatedAt: new Date(),
      }, { merge: true });
      
      logger.info(`✅ Updated FCM token for user ${userId}`);
      return true;
    } catch (error) {
      console.error(`[FCM Service] ERREUR updating FCM token for user ${userId}:`, error);
      console.error(`[FCM Service] Error code:`, error.code);
      console.error(`[FCM Service] Error message:`, error.message);
      console.error(`[FCM Service] Stack trace:`, error.stack);
      logger.error(`❌ Error updating FCM token for user ${userId}:`, error.message);
      return false;
    }
  }

  /**
   * Envoyer une notification de test
   * @param {string} userId - ID de l'utilisateur
   * @returns {Promise<boolean>} - Succès ou échec
   */
  async sendTestNotification(userId) {
    return await this.sendNotificationToUser(
      userId,
      'Test Notification',
      'Ceci est un test de notification push FinTrace Green',
      { type: 'test' }
    );
  }
}

module.exports = new FCMService();

const admin = require('firebase-admin');
const AppLogger = require('../utils/logger');

/**
 * Service de gestion des notifications push Firebase Cloud Messaging
 * Envoie des notifications ciblées aux utilisateurs
 */
class PushNotificationService {
  constructor() {
    this.messaging = admin.messaging();
  }

  /**
   * Envoie une notification à un utilisateur spécifique
   * @param {string} userId - ID de l'utilisateur
   * @param {object} notification - Objet notification
   * @param {string} notification.title - Titre de la notification
   * @param {string} notification.body - Corps de la notification
   * @param {object} notification.data - Données supplémentaires
   * @returns {Promise<boolean>} Succès de l'envoi
   */
  async sendToUser(userId, notification) {
    let fcmToken;
    try {
      AppLogger.info(`🔔 Envoi notification à l'utilisateur ${userId}`);

      // Récupérer le token FCM depuis Firestore
      const userDoc = await admin.firestore().collection('users').doc(userId).get();
      
      if (!userDoc.exists) {
        AppLogger.error(`❌ Utilisateur ${userId} non trouvé`);
        return false;
      }

      const userData = userDoc.data();
      fcmToken = userData.fcmToken;

      if (!fcmToken) {
        AppLogger.error(`❌ Token FCM non trouvé pour l'utilisateur ${userId}`);
        return false;
      }

      // Construire le message
      const message = {
        token: fcmToken,
        notification: {
          title: notification.title,
          body: notification.body,
        },
        data: notification.data || {},
        android: {
          priority: 'high',
          notification: {
            channel_id: 'fintrace_notifications',
            sound: 'default',
          },
        },
        apns: {
          payload: {
            aps: {
              sound: 'default',
              badge: 1,
            },
          },
        },
      };

      // Envoyer la notification
      const response = await this.messaging.send(message);
      
      AppLogger.info(`✅ Notification envoyée avec succès: ${response}`);
      return true;
    } catch (error) {
      AppLogger.error(`❌ Erreur envoi notification: ${error.message}`);
      
      // Gérer les tokens invalides
      if (
        error.code === 'messaging/registration-token-not-registered'
        && fcmToken
      ) {
        AppLogger.warn(`⚠️ Token FCM invalide pour l'utilisateur ${userId}, suppression...`);
        await this.unregisterToken(userId, fcmToken);
      }
      
      return false;
    }
  }

  /**
   * Envoie une notification à plusieurs utilisateurs
   * @param {Array<string>} userIds - Liste des IDs utilisateurs
   * @param {object} notification - Objet notification
   * @returns {Promise<object>} Résultats par utilisateur
   */
  async sendToMultipleUsers(userIds, notification) {
    const results = {
      success: [],
      failed: [],
    };

    for (const userId of userIds) {
      const success = await this.sendToUser(userId, notification);
      if (success) {
        results.success.push(userId);
      } else {
        results.failed.push(userId);
      }
    }

    AppLogger.info(`📊 Résultats envoi multiple: ${results.success.length} succès, ${results.failed.length} échecs`);
    return results;
  }

  /**
   * Envoie une notification à tous les utilisateurs
   * @param {object} notification - Objet notification
   * @returns {Promise<number>} Nombre d'utilisateurs notifiés
   */
  async sendToAll(notification) {
    try {
      AppLogger.info('📢 Envoi notification à tous les utilisateurs');

      // Récupérer tous les utilisateurs avec un token FCM
      const snapshot = await admin.firestore()
        .collection('users')
        .where('fcmToken', '!=', null)
        .get();

      const userIds = snapshot.docs.map(doc => doc.id);
      
      if (userIds.length === 0) {
        AppLogger.warn('⚠️ Aucun utilisateur avec token FCM trouvé');
        return 0;
      }

      const results = await this.sendToMultipleUsers(userIds, notification);
      return results.success.length;
    } catch (error) {
      AppLogger.error(`❌ Erreur envoi à tous: ${error.message}`);
      return 0;
    }
  }

  /**
   * Envoie une notification à un topic
   * @param {string} topic - Nom du topic
   * @param {object} notification - Objet notification
   * @returns {Promise<boolean>} Succès de l'envoi
   */
  async sendToTopic(topic, notification) {
    try {
      AppLogger.info(`📢 Envoi notification au topic ${topic}`);

      const message = {
        topic: topic,
        notification: {
          title: notification.title,
          body: notification.body,
        },
        data: notification.data || {},
        android: {
          priority: 'high',
          notification: {
            channel_id: 'fintrace_notifications',
            sound: 'default',
          },
        },
        apns: {
          payload: {
            aps: {
              sound: 'default',
              badge: 1,
            },
          },
        },
      };

      const response = await this.messaging.send(message);
      AppLogger.info(`✅ Notification envoyée au topic: ${response}`);
      return true;
    } catch (error) {
      AppLogger.error(`❌ Erreur envoi topic: ${error.message}`);
      return false;
    }
  }

  /**
   * Enregistre un token FCM pour un utilisateur
   * @param {string} userId - ID de l'utilisateur
   * @param {string} token - Token FCM
   * @returns {Promise<boolean>} Succès de l'enregistrement
   */
  async registerToken(userId, token) {
    try {
      await admin.firestore().collection('users').doc(userId).update({
        fcmToken: token,
        fcmTokenUpdatedAt: admin.firestore.FieldValue.serverTimestamp(),
      });

      AppLogger.info(`✅ Token FCM enregistré pour l'utilisateur ${userId}`);
      return true;
    } catch (error) {
      AppLogger.error(`❌ Erreur enregistrement token: ${error.message}`);
      return false;
    }
  }

  /**
   * Supprime un token FCM pour un utilisateur
   * @param {string} userId - ID de l'utilisateur
   * @param {string} token - Token FCM à supprimer
   * @returns {Promise<boolean>} Succès de la suppression
   */
  async unregisterToken(userId, token) {
    try {
      const db = admin.firestore();
      const userRef = db.collection('users').doc(userId);

      await db.runTransaction(async (transaction) => {
        const userDoc = await transaction.get(userRef);
        if (userDoc.exists && userDoc.data().fcmToken === token) {
          transaction.update(userRef, {
            fcmToken: admin.firestore.FieldValue.delete(),
          });
        }
      });

      AppLogger.info(`✅ Token FCM supprimé pour l'utilisateur ${userId}`);
      return true;
    } catch (error) {
      AppLogger.error(`❌ Erreur suppression token: ${error.message}`);
      return false;
    }
  }

  /**
   * Rafraîchit les tokens FCM pour un utilisateur
   * @param {string} userId - ID de l'utilisateur
   * @param {string} newToken - Nouveau token FCM
   * @returns {Promise<boolean>} Succès du rafraîchissement
   */
  async refreshToken(userId, newToken) {
    try {
      await admin.firestore().collection('users').doc(userId).update({
        fcmToken: newToken,
        fcmTokenUpdatedAt: admin.firestore.FieldValue.serverTimestamp(),
      });

      AppLogger.info(`✅ Token FCM rafraîchi pour l'utilisateur ${userId}`);
      return true;
    } catch (error) {
      AppLogger.error(`❌ Erreur rafraîchissement token: ${error.message}`);
      return false;
    }
  }

  /**
   * Envoie une alerte de budget
   * @param {string} userId - ID de l'utilisateur
   * @param {string} category - Catégorie du budget
   * @param {number} spent - Montant dépensé
   * @param {number} limit - Limite du budget
   * @param {number} percentage - Pourcentage dépensé
   * @returns {Promise<boolean>} Succès de l'envoi
   */
  async sendBudgetAlert(userId, category, spent, limit, percentage) {
    const notification = {
      title: '⚠️ Alert Budget',
      body: `Vous avez dépassé votre budget ${category} de ${percentage.toFixed(1)}%`,
      data: {
        type: 'budget_alert',
        category: category,
        spent: spent.toString(),
        limit: limit.toString(),
        percentage: percentage.toString(),
      },
    };

    return await this.sendToUser(userId, notification);
  }

  /**
   * Envoie une confirmation de paiement
   * @param {string} userId - ID de l'utilisateur
   * @param {string} subscriptionId - ID de l'abonnement
   * @param {string} tier - Niveau d'abonnement
   * @param {string} endDate - Date de fin
   * @returns {Promise<boolean>} Succès de l'envoi
   */
  async sendPaymentConfirmation(userId, subscriptionId, tier, endDate) {
    const notification = {
      title: '✅ Paiement confirmé',
      body: `Votre abonnement ${tier} est actif jusqu'au ${endDate}`,
      data: {
        type: 'payment_confirmed',
        subscriptionId: subscriptionId,
        tier: tier,
        endDate: endDate,
      },
    };

    return await this.sendToUser(userId, notification);
  }

  /**
   * Envoie un conseil ESG
   * @param {string} userId - ID de l'utilisateur
   * @param {number} score - Score ESG
   * @param {string} category - Catégorie du conseil
   * @param {string} advice - Conseil
   * @returns {Promise<boolean>} Succès de l'envoi
   */
  async sendEsgAdvice(userId, score, category, advice) {
    const notification = {
      title: '🌱 Conseil ESG',
      body: advice,
      data: {
        type: 'esg_advice',
        score: score.toString(),
        category: category,
        advice: advice,
      },
    };

    return await this.sendToUser(userId, notification);
  }

  /**
   * Envoie un rappel de paiement
   * @param {string} userId - ID de l'utilisateur
   * @param {string} subscriptionId - ID de l'abonnement
   * @param {number} daysLeft - Jours restants
   * @param {number} amount - Montant
   * @returns {Promise<boolean>} Succès de l'envoi
   */
  async sendPaymentReminder(userId, subscriptionId, daysLeft, amount) {
    const notification = {
      title: '⏰ Rappel paiement',
      body: `Votre abonnement expire dans ${daysLeft} jours. Renouvelez-le pour ${amount} FCFA`,
      data: {
        type: 'payment_reminder',
        subscriptionId: subscriptionId,
        daysLeft: daysLeft.toString(),
        amount: amount.toString(),
      },
    };

    return await this.sendToUser(userId, notification);
  }
}

module.exports = PushNotificationService;

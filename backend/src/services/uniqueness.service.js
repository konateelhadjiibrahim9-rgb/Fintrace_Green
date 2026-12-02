/**
 * Service de vérification d'unicité pour emails et numéros de téléphone
 * Assure l'intégrité des données en évitant les doublons
 */

const { getDb } = require('../config/firebase');
const logger = require('../utils/logger');
const { AppError } = require('../middleware/errorHandler');

class UniquenessService {
  constructor() {
    // Lazy initialization - db will be set when needed
    this.db = null;
    this.usersCollection = 'users';
    this.emailsCollection = 'uniqueEmails';
    this.phonesCollection = 'uniquePhones';
  }

  _ensureDb() {
    if (!this.db) {
      this.db = getDb();
    }
  }

  /**
   * Vérifie si un email est déjà utilisé
   */
  async isEmailTaken(email) {
    try {
      this._ensureDb();
      // Normaliser l'email (minuscules, trim)
      const normalizedEmail = email.toLowerCase().trim();

      // Vérifier dans la collection d'emails uniques
      const emailDoc = await this.db
        .collection(this.emailsCollection)
        .doc(normalizedEmail)
        .get();

      if (emailDoc.exists) {
        logger.info(`Email déjà utilisé: ${normalizedEmail}`);
        return true;
      }

      // Vérifier également dans les utilisateurs (double sécurité)
      const usersSnapshot = await this.db
        .collection(this.usersCollection)
        .where('email', '==', normalizedEmail)
        .limit(1)
        .get();

      if (!usersSnapshot.empty) {
        logger.info(`Email trouvé dans users: ${normalizedEmail}`);
        return true;
      }

      return false;
    } catch (error) {
      logger.error('Erreur vérification email', error);
      throw error;
    }
  }

  /**
   * Vérifie si un numéro de téléphone est déjà utilisé
   */
  async isPhoneTaken(phoneNumber) {
    try {
      this._ensureDb();
      // Normaliser le numéro (enlever espaces, tirets, etc.)
      const normalizedPhone = phoneNumber.replace(/[\s\-\(\)]/g, '');

      // Vérifier dans la collection de téléphones uniques
      const phoneDoc = await this.db
        .collection(this.phonesCollection)
        .doc(normalizedPhone)
        .get();

      if (phoneDoc.exists) {
        logger.info(`Téléphone déjà utilisé: ${normalizedPhone}`);
        return true;
      }

      // Vérifier également dans les utilisateurs
      const usersSnapshot = await this.db
        .collection(this.usersCollection)
        .where('phoneNumber', '==', normalizedPhone)
        .limit(1)
        .get();

      if (!usersSnapshot.empty) {
        logger.info(`Téléphone trouvé dans users: ${normalizedPhone}`);
        return true;
      }

      // Vérifier dans les comptes Mobile Money
      const mmAccountsSnapshot = await this.db
        .collectionGroup('mobileMoneyAccounts')
        .where('phoneNumber', '==', normalizedPhone)
        .limit(1)
        .get();

      if (!mmAccountsSnapshot.empty) {
        logger.info(`Téléphone trouvé dans MM accounts: ${normalizedPhone}`);
        return true;
      }

      return false;
    } catch (error) {
      logger.error('Erreur vérification téléphone', error);
      throw error;
    }
  }

  /**
   * Enregistre un email comme utilisé
   */
  async registerEmail(email, userId) {
    try {
      this._ensureDb();
      const normalizedEmail = email.toLowerCase().trim();

      await this.db.collection(this.emailsCollection).doc(normalizedEmail).set({
        userId,
        email: normalizedEmail,
        registeredAt: new Date().toISOString(),
      });

      logger.info(`Email enregistré: ${normalizedEmail} pour user: ${userId}`);
      return true;
    } catch (error) {
      logger.error('Erreur enregistrement email', error);
      throw error;
    }
  }

  /**
   * Enregistre un numéro de téléphone comme utilisé
   */
  async registerPhone(phoneNumber, userId) {
    try {
      this._ensureDb();
      const normalizedPhone = phoneNumber.replace(/[\s\-\(\)]/g, '');

      await this.db.collection(this.phonesCollection).doc(normalizedPhone).set({
        userId,
        phoneNumber: normalizedPhone,
        registeredAt: new Date().toISOString(),
      });

      logger.info(`Téléphone enregistré: ${normalizedPhone} pour user: ${userId}`);
      return true;
    } catch (error) {
      logger.error('Erreur enregistrement téléphone', error);
      throw error;
    }
  }

  /**
   * Supprime un email (lors de la suppression du compte)
   */
  async unregisterEmail(email) {
    try {
      this._ensureDb();
      const normalizedEmail = email.toLowerCase().trim();

      await this.db.collection(this.emailsCollection).doc(normalizedEmail).delete();

      logger.info(`Email supprimé: ${normalizedEmail}`);
      return true;
    } catch (error) {
      logger.error('Erreur suppression email', error);
      throw error;
    }
  }

  /**
   * Supprime un numéro de téléphone (lors de la suppression du compte)
   */
  async unregisterPhone(phoneNumber) {
    try {
      this._ensureDb();
      const normalizedPhone = phoneNumber.replace(/[\s\-\(\)]/g, '');

      await this.db.collection(this.phonesCollection).doc(normalizedPhone).delete();

      logger.info(`Téléphone supprimé: ${normalizedPhone}`);
      return true;
    } catch (error) {
      logger.error('Erreur suppression téléphone', error);
      throw error;
    }
  }

  /**
   * Vérifie qu'une entrée du registre d'unicité appartient bien à `userId`.
   * Une entrée absente est refusée aussi : on ne libère pas une valeur
   * qu'on ne peut pas rattacher à l'utilisateur.
   */
  async _assertRegistrationOwner(collection, key, userId) {
    const doc = await this.db.collection(collection).doc(key).get();
    if (!doc.exists || doc.data().userId !== userId) {
      throw new AppError('Cette valeur n\'est pas associée à votre compte', 403, 'REGISTRATION_NOT_OWNED');
    }
  }

  /**
   * Met à jour un email (changement d'email)
   */
  async updateEmail(oldEmail, newEmail, userId) {
    try {
      this._ensureDb();
      const normalizedOldEmail = oldEmail.toLowerCase().trim();
      const normalizedNewEmail = newEmail.toLowerCase().trim();

      // Vérifier si le nouvel email est déjà utilisé
      const isTaken = await this.isEmailTaken(newEmail);
      if (isTaken) {
        throw new Error('Le nouvel email est déjà utilisé');
      }

      // SÉCURITÉ: n'autoriser que le propriétaire de l'ancien email à le libérer
      await this._assertRegistrationOwner(this.emailsCollection, normalizedOldEmail, userId);

      // Supprimer l'ancien email
      await this.unregisterEmail(oldEmail);

      // Enregistrer le nouvel email
      await this.registerEmail(newEmail, userId);

      logger.info(`Email mis à jour: ${normalizedOldEmail} -> ${normalizedNewEmail}`);
      return true;
    } catch (error) {
      logger.error('Erreur mise à jour email', error);
      throw error;
    }
  }

  /**
   * Met à jour un numéro de téléphone
   */
  async updatePhone(oldPhone, newPhone, userId) {
    try {
      this._ensureDb();
      const normalizedOldPhone = oldPhone.replace(/[\s\-\(\)]/g, '');
      const normalizedNewPhone = newPhone.replace(/[\s\-\(\)]/g, '');

      // Vérifier si le nouveau numéro est déjà utilisé
      const isTaken = await this.isPhoneTaken(newPhone);
      if (isTaken) {
        throw new Error('Le nouveau numéro de téléphone est déjà utilisé');
      }

      // SÉCURITÉ: n'autoriser que le propriétaire de l'ancien numéro à le libérer
      await this._assertRegistrationOwner(this.phonesCollection, normalizedOldPhone, userId);

      // Supprimer l'ancien numéro
      await this.unregisterPhone(oldPhone);

      // Enregistrer le nouveau numéro
      await this.registerPhone(newPhone, userId);

      logger.info(`Téléphone mis à jour: ${normalizedOldPhone} -> ${normalizedNewPhone}`);
      return true;
    } catch (error) {
      logger.error('Erreur mise à jour téléphone', error);
      throw error;
    }
  }

  /**
   * Vérifie simultanément email et téléphone
   */
  async checkUniqueness({ email, phoneNumber }) {
    try {
      this._ensureDb();
      const results = {
        email: { isTaken: false, message: '' },
        phoneNumber: { isTaken: false, message: '' },
      };

      if (email) {
        const emailTaken = await this.isEmailTaken(email);
        results.email = {
          isTaken: emailTaken,
          message: emailTaken ? 'Cet email est déjà utilisé' : '',
        };
      }

      if (phoneNumber) {
        const phoneTaken = await this.isPhoneTaken(phoneNumber);
        results.phoneNumber = {
          isTaken: phoneTaken,
          message: phoneTaken ? 'Ce numéro de téléphone est déjà utilisé' : '',
        };
      }

      return results;
    } catch (error) {
      logger.error('Erreur vérification unicité', error);
      throw error;
    }
  }

  /**
   * Nettoie les enregistrements d'un utilisateur (lors de la suppression du compte)
   */
  async cleanupUserRegistrations(userId) {
    try {
      this._ensureDb();
      // Récupérer l'utilisateur pour obtenir email et téléphone
      const userDoc = await this.db.collection(this.usersCollection).doc(userId).get();

      if (!userDoc.exists) {
        logger.warn(`Utilisateur non trouvé: ${userId}`);
        return false;
      }

      const userData = userDoc.data();

      // Supprimer l'email
      if (userData.email) {
        await this.unregisterEmail(userData.email);
      }

      // Supprimer le téléphone
      if (userData.phoneNumber) {
        await this.unregisterPhone(userData.phoneNumber);
      }

      logger.info(`Nettoyage complet pour user: ${userId}`);
      return true;
    } catch (error) {
      logger.error('Erreur nettoyage utilisateur', error);
      throw error;
    }
  }
}

module.exports = UniquenessService;

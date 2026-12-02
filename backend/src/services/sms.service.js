const logger = require('../utils/logger');
const { AppError } = require('../middleware/errorHandler');
const { canExposeOtp } = require('../utils/otpSecurity');

/**
 * Service d'envoi de SMS pour FinTrace Green
 * Supporte Twilio, Africa's Talking, Firebase SMS, et autres providers
 */
class SMSService {
  constructor() {
    this.provider = null;
    this.initializeProvider();
  }

  /**
   * Initialise le provider SMS selon la configuration
   */
  initializeProvider() {
    const providerName = process.env.SMS_PROVIDER || 'twilio';

    try {
      switch (providerName) {
        case 'twilio':
          this.initializeTwilio();
          break;
        case 'africastalking':
          this.initializeAfricasTalking();
          break;
        case 'firebase':
          this.initializeFirebaseSMS();
          break;
        case 'vonage':
          this.initializeVonage();
          break;
        default:
          this.initializeTwilio();
      }
      logger.info(`Service SMS initialisé: ${providerName}`);
    } catch (error) {
      logger.warn(`SMS provider ${providerName} non configuré: ${error.message}`);
      logger.info('Les notifications SMS seront désactivées. Configurez les variables d\'environnement pour activer.');
      // Ne pas bloquer le démarrage - le service fonctionne sans SMS
      this.provider = null;
    }
  }

  /**
   * Initialise Twilio
   */
  initializeTwilio() {
    const twilio = require('twilio');
    const accountSid = process.env.TWILIO_ACCOUNT_SID;
    const authToken = process.env.TWILIO_AUTH_TOKEN;
    
    if (!accountSid || !authToken) {
      throw new Error('Configuration Twilio manquante');
    }

    this.provider = {
      name: 'twilio',
      client: twilio(accountSid, authToken),
      fromNumber: process.env.TWILIO_PHONE_NUMBER,
      messagingServiceSid: process.env.TWILIO_MESSAGING_SERVICE_SID,
    };
  }

  /**
   * Initialise Africa's Talking (pour l'Afrique)
   */
  initializeAfricasTalking() {
    const AfricasTalking = require('africastalking');
    
    const credentials = {
      apiKey: process.env.AFRICASTALKING_API_KEY,
      username: process.env.AFRICASTALKING_USERNAME,
      env: 'production', // Force l'environnement de production
    };

    // Log pour débogage - vérifier les credentials réels
    const actualSenderId = process.env.AFRICASTALKING_SENDER_ID || '';
    logger.info('Credentials Africa\'s Talking:', {
      username: credentials.username,
      apiKeyLength: credentials.apiKey?.length,
      apiKeyPrefix: credentials.apiKey?.substring(0, 10) + '...',
      env: credentials.env,
      senderId: actualSenderId || '(vide - routage par défaut)'
    });

    if (!credentials.apiKey || !credentials.username) {
      throw new Error('Configuration Africa\'s Talking manquante');
    }

    const client = AfricasTalking(credentials);
    
    this.provider = {
      name: 'africastalking',
      client,
      from: process.env.AFRICASTALKING_SENDER_ID || '', // Utiliser le routage par défaut si vide
    };
  }

  /**
   * Initialise Firebase SMS
   */
  initializeFirebaseSMS() {
    const admin = require('firebase-admin');

    this.provider = {
      name: 'firebase',
      get auth() {
        return admin.auth();
      },
    };
  }

  /**
   * Initialise Vonage (Nexmo)
   */
  initializeVonage() {
    const { Vonage } = require('@vonage/server-sdk');
    
    const client = new Vonage({
      apiKey: process.env.VONAGE_API_KEY,
      apiSecret: process.env.VONAGE_API_SECRET,
    });

    this.provider = {
      name: 'vonage',
      client,
      from: process.env.VONAGE_FROM_NUMBER || 'FinTrace',
    };
  }

  /**
   * Envoie un SMS avec le code OTP
   * @param {string} phoneNumber - Numéro de téléphone (format international +XXX)
   * @param {string} otp - Code OTP
   * @param {string} fullName - Nom complet de l'utilisateur
   * @returns {Promise<Object>} Résultat de l'envoi
   */
  async sendOTPSMS(phoneNumber, otp, fullName = '') {
    try {
      const message = this.formatOTPMessage(otp, fullName);
      
      // Mode mock/développement - log uniquement si pas de provider configuré
      if (!this.provider) {
        // SÉCURITÉ: ni le code ni le numéro complet dans les logs, sauf développement explicite.
        if (canExposeOtp()) {
          logger.warn(`[SMS MOCK] OTP pour ${phoneNumber}: ${otp}`);
          logger.info(`[SMS MOCK] Message: ${message}`);
        } else {
          logger.warn(`[SMS MOCK] SMS non envoyé à ${this.maskPhoneNumber(phoneNumber)} : aucun provider configuré`);
        }
        
        // Retourner succès avec indication mock pour permettre les tests
        return {
          success: true,
          messageId: 'mock-mode',
          preview: true,
          provider: 'mock',
          ...(canExposeOtp() && { otp }), // Uniquement en développement explicite
          note: 'Mode test: Configurez TWILIO_ACCOUNT_SID et TWILIO_AUTH_TOKEN pour envoyer de vrais SMS'
        };
      }

      // Normaliser le numéro de téléphone
      const normalizedNumber = this.normalizePhoneNumber(phoneNumber);

      let result;
      switch (this.provider.name) {
        case 'twilio':
          result = await this.sendTwilioSMS(normalizedNumber, message);
          break;
        case 'africastalking':
          result = await this.sendAfricasTalkingSMS(normalizedNumber, message);
          break;
        case 'vonage':
          result = await this.sendVonageSMS(normalizedNumber, message);
          break;
        case 'firebase':
          result = await this.sendFirebaseSMS(normalizedNumber, message);
          break;
        default:
          throw new Error('Provider SMS non supporté');
      }

      logger.info(`SMS OTP envoyé à ${this.maskPhoneNumber(normalizedNumber)}`);
      
      return {
        success: true,
        messageId: result.messageId || result.sid,
        provider: this.provider.name,
        to: this.maskPhoneNumber(normalizedNumber),
      };
    } catch (error) {
      logger.error('Erreur envoi SMS OTP details:', {
        message: error.message,
        code: error.code,
        response: error.response?.data || error.response,
        status: error.response?.status,
        stack: error.stack
      });
      
      if (error instanceof AppError) {
        throw error;
      }
      
      // Erreurs spécifiques selon le provider
      if (error.code === 21211) { // Twilio: Invalid phone number
        throw new AppError('Numéro de téléphone invalide', 400, 'INVALID_PHONE_NUMBER');
      }
      if (error.code === 21608) { // Twilio: Unable to send to this number
        throw new AppError('Impossible d\'envoyer à ce numéro', 400, 'SMS_SEND_FAILED');
      }
      
      throw new AppError('Erreur lors de l\'envoi du SMS', 500, 'SMS_SEND_ERROR');
    }
  }

  /**
   * Envoie SMS via Twilio
   */
  async sendTwilioSMS(to, message) {
    const options = {
      body: message,
      to: to,
    };

    // Utiliser Messaging Service si configuré, sinon from number
    if (this.provider.messagingServiceSid) {
      options.messagingServiceSid = this.provider.messagingServiceSid;
    } else {
      options.from = this.provider.fromNumber;
    }

    const result = await this.provider.client.messages.create(options);
    return { messageId: result.sid, sid: result.sid };
  }

  /**
   * Envoie SMS via Africa's Talking
   */
  async sendAfricasTalkingSMS(to, message) {
    // Formatage pour Africa's Talking - exige le 0 après l'indicatif pour la Côte d'Ivoire
    let formattedPhone = to.trim();
    
    // Nettoyage des caractères non numériques sauf le +
    formattedPhone = formattedPhone.replace(/[^\d+]/g, '');
    
    // Formatage spécifique pour la Côte d'Ivoire : +2250 + numéro (12 caractères)
    if (!formattedPhone.startsWith('+')) {
      if (formattedPhone.startsWith('0')) {
        // 0171597355 -> +2250171597355
        formattedPhone = '+225' + formattedPhone;
      } else {
        // 71597355 -> +225071597355
        formattedPhone = '+2250' + formattedPhone;
      }
    } else if (formattedPhone.startsWith('+225') && !formattedPhone.startsWith('+2250')) {
      // +225171597355 -> +2250171597355 (ajouter le 0 après l'indicatif)
      formattedPhone = '+2250' + formattedPhone.substring(4);
    }
    
    const sms = this.provider.client.SMS;
    const result = await sms.send({
      to: [formattedPhone],
      message: message,
      from: this.provider.from,
    });

    // Log la réponse brute pour débogage
    logger.info('Réponse Africa\'s Talking brute:', JSON.stringify(result, null, 2));

    if (result.SMSMessageData && result.SMSMessageData.Recipients.length > 0) {
      return {
        messageId: result.SMSMessageData.Recipients[0].messageId,
        status: result.SMSMessageData.Recipients[0].status,
      };
    }

    // Essayer une autre structure de réponse possible
    if (result.SMSMessageData && result.SMSMessageData.Message) {
      return {
        messageId: result.SMSMessageData.Message,
        status: 'sent',
      };
    }

    // Si la réponse a une structure différente, retourner un succès générique
    if (result && (result.status === 'Success' || result.statusCode === 200)) {
      return {
        messageId: result.messageId || 'unknown',
        status: result.status || 'sent',
      };
    }

    throw new Error('Réponse Africa\'s Talking invalide');
  }

  /**
   * Envoie SMS via Vonage
   */
  async sendVonageSMS(to, message) {
    const result = await this.provider.client.sms.send({
      from: this.provider.from,
      to: to,
      text: message,
    });

    return {
      messageId: result.messages[0]['message-id'],
      status: result.messages[0].status,
    };
  }

  /**
   * Envoie SMS via Firebase
   * Note: Firebase ne permet pas l'envoi direct de SMS,
   * mais on peut utiliser Firebase pour vérifier les numéros
   */
  async sendFirebaseSMS(phoneNumber, message) {
    // Firebase Auth ne permet pas l'envoi direct de SMS personnalisés
    // On utilise la vérification de numéro Firebase
    logger.warn('Firebase SMS: utilisation de la vérification de numéro Firebase');
    
    return {
      messageId: 'firebase-verification',
      note: 'Utilisez Firebase Phone Auth pour la vérification',
    };
  }

  /**
   * Formate le message SMS OTP
   * @param {string} otp - Code OTP
   * @param {string} fullName - Nom de l'utilisateur
   * @returns {string} Message formaté
   */
  formatOTPMessage(otp, fullName = '') {
    const greeting = fullName ? `Bonjour ${fullName},` : 'Bonjour,';
    
    return `${greeting}

Votre code de vérification FinTrace Green est: ${otp}

Ce code est valable 10 minutes. Ne le partagez avec personne.

Si vous n'avez pas demandé ce code, ignorez ce message.

© FinTrace Green`;
  }

  /**
   * Normalise un numéro de téléphone au format international
   * @param {string} phoneNumber - Numéro de téléphone
   * @returns {string} Numéro normalisé
   */
  normalizePhoneNumber(phoneNumber) {
    // Supprimer les espaces et caractères non numériques
    let cleaned = phoneNumber.replace(/\s+/g, '').replace(/[^\d+]/g, '');
    
    // Si le numéro commence par 00, remplacer par +
    if (cleaned.startsWith('00')) {
      cleaned = '+' + cleaned.substring(2);
    }
    
    // Si le numéro commence par 0 mais pas par +, ajouter l'indicatif pays par défaut SANS le 0
    if (!cleaned.startsWith('+') && cleaned.startsWith('0')) {
      const defaultCountryCode = process.env.DEFAULT_COUNTRY_CODE || '225'; // Côte d'Ivoire par défaut
      cleaned = '+' + defaultCountryCode + cleaned.substring(1); // Retire le 0 initial
    }
    // Si le numéro ne commence pas par +, ajouter +
    else if (!cleaned.startsWith('+')) {
      cleaned = '+' + cleaned;
    }
    
    return cleaned;
  }

  /**
   * Masque un numéro de téléphone pour l'affichage
   * @param {string} phoneNumber - Numéro de téléphone
   * @returns {string} Numéro masqué
   */
  maskPhoneNumber(phoneNumber) {
    // Garder le code pays et les 3 derniers chiffres
    if (phoneNumber.length < 8) return phoneNumber;
    
    const countryCode = phoneNumber.substring(0, 4); // +XXX
    const lastDigits = phoneNumber.slice(-3);
    const masked = phoneNumber.substring(4, phoneNumber.length - 3).replace(/./g, '*');
    
    return `${countryCode}${masked}${lastDigits}`;
  }

  /**
   * Vérifie la validité d'un numéro de téléphone
   * @param {string} phoneNumber - Numéro de téléphone
   * @returns {boolean} true si valide
   */
  isValidPhoneNumber(phoneNumber) {
    const normalized = this.normalizePhoneNumber(phoneNumber);
    // Format E.164: + suivi de 7 à 15 chiffres
    const e164Regex = /^\+[1-9]\d{7,14}$/;
    return e164Regex.test(normalized);
  }

  /**
   * Récupère le solde/ratios du compte SMS (si disponible)
   * @returns {Promise<Object>} Informations sur le compte
   */
  async getAccountInfo() {
    try {
      if (!this.provider) {
        return { status: 'not_configured' };
      }

      if (this.provider.name === 'twilio') {
        const balance = await this.provider.client.balance.fetch();
        return {
          provider: 'twilio',
          balance: balance.balance,
          currency: balance.currency,
          status: 'active',
        };
      }

      if (this.provider.name === 'africastalking') {
        const user = await this.provider.client.application.fetchData();
        return {
          provider: 'africastalking',
          balance: user.UserData.balance,
          currency: user.UserData.currencyCode,
          status: 'active',
        };
      }

      return {
        provider: this.provider.name,
        status: 'active',
      };
    } catch (error) {
      logger.error('Erreur récupération info compte SMS:', error.message);
      return {
        provider: this.provider?.name,
        status: 'error',
        error: error.message,
      };
    }
  }
}

module.exports = new SMSService();

const axios = require('axios');
const crypto = require('crypto');
const logger = require('../utils/logger');
const { getDb } = require('../config/firebase');

class MobileMoneyService {
  constructor() {
    this.providers = {
      orange_money: {
        baseUrl: process.env.ORANGE_MONEY_API_URL || 'https://api.orange.com/orange-money-moneytransfer',
        apiKey: process.env.ORANGE_MONEY_API_KEY,
        apiSecret: process.env.ORANGE_MONEY_API_SECRET,
        merchantId: process.env.ORANGE_MONEY_MERCHANT_ID,
      },
      mtn_money: {
        baseUrl: process.env.MTN_MONEY_API_URL || 'https://api.mtn.com/v1.0',
        apiKey: process.env.MTN_MONEY_API_KEY,
        apiSecret: process.env.MTN_MONEY_API_SECRET,
        merchantId: process.env.MTN_MONEY_MERCHANT_ID,
      },
      moov_money: {
        baseUrl: process.env.MOOV_MONEY_API_URL || 'https://api.moov.ci',
        apiKey: process.env.MOOV_MONEY_API_KEY,
        apiSecret: process.env.MOOV_MONEY_API_SECRET,
        merchantId: process.env.MOOV_MONEY_MERCHANT_ID,
      },
    };
  }

  // Authentification auprès des APIs Mobile Money
  async authenticate(provider) {
    logger.info(`[MobileMoneyService] authenticate() called for provider: ${provider}`);
    
    const config = this.providers[provider];
    if (!config) {
      logger.error(`[MobileMoneyService] Provider ${provider} not configured`, {
        availableProviders: Object.keys(this.providers)
      });
      throw new Error(`Provider ${provider} not configured`);
    }

    logger.info(`[MobileMoneyService] Provider config loaded`, {
      provider,
      baseUrl: config.baseUrl,
      hasApiKey: !!config.apiKey,
      hasApiSecret: !!config.apiSecret,
      hasMerchantId: !!config.merchantId,
    });

    try {
      const timestamp = Date.now();
      const nonce = crypto.randomBytes(16).toString('hex');
      
      // Génération du token (implémentation simplifiée)
      const tokenData = {
        grant_type: 'client_credentials',
        client_id: config.apiKey,
        client_secret: config.apiSecret,
        scope: 'money_transfer',
      };

      logger.info(`[MobileMoneyService] Requesting OAuth token`, {
        provider,
        baseUrl: config.baseUrl,
        endpoint: '/oauth/token',
        grantType: tokenData.grant_type,
        clientIdPrefix: config.apiKey?.substring(0, 8) + '...',
      });

      const response = await axios.post(`${config.baseUrl}/oauth/token`, tokenData, {
        headers: {
          'Content-Type': 'application/json',
          'Authorization': `Basic ${Buffer.from(`${config.apiKey}:${config.apiSecret}`).toString('base64')}`,
        },
      });

      logger.info(`[MobileMoneyService] OAuth token received successfully`, {
        provider,
        hasAccessToken: !!response.data.access_token,
        expiresIn: response.data.expires_in,
        tokenType: response.data.token_type,
        accessTokenPrefix: response.data.access_token?.substring(0, 10) + '...',
      });

      return {
        accessToken: response.data.access_token,
        expiresIn: response.data.expires_in,
        tokenType: response.data.token_type,
      };
    } catch (error) {
      logger.error(`[MobileMoneyService] Authentication failed for ${provider}`, {
        provider,
        error: error.message,
        statusCode: error.response?.status,
        statusText: error.response?.statusText,
        responseData: error.response?.data,
        stack: error.stack,
      });
      throw new Error(`Authentication failed for ${provider}: ${error.message}`);
    }
  }

  // Récupérer le solde d'un compte
  async getBalance(provider, phoneNumber) {
    try {
      const auth = await this.authenticate(provider);
      const config = this.providers[provider];

      const response = await axios.get(`${config.baseUrl}/account/balance`, {
        headers: {
          'Authorization': `Bearer ${auth.accessToken}`,
          'Content-Type': 'application/json',
        },
        params: {
          msisdn: phoneNumber,
          merchantId: config.merchantId,
        },
      });

      return {
        balance: response.data.balance,
        currency: response.data.currency || 'XOF',
        lastUpdated: response.data.lastUpdated,
      };
    } catch (error) {
      logger.error(`Failed to get balance for ${provider}:`, error);
      throw new Error(`Failed to get balance for ${provider}`);
    }
  }

  // Récupérer les transactions récentes
  async getTransactions(provider, phoneNumber, limit = 50) {
    try {
      const auth = await this.authenticate(provider);
      const config = this.providers[provider];

      const response = await axios.get(`${config.baseUrl}/transactions`, {
        headers: {
          'Authorization': `Bearer ${auth.accessToken}`,
          'Content-Type': 'application/json',
        },
        params: {
          msisdn: phoneNumber,
          merchantId: config.merchantId,
          limit,
        },
      });

      return response.data.transactions.map(transaction => ({
        id: transaction.id,
        type: transaction.type, // 'credit', 'debit'
        amount: transaction.amount,
        currency: transaction.currency || 'XOF',
        date: new Date(transaction.date),
        description: transaction.description || transaction.narrative,
        reference: transaction.reference,
        status: transaction.status,
        counterparty: {
          name: transaction.counterparty?.name,
          msisdn: transaction.counterparty?.msisdn,
        },
      }));
    } catch (error) {
      logger.error(`Failed to get transactions for ${provider}:`, error);
      throw new Error(`Failed to get transactions for ${provider}`);
    }
  }

  // Envoyer de l'argent
  async sendMoney(provider, fromPhoneNumber, toPhoneNumber, amount, reference) {
    try {
      const auth = await this.authenticate(provider);
      const config = this.providers[provider];

      const payload = {
        amount: amount.toString(),
        currency: 'XOF',
        msisdn: toPhoneNumber,
        merchantId: config.merchantId,
        reference: reference || `FT_${Date.now()}`,
        description: 'FinTrace transfer',
      };

      const response = await axios.post(`${config.baseUrl}/money/transfer`, payload, {
        headers: {
          'Authorization': `Bearer ${auth.accessToken}`,
          'Content-Type': 'application/json',
        },
      });

      return {
        transactionId: response.data.transactionId,
        status: response.data.status,
        reference: response.data.reference,
        amount: response.data.amount,
        currency: response.data.currency,
        createdAt: new Date(response.data.createdAt),
      };
    } catch (error) {
      logger.error(`Failed to send money for ${provider}:`, error);
      throw new Error(`Failed to send money for ${provider}`);
    }
  }

  // Synchroniser les transactions pour un utilisateur
  async syncTransactions(userId, accountInfo) {
    logger.info(`[MobileMoneyService] syncTransactions() called`, {
      userId,
      accountInfo: {
        provider: accountInfo.provider,
        phoneNumber: accountInfo.phoneNumber ? accountInfo.phoneNumber.replace(/\d(?=\d{4})/g, '*') : null,
        accountId: accountInfo.accountId,
        lastSyncAt: accountInfo.lastSyncAt,
      },
    });

    try {
      const db = getDb();
      const { provider, phoneNumber, lastSyncAt } = accountInfo;

      logger.info(`[MobileMoneyService] Fetching transactions from API`, {
        provider,
        phoneNumber: phoneNumber.replace(/\d(?=\d{4})/g, '*'),
        lastSyncAt,
      });

      // Récupérer les transactions depuis l'API
      const transactions = await this.getTransactions(provider, phoneNumber);

      logger.info(`[MobileMoneyService] Transactions fetched from API`, {
        provider,
        totalTransactions: transactions.length,
        sampleTransaction: transactions.length > 0 ? {
          id: transactions[0].id,
          type: transactions[0].type,
          amount: transactions[0].amount,
          date: transactions[0].date,
        } : null,
      });

      // Filtrer les transactions depuis la dernière synchronisation
      const filteredTransactions = lastSyncAt 
        ? transactions.filter(tx => new Date(tx.date) > new Date(lastSyncAt))
        : transactions;

      logger.info(`[MobileMoneyService] Filtered transactions`, {
        totalTransactions: transactions.length,
        filteredTransactions: filteredTransactions.length,
        lastSyncAt,
      });

      // Sauvegarder les nouvelles transactions dans Firestore
      const batch = db.batch();
      
      for (const transaction of filteredTransactions) {
        const transactionRef = db.collection('transactions').doc();
        
        // Catégorisation automatique basée sur la description
        const category = this.categorizeTransaction(transaction.description);
        
        const transactionData = {
          userId,
          accountId: accountInfo.accountId,
          type: transaction.type === 'credit' ? 'income' : 'expense',
          amount: parseFloat(transaction.amount),
          currency: transaction.currency,
          category,
          title: transaction.description,
          description: transaction.description,
          date: new Date(transaction.date),
          createdAt: new Date(),
          updatedAt: new Date(),
          source: {
            type: 'mobile_money',
            provider,
            reference: transaction.reference,
            verified: true,
          },
          sync: {
            status: 'synced',
            lastSyncAt: new Date(),
            retryCount: 0,
          },
        };

        batch.set(transactionRef, transactionData);
      }

      logger.info(`[MobileMoneyService] Committing batch to Firestore`, {
        transactionsToCommit: filteredTransactions.length,
      });

      await batch.commit();

      logger.info(`[MobileMoneyService] Batch committed successfully`, {
        transactionsCommitted: filteredTransactions.length,
      });

      // Mettre à jour la date de dernière synchronisation
      logger.info(`[MobileMoneyService] Updating account sync metadata`, {
        accountId: accountInfo.accountId,
      });

      await db.collection('mobile_money_accounts').doc(accountInfo.accountId).update({
        'account.lastSyncAt': new Date(),
        'account.balance': await this.getLatestBalance(provider, phoneNumber),
        'stats.totalTransactions': await this.getTotalTransactionCount(userId, provider),
        'stats.lastTransactionAt': new Date(),
      });

      logger.info(`[MobileMoneyService] Sync completed successfully`, {
        userId,
        provider,
        syncedCount: filteredTransactions.length,
        lastSyncAt: new Date(),
      });

      return {
        syncedCount: filteredTransactions.length,
        lastSyncAt: new Date(),
        provider,
      };
    } catch (error) {
      logger.error(`[MobileMoneyService] Failed to sync transactions`, {
        userId,
        provider,
        phoneNumber: accountInfo.phoneNumber ? accountInfo.phoneNumber.replace(/\d(?=\d{4})/g, '*') : null,
        error: error.message,
        statusCode: error.response?.status,
        statusText: error.response?.statusText,
        responseData: error.response?.data,
        stack: error.stack,
      });
      throw error;
    }
  }

  // Catégorisation automatique des transactions
  categorizeTransaction(description) {
    const desc = description.toLowerCase();
    
    // Transport
    if (desc.includes('taxi') || desc.includes('bus') || desc.includes('transport') || 
        desc.includes('carburant') || desc.includes('station')) {
      return 'Transport';
    }
    
    // Nourriture
    if (desc.includes('restaurant') || desc.includes('marché') || desc.includes('supermarché') ||
        desc.includes('aliment') || desc.includes('nourriture') || desc.includes('course')) {
      return 'Nourriture';
    }
    
    // Shopping
    if (desc.includes('boutique') || desc.includes('magasin') || desc.includes('shopping') ||
        desc.includes('achat') || desc.includes('vêtement')) {
      return 'Shopping';
    }
    
    // Services
    if (desc.includes('facture') || desc.includes('abonnement') || desc.includes('service') ||
        desc.includes('internet') || desc.includes('électricité') || desc.includes('eau')) {
      return 'Services';
    }
    
    // Santé
    if (desc.includes('pharmacie') || desc.includes('médecin') || desc.includes('hôpital') ||
        desc.includes('santé') || desc.includes('clinique')) {
      return 'Santé';
    }
    
    // Divertissement
    if (desc.includes('cinéma') || desc.includes('concert') || desc.includes('spectacle') ||
        desc.includes('loisir') || desc.includes('divertissement')) {
      return 'Divertissement';
    }
    
    // Transferts
    if (desc.includes('transfert') || desc.includes('envoi') || desc.includes('réception') ||
        desc.includes('envoyé') || desc.includes('reçu')) {
      return 'Transfert';
    }
    
    // Par défaut
    return 'Autre';
  }

  // Obtenir le solde le plus récent
  async getLatestBalance(provider, phoneNumber) {
    try {
      const balanceInfo = await this.getBalance(provider, phoneNumber);
      return balanceInfo.balance;
    } catch (error) {
      logger.warn(`Failed to get latest balance for ${provider}:`, error);
      return 0;
    }
  }

  // Obtenir le nombre total de transactions
  async getTotalTransactionCount(userId, provider) {
    try {
      const db = getDb();
      const snapshot = await db.collection('transactions')
        .where('userId', '==', userId)
        .where('source.type', '==', 'mobile_money')
        .where('source.provider', '==', provider)
        .get();
      
      return snapshot.size;
    } catch (error) {
      logger.error(`Failed to get transaction count for ${provider}:`, error);
      return 0;
    }
  }

  // Valider un numéro de téléphone pour un provider spécifique
  validatePhoneNumber(provider, phoneNumber) {
    // Supprimer les espaces et caractères non numériques
    const cleanPhone = phoneNumber.replace(/\D/g, '');
    
    switch (provider) {
      case 'orange_money':
        // Numéros Orange CI: +225 07, 05, 01, 02
        return /^(225)?(07|05|01|02)\d{7}$/.test(cleanPhone);
      
      case 'mtn_money':
        // Numéros MTN CI: +225 04, 05, 06, 08
        return /^(225)?(04|05|06|08)\d{7}$/.test(cleanPhone);
      
      case 'moov_money':
        // Numéros Moov CI: +225 01, 04, 05, 07
        return /^(225)?(01|04|05|07)\d{7}$/.test(cleanPhone);
      
      default:
        return false;
    }
  }

  // Obtenir les informations du provider
  getProviderInfo(provider) {
    return this.providers[provider] || null;
  }

  // Tester la connexion avec un provider
  async testConnection(provider) {
    try {
      await this.authenticate(provider);
      return {
        success: true,
        provider,
        message: 'Connection successful',
      };
    } catch (error) {
      return {
        success: false,
        provider,
        message: error.message,
      };
    }
  }

  // Obtenir les statistiques pour un utilisateur
  async getUserStats(userId) {
    try {
      const db = getDb();
      const accountsSnapshot = await db.collection('mobile_money_accounts')
        .where('userId', '==', userId)
        .get();

      const stats = {
        totalAccounts: accountsSnapshot.size,
        providers: {},
        totalBalance: 0,
        totalTransactions: 0,
        lastSyncAt: null,
      };

      for (const doc of accountsSnapshot.docs) {
        const account = doc.data();
        const provider = account.provider;
        
        stats.providers[provider] = {
          balance: account.account.balance || 0,
          lastSyncAt: account.account.lastSyncAt,
          transactionCount: account.stats.totalTransactions || 0,
        };
        
        stats.totalBalance += account.account.balance || 0;
        stats.totalTransactions += account.stats.totalTransactions || 0;
        
        if (!stats.lastSyncAt || 
            new Date(account.account.lastSyncAt) > new Date(stats.lastSyncAt)) {
          stats.lastSyncAt = account.account.lastSyncAt;
        }
      }

      return stats;
    } catch (error) {
      logger.error('Failed to get user stats:', error);
      throw error;
    }
  }
}

module.exports = new MobileMoneyService();

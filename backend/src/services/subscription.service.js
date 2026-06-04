const { getDb } = require('../config/firebase');
const admin = require('firebase-admin');
const { AppError } = require('../middleware/errorHandler');
const logger = require('../utils/logger');

function toDate(val) {
  if (!val) return null;
  if (val instanceof Date) return val;
  if (typeof val === 'string') {
    const d = new Date(val);
    return Number.isNaN(d.getTime()) ? null : d;
  }
  if (val.toDate && typeof val.toDate === 'function') {
    const d = val.toDate();
    return Number.isNaN(d.getTime()) ? null : d;
  }
  if (typeof val === 'object' && typeof val._seconds === 'number') {
    const d = new Date(val._seconds * 1000);
    return Number.isNaN(d.getTime()) ? null : d;
  }
  return null;
}

class SubscriptionService {
  async getAllSubscriptions({ page = 1, limit = 20, status, tier, sortBy = 'createdAt', order = 'desc' }) {
    const db = getDb();
    page = Math.max(1, parseInt(page, 10) || 1);
    limit = Math.min(100, Math.max(1, parseInt(limit, 10) || 20));

    let query = db.collection('subscriptions');
    
    // Support pour les filtres multiples
    if (status) {
      if (status === 'active_trial') {
        // Filtre spécial pour "actif" OU "en essai"
        query = query.where('status', 'in', ['active', 'trial']);
      } else {
        query = query.where('status', '==', status);
      }
    }
    
    if (tier) query = query.where('tier', '==', tier);

    const snapshot = await query.get();
    let subscriptions = snapshot.docs.map(doc => ({ id: doc.id, ...doc.data() }));

    const dir = String(order).toLowerCase() === 'asc' ? 1 : -1;
    subscriptions.sort((a, b) => {
      const av = sortBy === 'createdAt' || sortBy === 'startDate' || sortBy === 'endDate'
        ? toDate(a[sortBy])
        : a[sortBy];
      const bv = sortBy === 'createdAt' || sortBy === 'startDate' || sortBy === 'endDate'
        ? toDate(b[sortBy])
        : b[sortBy];

      if (av == null && bv == null) return 0;
      if (av == null) return 1;
      if (bv == null) return -1;

      if (av instanceof Date && bv instanceof Date) return (av - bv) * dir;
      if (typeof av === 'number' && typeof bv === 'number') return (av - bv) * dir;
      return String(av).localeCompare(String(bv)) * dir;
    });

    const total = subscriptions.length;
    const offset = (page - 1) * limit;
    const paginated = subscriptions.slice(offset, offset + limit);

    const withUser = [];
    for (const sub of paginated) {
      let userName = 'Inconnu';
      if (sub.userId) {
        const userDoc = await db.collection('users').doc(sub.userId).get();
        if (userDoc.exists) userName = userDoc.data().fullName || userDoc.data().email;
      }
      withUser.push({ ...sub, userName });
    }

    return {
      subscriptions: withUser,
      pagination: { page, limit, total, totalPages: Math.ceil(total / limit) },
    };
  }

  async getSubscriptionById(id) {
    const db = getDb();
    const doc = await db.collection('subscriptions').doc(id).get();
    if (!doc.exists) throw new AppError('Abonnement introuvable', 404, 'SUBSCRIPTION_NOT_FOUND');
    return { id: doc.id, ...doc.data() };
  }

  async updateSubscription(id, updates) {
    const db = getDb();
    const ref = db.collection('subscriptions').doc(id);
    const doc = await ref.get();
    if (!doc.exists) throw new AppError('Abonnement introuvable', 404, 'SUBSCRIPTION_NOT_FOUND');

    const allowedFields = ['status', 'tier', 'autoRenew', 'endDate', 'price'];
    const sanitized = {};
    for (const key of allowedFields) {
      if (updates[key] !== undefined) {
        // Convertir les dates ISO en Timestamps
        if (key === 'endDate' && typeof updates[key] === 'string') {
          sanitized[key] = admin.firestore.Timestamp.fromDate(new Date(updates[key]));
        } else {
          sanitized[key] = updates[key];
        }
      }
    }
    sanitized.updatedAt = admin.firestore.Timestamp.now();

    await ref.update(sanitized);
    logger.info(`Subscription ${id} updated:`, sanitized);

    const updated = await ref.get();
    return { id, ...updated.data() };
  }

  async grantPremium(userId, { tier = 'premium', durationDays = 30 }) {
    const db = getDb();
    const now = admin.firestore.Timestamp.now();
    const endDate = new Date();
    endDate.setDate(endDate.getDate() + durationDays);
    const endDateTimestamp = admin.firestore.Timestamp.fromDate(endDate);

    const subscription = {
      userId,
      tier,
      status: 'active',
      startDate: now,
      endDate: endDateTimestamp,
      trialEndDate: null,
      price: 0,
      currency: 'XOF',
      paymentMethod: 'admin_grant',
      autoRenew: false,
      features: {
        aiAnalytics: true,
        advancedReports: true,
        unlimitedExport: true,
        prioritySupport: true,
        partnerOffers: true,
        customCategories: true,
        multiCurrency: true,
      },
      grantedByAdmin: true,
      createdAt: now,
      updatedAt: now,
    };

    const docRef = await db.collection('subscriptions').add(subscription);

    // Update user subscription field
    await db.collection('users').doc(userId).update({
      subscription: tier,
      updatedAt: now,
    });

    logger.info(`Premium granted to user ${userId} for ${durationDays} days`);
    return { id: docRef.id, ...subscription };
  }

  async revokeSubscription(userId) {
    const db = getDb();
    const snapshot = await db.collection('subscriptions')
      .where('userId', '==', userId)
      .where('status', 'in', ['active', 'trial'])
      .get();

    const batch = db.batch();
    const now = admin.firestore.Timestamp.now();

    snapshot.docs.forEach(doc => {
      batch.update(doc.ref, {
        status: 'cancelled',
        autoRenew: false,
        endDate: now,
        updatedAt: now,
        revokedByAdmin: true,
      });
    });

    await batch.commit();

    await db.collection('users').doc(userId).update({
      subscription: 'free',
      updatedAt: now,
    });

    logger.info(`Subscription revoked for user ${userId}`);
    return { message: 'Abonnement révoqué' };
  }

  async getSubscriptionStats() {
    const db = getDb();
    const snapshot = await db.collection('subscriptions').get();

    const stats = { 
      total: 0, 
      active: 0, 
      trial: 0, 
      cancelled: 0, 
      expired: 0, 
      revenue: 0,
      premiumActive: 0,
      basicActive: 0
    };
    const tierCounts = {};
    const PREMIUM_PRICE = 3000; // Prix fixe de l'abonnement Premium en FCFA

    snapshot.docs.forEach(doc => {
      const data = doc.data();
      stats.total++;
      stats[data.status] = (stats[data.status] || 0) + 1;
      tierCounts[data.tier] = (tierCounts[data.tier] || 0) + 1;
      
      // Compter séparément les Premium et Basic actifs
      if (data.status === 'active') {
        if (data.tier === 'Premium' || data.tier === 'premium') {
          stats.premiumActive++;
        } else if (data.tier === 'Basic' || data.tier === 'basic') {
          stats.basicActive++;
        }
      }
    });

    // Calculer le revenu total: nombre d'abonnements Premium actifs × 3000 F
    stats.revenue = stats.premiumActive * PREMIUM_PRICE;

    return { ...stats, tierBreakdown: tierCounts };
  }
}

module.exports = new SubscriptionService();

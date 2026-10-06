const { getDb } = require('../config/firebase');
const logger = require('../utils/logger');
const transactionService = require('./transaction.service');
const subscriptionService = require('./subscription.service');

const ADMIN_ROLES = new Set(['admin', 'superadmin', 'super_admin']);

function isRegularUser(data) {
  return !ADMIN_ROLES.has(String(data.role || 'user').toLowerCase());
}

function isActiveUser(data) {
  return data.isActive !== false
    && !['suspended', 'inactive', 'deleted'].includes(String(data.status || '').toLowerCase());
}

function number(value) {
  return Number(value) || 0;
}

function toDate(val) {
  if (!val) return null;
  if (val instanceof Date) return val;
  if (typeof val === 'string') {
    const d = new Date(val);
    return Number.isNaN(d.getTime()) ? null : d;
  }
  if (val.toDate && typeof val.toDate === 'function') {
    // Firestore Timestamp
    const d = val.toDate();
    return Number.isNaN(d.getTime()) ? null : d;
  }
  if (typeof val === 'object' && typeof val._seconds === 'number') {
    const d = new Date(val._seconds * 1000);
    return Number.isNaN(d.getTime()) ? null : d;
  }
  return null;
}

function toDateKey(val) {
  const d = toDate(val);
  if (!d) return null;
  return d.toISOString().split('T')[0];
}

class AnalyticsService {
  async getDashboardStats() {
    const db = getDb();
    const now = new Date();
    const firstDayOfMonth = new Date(now.getFullYear(), now.getMonth(), 1);

    const [usersSnap, subscriptionStats, txStats, partnersSnap, applicationsSnap, ticketsSnap, esgScoresSnap] = await Promise.all([
      db.collection('users').get(),
      subscriptionService.getSubscriptionStats(),
      transactionService.getTransactionStats({}),
      db.collection('partners').get(),
      db.collection('partner_applications').get(),
      db.collection('support_tickets').get(),
      db.collection('esg_scores').get(),
    ]);

    const regularUsers = usersSnap.docs.map((doc) => doc.data()).filter(isRegularUser);
    const totalUsers = regularUsers.length;
    const activeUsers = regularUsers.filter(isActiveUser).length;
    const suspendedUsers = totalUsers - activeUsers;
    const newUsersThisMonth = regularUsers.filter((data) => {
      const createdAt = toDate(data.createdAt);
      return createdAt && createdAt >= firstDayOfMonth;
    }).length;

    const premiumUsers = number(subscriptionStats.premiumActive);
    const trialUsers = number(subscriptionStats.trial);
    const activeSubs = number(subscriptionStats.active);
    const estimatedRecurringRevenue = number(subscriptionStats.revenue);

    const todayKey = now.toISOString().split('T')[0];
    const daily = txStats.dailyVolume?.[todayKey] || {};
    const transactions = {
      total: number(txStats.totalTransactions),
      today: number(daily.count),
      totalVolume: number(txStats.netFlow),
      totalIncome: number(txStats.totalIncome),
      totalExpense: number(txStats.totalExpense),
      totalTransfers: number(txStats.totalTransfers),
      categoryBreakdown: txStats.categoryBreakdown || {},
      averagePerUser: totalUsers > 0 ? Math.round(number(txStats.totalTransactions) / totalUsers) : 0,
    };

    const partners = partnersSnap.docs.map((doc) => doc.data());
    const activePartners = partners.filter((partner) => partner.status === 'active').length;
    const partnerRevenue = partners.reduce((sum, partner) => sum + number(partner.totalRevenue), 0);

    const tickets = ticketsSnap.docs.map((doc) => doc.data());
    const ticketsByStatus = {};
    const ticketsByPriority = {};
    let responseHours = 0;
    let responses = 0;
    let ratingTotal = 0;
    let ratings = 0;
    for (const ticket of tickets) {
      const status = ticket.status || 'unknown';
      const priority = ticket.priority || 'medium';
      ticketsByStatus[status] = (ticketsByStatus[status] || 0) + 1;
      ticketsByPriority[priority] = (ticketsByPriority[priority] || 0) + 1;
      const created = toDate(ticket.createdAt);
      const firstResponse = toDate(ticket.firstResponseAt);
      if (created && firstResponse) {
        responseHours += Math.max(0, (firstResponse - created) / 3600000);
        responses += 1;
      }
      if (Number.isFinite(Number(ticket.customerRating))) {
        ratingTotal += Number(ticket.customerRating);
        ratings += 1;
      }
    }

    const scores = esgScoresSnap.docs.map((doc) => doc.data());
    const average = (field) => scores.length
      ? scores.reduce((sum, score) => sum + number(score[field]), 0) / scores.length
      : 0;

    return {
      users: {
        total: totalUsers,
        active: activeUsers,
        suspended: suspendedUsers,
        newThisMonth: newUsersThisMonth,
        premium: premiumUsers,
        trial: trialUsers,
        conversionRate: totalUsers > 0 ? (premiumUsers / totalUsers) * 100 : 0,
        retentionRate: totalUsers > 0 ? (activeUsers / totalUsers) * 100 : 0,
      },
      subscriptions: {
        active: activeSubs,
        premium: premiumUsers,
        trial: trialUsers,
        revenue: estimatedRecurringRevenue,
        revenueKind: 'estimated_recurring_revenue',
      },
      transactions,
      esg: {
        totalUsers: scores.length,
        averageScore: average('overallScore'),
        averageEnvironmentalScore: average('environmentalScore'),
        averageSocialScore: average('socialScore'),
        averageGovernanceScore: average('governanceScore'),
        totalCarbonOffset: scores.reduce((sum, score) => sum + number(score.totalCarbonFootprint), 0),
        usersByGrade: scores.reduce((result, score) => {
          const grade = score.grade || 'unknown';
          result[grade] = (result[grade] || 0) + 1;
          return result;
        }, {}),
      },
      partners: {
        total: partners.length,
        active: activePartners,
        newThisMonth: partners.filter((partner) => {
          const createdAt = toDate(partner.createdAt);
          return createdAt && createdAt >= firstDayOfMonth;
        }).length,
        revenue: partnerRevenue,
        conversionRate: applicationsSnap.size > 0 ? (partners.length / applicationsSnap.size) * 100 : 0,
      },
      support: {
        total: tickets.length,
        ticketsByStatus,
        ticketsByPriority,
        resolutionRate: tickets.length > 0 ? ((ticketsByStatus.resolved || 0) / tickets.length) * 100 : 0,
        averageResponseTime: responses > 0 ? responseHours / responses : 0,
        customerSatisfaction: ratings > 0 ? (ratingTotal / ratings) * 20 : 0,
      },
      generatedAt: now.toISOString(),
    };
  }

  async getTimeSeries({ metric = 'users', days = 30 }) {
    const normalizedDays = Math.min(90, Math.max(1, parseInt(days, 10) || 30));
    const allowedMetrics = new Set(['users', 'transactions', 'esg_score']);
    if (!allowedMetrics.has(metric)) throw new Error('Métrique analytics non supportée');

    const end = new Date();
    const start = new Date(end);
    start.setUTCHours(0, 0, 0, 0);
    start.setUTCDate(start.getUTCDate() - normalizedDays + 1);
    const values = {};
    for (let index = 0; index < normalizedDays; index += 1) {
      const day = new Date(start);
      day.setUTCDate(start.getUTCDate() + index);
      values[day.toISOString().split('T')[0]] = [];
    }

    const db = getDb();
    if (metric === 'users') {
      const users = await db.collection('users').get();
      users.docs.map((doc) => doc.data()).filter(isRegularUser).forEach((user) => {
        const key = toDateKey(user.createdAt);
        if (key in values) values[key].push(1);
      });
    } else if (metric === 'transactions') {
      const transactions = await db.collection('transactions').where('date', '>=', start).get();
      transactions.docs.forEach((doc) => {
        const key = toDateKey(doc.data().date || doc.data().createdAt);
        if (key in values) values[key].push(1);
      });
    } else if (metric === 'esg_score') {
      const scores = await db.collection('esg_scores').where('lastCalculated', '>=', start).get();
      scores.docs.forEach((doc) => {
        const score = doc.data();
        const key = toDateKey(score.lastCalculated);
        if (key in values) values[key].push(number(score.overallScore));
      });
    }

    return Object.entries(values).map(([date, items]) => ({
      date,
      value: metric === 'esg_score'
        ? (items.length ? items.reduce((sum, item) => sum + item, 0) / items.length : 0)
        : items.length,
    }));
  }

  async getUserGrowth({ period = '30d' }) {
    const db = getDb();
    const usersSnap = await db.collection('users').get();
    const users = usersSnap.docs.map(d => d.data());

    const days = parseInt(period) || 30;
    const startDate = new Date();
    startDate.setDate(startDate.getDate() - days);

    const dailyGrowth = {};
    for (let i = 0; i <= days; i++) {
      const date = new Date(startDate);
      date.setDate(date.getDate() + i);
      const key = date.toISOString().split('T')[0];
      dailyGrowth[key] = 0;
    }

    users.forEach(u => {
      const day = toDateKey(u.createdAt);
      if (day && dailyGrowth[day] !== undefined) dailyGrowth[day]++;
    });

    return Object.entries(dailyGrowth).map(([date, count]) => ({ date, count }));
  }

  async getRevenueReport({ period = '30d' }) {
    const subscriptionStats = await subscriptionService.getSubscriptionStats();
    // No payment provider is active yet. Do not invent a revenue curve from
    // subscriptions: it would look like settled money to an administrator.
    const estimatedRecurringRevenue = number(subscriptionStats.revenue);
    return {
      totalRevenue: estimatedRecurringRevenue,
      estimatedRecurringRevenue,
      revenueKind: 'estimated_recurring_revenue',
      dailyRevenue: [],
    };
  }

  async getSystemHealth() {
    const db = getDb();
    const now = new Date();

    // Check Firestore connectivity
    let firestoreStatus = 'ok';
    try {
      await db.collection('_health_check').doc('ping').set({ timestamp: now.toISOString() });
      await db.collection('_health_check').doc('ping').delete();
    } catch {
      firestoreStatus = 'error';
    }

    return {
      status: firestoreStatus === 'ok' ? 'healthy' : 'degraded',
      timestamp: now.toISOString(),
      services: {
        firestore: firestoreStatus,
        api: 'ok',
      },
      uptime: process.uptime(),
      memory: process.memoryUsage(),
    };
  }
}

module.exports = new AnalyticsService();

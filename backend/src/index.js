require('dotenv').config();
const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const morgan = require('morgan');
const { initializeFirebase } = require('./config/firebase');
const { errorHandler, notFoundHandler } = require('./middleware/errorHandler');
const { apiLimiter } = require('./middleware/rateLimiter');
const logger = require('./utils/logger');
const cache = require('./utils/cache');

// Routes
const authRoutes = require('./routes/auth.routes');
const adminRoutes = require('./routes/admin.routes');
const usersRoutes = require('./routes/users.routes');
const transactionsRoutes = require('./routes/transactions.routes');
const budgetsRoutes = require('./routes/budgets.routes');
const savingsGoalsRoutes = require('./routes/savings-goals.routes');
const subscriptionsRoutes = require('./routes/subscriptions.routes');
const analyticsRoutes = require('./routes/analyticsRoutes');
const esgRoutes = require('./routes/esgRoutes');
const countersRoutes = require('./routes/counters.routes');
const trackingRoutes = require('./routes/tracking.routes');
const accountsRoutes = require('./routes/accounts.routes');
const businessesRoutes = require('./routes/businesses.routes');
const performanceRoutes = require('./routes/performance.routes');
const reportsRoutes = require('./routes/reports.routes');
const verificationRoutes = require('./routes/verification.routes');
const mobileMoneyVerificationRoutes = require('./routes/mobileMoneyVerification.routes');
const uniquenessRoutes = require('./routes/uniqueness.routes');
const sessionRoutes = require('./routes/session.routes');
const completeVerificationRoutes = require('./routes/complete-verification.routes');
  const aiRoutes = require('./routes/ai.routes');
  const recurringTransactionRoutes = require('./routes/recurring-transactions.routes');
  const transactionRuleRoutes = require('./routes/transaction-rules.routes');
const paymentsRoutes = require('./routes/payments.routes');
const notificationsRoutes = require('./routes/notifications.routes');
const readinessController = require('./controllers/readiness.controller');

const app = express();
const PORT = process.env.PORT || 3000;

// Les JWT historiques ne doivent jamais être signés avec une valeur par défaut
// en production. Firebase ID tokens restent vérifiés par Firebase Admin.
if (process.env.NODE_ENV === 'production' && !process.env.JWT_SECRET) {
  throw new Error('JWT_SECRET must be configured in production');
}

// Trust proxy for Render/Cloudflare (trust 1 proxy hop)
app.set('trust proxy', 1);

// Initialize Firebase Admin SDK
initializeFirebase();

// Security middleware
app.use(helmet());
// CORS Configuration - Allow all origins in development
const corsOptions = {
  origin: function (origin, callback) {
    // Allow requests with no origin (mobile apps, curl, etc.)
    if (!origin) return callback(null, true);
    
    const allowedOrigins = process.env.CORS_ORIGIN?.split(',') || [
      'http://localhost:5173',
      'http://localhost:5174',
      'http://localhost:3000',
      'https://fintrace-admin.onrender.com',
      'https://fintrace-green-pro.web.app',
      'https://fintrace-green-pro.firebaseapp.com',
    ];
    
    if (allowedOrigins.indexOf(origin) !== -1 || process.env.NODE_ENV === 'development') {
      callback(null, true);
    } else {
      callback(new Error('Not allowed by CORS'));
    }
  },
  credentials: true,
  methods: ['GET', 'POST', 'PUT', 'DELETE', 'PATCH', 'OPTIONS'],
  allowedHeaders: ['Content-Type', 'Authorization', 'X-Requested-With', 'Idempotency-Key'],
  preflightContinue: false,
  optionsSuccessStatus: 204,
};

app.use(cors(corsOptions));

// Handle preflight requests explicitly
app.options('*', cors(corsOptions));

// Body parsing
app.use(express.json({ limit: '10mb' }));
app.use(express.urlencoded({ extended: true }));

// Logging
app.use(morgan('combined', {
  stream: { write: (message) => logger.http(message.trim()) },
}));

// Rate limiting
app.use('/api/', apiLimiter);

// Health check - Route principale pour Render
app.get('/', (req, res) => {
  res.redirect('/api/health');
});

app.get('/api/health', (req, res) => {
  res.json({
    status: 'ok',
    service: 'FinTrace API',
    version: '1.0.0',
    timestamp: new Date().toISOString(),
    environment: process.env.NODE_ENV || 'development',
  });
});

// Readiness is separate from liveness and verifies the configured Firestore
// backend before Docker/Compose routes traffic to this service.
app.get('/api/ready', readinessController.checkReadiness);

// API Routes
app.use('/api/auth', authRoutes);
app.use('/api/admin', adminRoutes);
app.use('/api/users', usersRoutes);
app.use('/api/transactions', transactionsRoutes);
app.use('/api/budgets', budgetsRoutes);
app.use('/api/savings-goals', savingsGoalsRoutes);
app.use('/api/subscriptions', subscriptionsRoutes);
app.use('/api/analytics', analyticsRoutes);
app.use('/api/esg', esgRoutes);
app.use('/api/counters', countersRoutes);
app.use('/api/tracking', trackingRoutes);
app.use('/api/accounts', accountsRoutes);
app.use('/api/businesses', businessesRoutes);
app.use('/api/performance', performanceRoutes);
app.use('/api/reports', reportsRoutes);
app.use('/api/verification', verificationRoutes);
app.use('/api/verification', completeVerificationRoutes);
app.use('/api/mobile-money-verification', mobileMoneyVerificationRoutes);
app.use('/api/uniqueness', uniquenessRoutes);
app.use('/api/sessions', sessionRoutes);
  app.use('/api/ai', aiRoutes);
  app.use('/api/recurring-transactions', recurringTransactionRoutes);
  app.use('/api/transaction-rules', transactionRuleRoutes);
app.use('/api/payments', paymentsRoutes);
app.use('/api/notifications', notificationsRoutes);

// Error handling
app.use(notFoundHandler);
app.use(errorHandler);

// Start server
app.listen(PORT, '0.0.0.0', () => {
  // Vider le cache au démarrage pour éviter les données obsolètes
  cache.clear();
  logger.info('🧹 Cache vidé au démarrage');

  logger.info(`🚀 FinTrace API running on port ${PORT}`);
  logger.info(`📍 Environment: ${process.env.NODE_ENV || 'development'}`);
  logger.info(`🔗 Health check: http://0.0.0.0:${PORT}/api/health`);
});

module.exports = app;

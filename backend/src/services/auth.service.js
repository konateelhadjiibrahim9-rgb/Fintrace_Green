const jwt = require('jsonwebtoken');
const { getDb, getAuth } = require('../config/firebase');
const { AppError } = require('../middleware/errorHandler');
const logger = require('../utils/logger');
const cache = require('../utils/cache');
const UniquenessService = require('./uniqueness.service');
const SessionService = require('./session.service');

let uniquenessService = null;
let sessionService = null;

function getUniquenessService() {
  if (!uniquenessService) {
    uniquenessService = new UniquenessService();
  }
  return uniquenessService;
}

function getSessionService() {
  if (!sessionService) {
    sessionService = new SessionService();
  }
  return sessionService;
}

class AuthService {
  // Register a new user via Firebase Auth + Firestore profile
  async registerUser({ email, password, fullName, phoneNumber }) {
    const auth = getAuth();
    const db = getDb();

    try {
      // Vérifier l'unicité de l'email
      const emailTaken = await getUniquenessService().isEmailTaken(email);
      if (emailTaken) {
        throw new AppError('Cet email est déjà utilisé', 409, 'EMAIL_EXISTS');
      }

      // Vérifier l'unicité du téléphone si fourni
      if (phoneNumber) {
        const phoneTaken = await getUniquenessService().isPhoneTaken(phoneNumber);
        if (phoneTaken) {
          throw new AppError('Ce numéro de téléphone est déjà utilisé', 409, 'PHONE_EXISTS');
        }
      }

      const userRecord = await auth.createUser({
        email,
        password,
        displayName: fullName,
        phoneNumber: phoneNumber || undefined,
      });

      const now = new Date().toISOString();
      const userProfile = {
        uid: userRecord.uid,
        email,
        fullName,
        phoneNumber: phoneNumber || null,
        profileImage: null,
        role: 'user',
        status: 'active',
        subscription: 'free',
        // Champs de vérification
        emailVerified: false,
        phoneVerified: false,
        verificationStatus: 'pending', // pending, verified
        createdAt: now,
        updatedAt: now,
        lastLoginAt: now,
        metadata: {
          platform: 'mobile',
          registrationSource: 'app',
        },
      };

      await db.collection('users').doc(userRecord.uid).set(userProfile);

      // Enregistrer l'email et le téléphone dans les collections d'unicité
      await getUniquenessService().registerEmail(email, userRecord.uid);
      if (phoneNumber) {
        await getUniquenessService().registerPhone(phoneNumber, userRecord.uid);
      }

      const token = this._generateToken(userRecord.uid, email, 'user');

      logger.info(`New user registered: ${email} (${userRecord.uid})`);
      return { user: userProfile, token };
    } catch (error) {
      if (error.code === 'auth/email-already-exists') {
        throw new AppError('Cet email est déjà utilisé', 409, 'EMAIL_EXISTS');
      }
      throw new AppError('Erreur lors de l\'inscription', 500, 'REGISTRATION_ERROR');
    }
  }

  // Login user via Firebase Auth (for testing only - mobile apps use Firebase Auth client SDK)
  async loginUser({ email, password, deviceInfo }) {
    const auth = getAuth();
    const db = getDb();

    try {
      // Vérifier que l'utilisateur existe dans Firebase Auth
      let userRecord;
      try {
        userRecord = await auth.getUserByEmail(email);
      } catch (authError) {
        throw new AppError('Email ou mot de passe incorrect', 401, 'INVALID_CREDENTIALS');
      }

      const uid = userRecord.uid;

      // Récupérer les données utilisateur depuis Firestore
      const userDoc = await db.collection('users').doc(uid).get();
      
      if (!userDoc.exists) {
        throw new AppError('Utilisateur introuvable', 404, 'USER_NOT_FOUND');
      }

      const userData = userDoc.data();

      if (userData.status === 'suspended') {
        throw new AppError('Compte suspendu. Contactez le support.', 403, 'ACCOUNT_SUSPENDED');
      }

      // Update last login
      await userDoc.ref.update({
        lastLoginAt: new Date().toISOString(),
      });

      const token = this._generateToken(uid, email, userData.role || 'user');

      // Créer une nouvelle session
      const defaultDeviceInfo = {
        platform: 'web',
        deviceType: 'desktop',
        deviceName: 'Web Browser',
        os: 'unknown',
        appVersion: '1.0.0',
      };
      await getSessionService().createSession(uid, deviceInfo || defaultDeviceInfo, token);

      return { user: { ...userData, uid }, token };
    } catch (error) {
      if (error instanceof AppError) throw error;
      logger.error('Login error:', error.message);
      throw new AppError('Email ou mot de passe incorrect', 401, 'INVALID_CREDENTIALS');
    }
  }

  // Admin login with Firebase Auth + Firestore metadata
  async loginAdmin({ email, password }) {
    const auth = getAuth();
    const db = getDb();

    try {
      // Vérifier que l'utilisateur existe dans Firebase Auth
      let userRecord;
      try {
        userRecord = await auth.getUserByEmail(email);
      } catch (authError) {
        throw new AppError('Email ou mot de passe incorrect', 401, 'INVALID_CREDENTIALS');
      }

      const uid = userRecord.uid;

      // Récupérer les données admin depuis Firestore
      let adminDoc = await db.collection('users').doc(uid).get();
      
      if (!adminDoc.exists) {
        // Chercher dans admin_users
        adminDoc = await db.collection('admin_users').doc(uid).get();
      }

      if (!adminDoc.exists) {
        throw new AppError('Admin introuvable', 404, 'ADMIN_NOT_FOUND');
      }

      const adminData = adminDoc.data();

      // Vérifier que c'est bien un admin
      const isAdminRole = ['admin', 'superadmin', 'super_admin'].includes(adminData.role);
      if (!isAdminRole) {
        throw new AppError('Accès non autorisé - rôle admin requis', 403, 'NOT_ADMIN');
      }

      if (adminData.status === 'suspended') {
        throw new AppError('Compte suspendu. Contactez le support.', 403, 'ACCOUNT_SUSPENDED');
      }

      // Update last login
      await adminDoc.ref.update({
        lastLoginAt: new Date().toISOString(),
        loginCount: (adminData.loginCount || 0) + 1,
      });

      const token = this._generateToken(uid, email, adminData.role || 'admin');

      return { admin: { ...adminData, uid }, token };
    } catch (error) {
      if (error instanceof AppError) throw error;
      logger.error('Admin login error:', error.message);
      throw new AppError('Email ou mot de passe incorrect', 401, 'INVALID_CREDENTIALS');
    }
  }

  // Get current user profile
  async getUserProfile(uid, email) {
    const db = getDb();
    logger.info(`[getUserProfile] Recherche user avec UID: ${uid}, email: ${email}`);

    let userDoc = await db.collection('users').doc(uid).get();

    if (!userDoc.exists) {
      logger.warn(`[getUserProfile] Document users/${uid} introuvable. Recherche dans admin_users...`);

      // Chercher dans admin_users par UID
      let adminDoc = await db.collection('admin_users').doc(uid).get();

      // Si pas trouvé par UID, chercher par email
      if (!adminDoc.exists && email) {
        logger.info(`[getUserProfile] Recherche admin par email: ${email}`);
        const adminQuery = await db.collection('admin_users')
          .where('email', '==', email)
          .limit(1)
          .get();
        if (!adminQuery.empty) {
          adminDoc = adminQuery.docs[0];
          logger.info(`[getUserProfile] Admin trouvé par email avec ID doc: ${adminDoc.id}`);
        }
      }

      if (adminDoc && adminDoc.exists) {
        const adminData = adminDoc.data();
        logger.info(`[getUserProfile] Admin trouvé. Création automatique dans users avec UID ${uid}...`);

        // Créer automatiquement le document dans users avec le bon UID
        const userData = {
          uid: uid,
          email: adminData.email || email,
          displayName: adminData.fullName || 'Administrateur',
          role: adminData.role || 'superadmin',
          isAdmin: true,
          isActive: true,
          status: 'active', // Champ requis pour les requêtes analytics
          subscription: 'premium',
          subscriptionStatus: 'active',
          createdAt: new Date().toISOString(),
          stats: { totalTransactions: 0, lastActivity: null }
        };
        await db.collection('users').doc(uid).set(userData);
        logger.info(`[getUserProfile] Document users/${uid} créé automatiquement.`);

        // Vider le cache des statistiques pour forcer le recalcul
        cache.delete(cache.generateKey('dashboard_stats', {}));
        logger.info(`[getUserProfile] Cache dashboard_stats vidé.`);

        return { uid, ...userData };
      }

      logger.error(`[getUserProfile] UID ${uid} / email ${email} introuvable dans users ET admin_users`);
      throw new AppError('Utilisateur introuvable', 404, 'USER_NOT_FOUND');
    }

    logger.info(`[getUserProfile] Document users/${uid} trouvé.`);
    return { uid, ...userDoc.data() };
  }

  _getJwtSecret() {
    const secret = process.env.JWT_SECRET || 'fintrace-dev-secret-key-change-in-production-2026';
    if (!process.env.JWT_SECRET) {
      logger.warn('⚠️  JWT_SECRET not set, using default dev key. Set it in .env for production!');
    }
    return secret;
  }

  _generateToken(uid, email, role) {
    return jwt.sign(
      { uid, email, role },
      this._getJwtSecret(),
      { expiresIn: process.env.JWT_EXPIRES_IN || '7d' }
    );
  }

  _generateAdminToken(uid, email, role) {
    return jwt.sign(
      { uid, email, role },
      this._getJwtSecret(),
      { expiresIn: process.env.JWT_ADMIN_EXPIRES_IN || '24h' }
    );
  }
}

module.exports = new AuthService();

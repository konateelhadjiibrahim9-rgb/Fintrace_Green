const bcrypt = require('bcryptjs');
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

  // Login user via Firestore (for testing and admin panel)
  async loginUser({ email, password, deviceInfo }) {
    const auth = getAuth();
    const db = getDb();

    try {
      // Chercher l'utilisateur dans Firestore
      const userQuery = await db.collection('users')
        .where('email', '==', email)
        .where('isActive', '==', true)
        .limit(1)
        .get();

      if (userQuery.empty) {
        throw new AppError('Email ou mot de passe incorrect', 401, 'INVALID_CREDENTIALS');
      }

      const userDoc = userQuery.docs[0];
      const userData = userDoc.data();
      
      // Vérifier le mot de passe
      const passwordField = userData.password || userData.passwordHash;
      if (passwordField) {
        const isPasswordValid = await bcrypt.compare(password, passwordField);
        if (!isPasswordValid) {
          throw new AppError('Email ou mot de passe incorrect', 401, 'INVALID_CREDENTIALS');
        }
      }

      if (userData.status === 'suspended') {
        throw new AppError('Compte suspendu. Contactez le support.', 403, 'ACCOUNT_SUSPENDED');
      }

      // Update last login
      await userDoc.ref.update({
        lastLoginAt: new Date().toISOString(),
      });

      const token = this._generateToken(userDoc.id, email, userData.role || 'user');

      // Créer une nouvelle session
      const defaultDeviceInfo = {
        platform: 'web',
        deviceType: 'desktop',
        deviceName: 'Web Browser',
        os: 'unknown',
        appVersion: '1.0.0',
      };
      await getSessionService().createSession(userDoc.id, deviceInfo || defaultDeviceInfo, token);

      return { user: { ...userData, uid: userDoc.id }, token };
    } catch (error) {
      if (error instanceof AppError) throw error;
      logger.error('Login error:', error.message);
      throw new AppError('Email ou mot de passe incorrect', 401, 'INVALID_CREDENTIALS');
    }
  }

  // Admin login with email + password stored in Firestore
  async loginAdmin({ email, password }) {
    console.error('[loginAdmin] FUNCTION CALLED with email:', email);
    const db = getDb();
    console.error('[loginAdmin] Got DB instance');

    try {
      console.error('[loginAdmin] Starting Firestore query...');
      // Chercher d'abord dans admins collection
      let adminQuery = await db.collection('admins')
        .where('email', '==', email)
        .where('status', '==', 'active')
        .limit(1)
        .get();
      
      console.error('[loginAdmin] Query result - empty:', adminQuery.empty, 'size:', adminQuery.size);

      // Si pas trouvé dans admins, chercher dans admin_users
      if (adminQuery.empty) {
        adminQuery = await db.collection('admin_users')
          .where('email', '==', email)
          .where('isActive', '==', true)
          .limit(1)
          .get();
      }

      // Si pas trouvé dans admin_users, chercher dans users par email uniquement
      if (adminQuery.empty) {
        const userQuery = await db.collection('users')
          .where('email', '==', email)
          .limit(1)
          .get();
        
        // Vérifier si l'utilisateur a un rôle admin/superadmin et est actif
        if (!userQuery.empty) {
          const userData = userQuery.docs[0].data();
          const isAdminRole = ['admin', 'superadmin', 'super_admin'].includes(userData.role);
          const isActive = userData.status === 'active';
          
          if (isAdminRole && isActive) {
            adminQuery = userQuery;
            console.error('[loginAdmin] Found admin user in users collection with role:', userData.role);
          } else {
            console.error('[loginAdmin] User found but not admin or not active. Role:', userData.role, 'Status:', userData.status);
          }
        }
      }

      if (adminQuery.empty) {
        throw new AppError('Identifiants admin invalides', 401, 'INVALID_ADMIN_CREDENTIALS');
      }

      const adminDoc = adminQuery.docs[0];
      const adminData = adminDoc.data();

      // FORCE CONSOLE LOGS FOR RENDER DEBUG
      console.error('[loginAdmin] ========== ADMIN LOGIN DEBUG ==========');
      console.error('[loginAdmin] Admin found:', adminDoc.ref.path, 'ID:', adminDoc.id);
      console.error('[loginAdmin] Email:', email);
      console.error('[loginAdmin] adminData keys:', Object.keys(adminData));

      // Vérifier le mot de passe avec le bon champ (préférer passwordHash)
      const passwordField = adminData.passwordHash || adminData.password;
      console.error('[loginAdmin] Has passwordHash:', !!adminData.passwordHash, 'Has password:', !!adminData.password);
      console.error('[loginAdmin] passwordHash value:', adminData.passwordHash ? adminData.passwordHash.substring(0, 20) + '...' : 'NONE');
      
      if (!passwordField) {
        logger.error(`[loginAdmin] No password field found for admin ${email}`);
        throw new AppError('Configuration admin invalide', 500, 'ADMIN_NO_PASSWORD');
      }
      
      logger.info(`[loginAdmin] Password field type: ${typeof passwordField}, length: ${passwordField.length}`);
      logger.info(`[loginAdmin] Password field starts with: ${passwordField.substring(0, 30)}`);
      
      let isPasswordValid;
      try {
        isPasswordValid = await bcrypt.compare(password, passwordField);
        console.error('[loginAdmin] Bcrypt result:', isPasswordValid);
      } catch (bcryptError) {
        logger.error(`[loginAdmin] Bcrypt error: ${bcryptError.message}`);
        throw new AppError('Erreur de validation du mot de passe', 500, 'BCRYPT_ERROR');
      }
      
      console.error('[loginAdmin] Password validation result:', isPasswordValid);
      if (!isPasswordValid) {
        console.error('[loginAdmin] Invalid password for', email);
        // Log failed attempt
        await db.collection('admin_audit_logs').add({
          action: 'LOGIN_FAILED',
          adminId: adminDoc.id,
          email,
          ip: null,
          timestamp: new Date().toISOString(),
        });
        throw new AppError('Identifiants admin invalides', 401, 'INVALID_ADMIN_CREDENTIALS');
      }

      logger.info(`[loginAdmin] Password valid, updating last login...`);
      
      // Update last login
      try {
        await adminDoc.ref.update({
          lastLoginAt: new Date().toISOString(),
          loginCount: (adminData.loginCount || 0) + 1,
        });
        logger.info(`[loginAdmin] Last login updated`);
      } catch (updateError) {
        logger.error(`[loginAdmin] Failed to update last login: ${updateError.message}`);
        // Continue anyway, this is not critical
      }

      // Log successful login
      try {
        await db.collection('admin_audit_logs').add({
          action: 'LOGIN_SUCCESS',
          adminId: adminDoc.id,
          email,
          timestamp: new Date().toISOString(),
        });
        logger.info(`[loginAdmin] Audit log created`);
      } catch (auditError) {
        logger.error(`[loginAdmin] Failed to create audit log: ${auditError.message}`);
        // Continue anyway, this is not critical
      }

      // Récupérer l'UID Firebase Auth de l'utilisateur
      let uid;
      try {
        const userRecord = await admin.auth().getUserByEmail(email);
        uid = userRecord.uid;
        logger.info(`[loginAdmin] UID Firebase Auth récupéré: ${uid}`);
      } catch (authError) {
        // Fallback: utiliser l'ID du document si l'utilisateur n'est pas dans Firebase Auth
        uid = adminData.id || adminDoc.id;
        logger.warn(`[loginAdmin] Utilisateur non trouvé dans Firebase Auth, fallback sur ID doc: ${uid}`);
      }

      logger.info(`[loginAdmin] Generating token for uid=${uid}, role=${adminData.role}...`);
      const token = this._generateAdminToken(uid, email, adminData.role);
      logger.info(`[loginAdmin] Token generated successfully`);

      logger.info(`Admin login: ${email} (${adminData.role})`);

      return {
        admin: {
          id: uid, // UID Firebase Auth (pas l'ID du document)
          email: adminData.email,
          fullName: adminData.fullName,
          role: adminData.role,
          avatar: adminData.avatar || null,
          permissions: adminData.permissions || [],
          lastLoginAt: new Date().toISOString(),
        },
        token,
      };
    } catch (error) {
      console.error('[loginAdmin] CATCH BLOCK ERROR:', error.message);
      console.error('[loginAdmin] Full error:', error.stack);
      if (error instanceof AppError) throw error;
      logger.error('Admin login error:', error.message);
      throw new AppError('Erreur de connexion admin', 500, 'ADMIN_LOGIN_ERROR');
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

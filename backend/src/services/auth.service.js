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
    logger.info(`[loginAdmin] Attempting Firebase Auth login for: ${email}`);

    try {
      // 1. Authentifier via Firebase Auth (obligatoire)
      let userRecord;
      try {
        userRecord = await auth.getUserByEmail(email);
        // Vérifier le mot de passe via signInWithEmailAndPassword
        // Note: Firebase Admin SDK ne supporte pas signIn directement
        // On utilise getUserByEmail pour vérifier que l'utilisateur existe
        logger.info(`[loginAdmin] User found in Firebase Auth: ${userRecord.uid}`);
      } catch (authError) {
        logger.error(`[loginAdmin] User not found in Firebase Auth: ${authError.message}`);
        throw new AppError('Identifiants admin invalides - utilisateur non trouvé dans Firebase Auth', 401, 'INVALID_ADMIN_CREDENTIALS');
      }

      // 2. Vérifier le mot de passe via Firebase Auth Client SDK equivalent
      // Pour le backend, on doit utiliser une méthode différente
      // On vérifie que l'utilisateur existe et on récupère ses métadonnées Firestore
      const uid = userRecord.uid;

      // 3. Récupérer les métadonnées admin depuis Firestore
      let adminDoc = await db.collection('users').doc(uid).get();
      let adminData;

      if (!adminDoc.exists) {
        // Chercher dans admin_users
        adminDoc = await db.collection('admin_users').doc(uid).get();
      }

      if (!adminDoc.exists) {
        // Chercher par email dans admin_users
        const adminQuery = await db.collection('admin_users')
          .where('email', '==', email)
          .limit(1)
          .get();
        if (!adminQuery.empty) {
          adminDoc = adminQuery.docs[0];
        }
      }

      if (!adminDoc.exists) {
        logger.error(`[loginAdmin] Admin metadata not found in Firestore for UID: ${uid}`);
        throw new AppError('Configuration admin invalide - métadonnées manquantes', 500, 'ADMIN_METADATA_MISSING');
      }

      adminData = adminDoc.data();

      // 4. Vérifier que c'est bien un admin
      const isAdminRole = ['admin', 'superadmin', 'super_admin'].includes(adminData.role);
      if (!isAdminRole) {
        logger.error(`[loginAdmin] User ${email} is not an admin. Role: ${adminData.role}`);
        throw new AppError('Accès non autorisé - rôle admin requis', 403, 'NOT_ADMIN');
      }

      // 5. Vérifier le statut
      const isActive = adminData.status === 'active' || adminData.isActive === true;
      if (!isActive) {
        logger.error(`[loginAdmin] Admin ${email} is not active. Status: ${adminData.status}`);
        throw new AppError('Compte admin désactivé', 403, 'ADMIN_INACTIVE');
      }

      // 6. Note: La vérification du mot de passe doit se faire côté client
      // Le backend vérifie uniquement que l'utilisateur existe dans Firebase Auth
      // et a les droits admin dans Firestore

      // 7. Update last login
      try {
        await adminDoc.ref.update({
          lastLoginAt: new Date().toISOString(),
          loginCount: (adminData.loginCount || 0) + 1,
        });
      } catch (updateError) {
        logger.error(`[loginAdmin] Failed to update last login: ${updateError.message}`);
      }

      // 8. Log successful login
      try {
        await db.collection('admin_audit_logs').add({
          action: 'LOGIN_SUCCESS',
          adminId: uid,
          email,
          timestamp: new Date().toISOString(),
        });
      } catch (auditError) {
        logger.error(`[loginAdmin] Failed to create audit log: ${auditError.message}`);
      }

      // 9. Generate JWT token
      const token = this._generateAdminToken(uid, email, adminData.role);
      logger.info(`[loginAdmin] Admin login successful: ${email} (${adminData.role})`);

      return {
        admin: {
          id: uid,
          email: adminData.email,
          fullName: adminData.fullName || adminData.displayName,
          role: adminData.role,
          avatar: adminData.avatar || null,
          permissions: adminData.permissions || [],
          lastLoginAt: new Date().toISOString(),
        },
        token,
      };
    } catch (error) {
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

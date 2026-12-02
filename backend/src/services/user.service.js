const { getDb, getAuth } = require('../config/firebase');
const admin = require('firebase-admin');
const { AppError } = require('../middleware/errorHandler');
const logger = require('../utils/logger');
const SessionService = require('./session.service');
const UniquenessService = require('./uniqueness.service');
const { assertCanManageTarget } = require('../middleware/ownership');

let sessionService = null;
let uniquenessService = null;

function getSessionService() {
  if (!sessionService) {
    sessionService = new SessionService();
  }
  return sessionService;
}

function getUniquenessService() {
  if (!uniquenessService) {
    uniquenessService = new UniquenessService();
  }
  return uniquenessService;
}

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

class UserService {
  async createUser(userData, { allowPrivilegeChanges = false } = {}) {
    // SÉCURITÉ: sans autorisation super admin, on ne crée qu'un utilisateur
    // standard, quel que soit le contenu de la requête.
    if (!allowPrivilegeChanges) {
      userData = {
        ...userData,
        role: 'user',
        isAdmin: false,
        permissions: [],
        subscription: 'free',
      };
    }

    const db = getDb();
    const auth = getAuth();

    try {
      // Vérifier si l'email existe déjà
      const existingUser = await auth.getUserByEmail(userData.email).catch(() => null);
      if (existingUser) {
        throw new AppError('Un utilisateur avec cet email existe déjà', 400, 'EMAIL_ALREADY_EXISTS');
      }

      // Créer l'utilisateur dans Firebase Auth
      const userRecord = await auth.createUser({
        email: userData.email,
        password: userData.password,
        displayName: userData.profile?.firstName && userData.profile?.lastName 
          ? `${userData.profile.firstName} ${userData.profile.lastName}` 
          : userData.email,
        disabled: !userData.isActive
      });

      // Créer le document utilisateur dans Firestore avec structure unifiée
      // Compatible avec Flutter (champs minimaux) et Backend (champs complets)
      const userDoc = {
        uid: userRecord.uid,
        id: userRecord.uid, // Pour compatibilité Flutter
        email: userData.email,
        fullName: userData.fullName || 
                  (userData.profile?.firstName && userData.profile?.lastName 
                    ? `${userData.profile.firstName} ${userData.profile.lastName}` 
                    : userData.email),
        phoneNumber: userData.phoneNumber || userData.profile?.phoneNumber || null,
        profileImage: userData.profileImage || null,
        profile: userData.profile || {
          firstName: userData.fullName?.split(' ')[0] || '',
          lastName: userData.fullName?.split(' ').slice(1).join(' ') || '',
        },
        role: userData.role || 'user',
        isAdmin: userData.isAdmin || false,
        permissions: userData.permissions || [],
        isActive: userData.isActive !== false, // true par défaut
        segmentation: userData.segmentation || {},
        subscription: userData.subscription || 'free',
        createdAt: admin.firestore.Timestamp.now(), // Utiliser Timestamp pour compatibilité
        updatedAt: admin.firestore.Timestamp.now(),
        lastLoginAt: null,
      };

      await db.collection('users').doc(userRecord.uid).set(userDoc);

      logger.info(`User created successfully: ${userRecord.uid} (${userData.email})`);

      return {
        uid: userRecord.uid,
        id: userRecord.uid,
        ...userDoc,
        createdAt: userDoc.createdAt.toDate().toISOString(),
        updatedAt: userDoc.updatedAt.toDate().toISOString(),
      };

    } catch (error) {
      logger.error('Error creating user:', error);
      
      if (error.code === 'auth/email-already-exists') {
        throw new AppError('Un utilisateur avec cet email existe déjà', 400, 'EMAIL_ALREADY_EXISTS');
      }
      
      if (error.code === 'auth/invalid-email') {
        throw new AppError('Email invalide', 400, 'INVALID_EMAIL');
      }
      
      if (error.code === 'auth/weak-password') {
        throw new AppError('Le mot de passe est trop faible', 400, 'WEAK_PASSWORD');
      }

      throw new AppError('Erreur lors de la création de l\'utilisateur', 500, 'USER_CREATION_ERROR');
    }
  }

  async getAllUsers({ page = 1, limit = 20, search, status, subscription, sortBy = 'createdAt', order = 'desc' }) {
    const db = getDb();
    page = Math.max(1, parseInt(page, 10) || 1);
    limit = Math.min(100, Math.max(1, parseInt(limit, 10) || 20));

    let query = db.collection('users');
    
    // Récupérer tous les utilisateurs sans filtre par défaut
    // pour inclure ceux créés par l'app Flutter qui peuvent avoir une structure différente
    const snapshot = await query.get();
    let users = snapshot.docs.map(doc => {
      const data = doc.data();
      // Normaliser les données pour assurer la cohérence
      return {
        uid: doc.id,
        id: doc.id, // Pour compatibilité Flutter
        email: data.email,
        fullName: data.fullName || 
                  (data.profile?.firstName && data.profile?.lastName 
                    ? `${data.profile.firstName} ${data.profile.lastName}` 
                    : data.email),
        phoneNumber: data.phoneNumber || data.profile?.phoneNumber || null,
        profileImage: data.profileImage || null,
        isActive: data.isActive !== undefined 
          ? data.isActive 
          : (data.status === 'active' || data.status === undefined), // true par défaut
        status: data.status || (data.isActive === false ? 'inactive' : 'active'), // Normaliser le statut
        role: data.role || 'user',
        isAdmin: data.isAdmin !== undefined ? data.isAdmin : false,
        subscription: data.subscription || 'free',
        profile: data.profile || {},
        segmentation: data.segmentation || {},
        createdAt: data.createdAt,
        updatedAt: data.updatedAt,
        lastLoginAt: data.lastLoginAt || null,
      };
    });

    // Filtrer pour exclure les administrateurs (séparation des rôles)
    // Les admins n'apparaissent que dans la page Administrateurs
    users = users.filter(u => !['admin', 'superadmin', 'super_admin'].includes(u.role));

    // Récupérer les abonnements actifs pour synchroniser le statut
    const subsSnapshot = await db.collection('subscriptions')
      .where('status', 'in', ['active', 'trial'])
      .get();
    
    const activeSubsMap = new Map();
    subsSnapshot.docs.forEach(doc => {
      const sub = doc.data();
      if (sub.userId) {
        activeSubsMap.set(sub.userId, {
          tier: sub.tier,
          status: sub.status,
          endDate: sub.endDate
        });
      }
    });

    // Mettre à jour le statut d'abonnement depuis la collection subscriptions
    users = users.map(user => {
      const activeSub = activeSubsMap.get(user.uid);
      if (activeSub) {
        // Priorité à l'abonnement actif dans la collection subscriptions
        user.subscription = activeSub.tier || 'premium';
        user.subscriptionStatus = activeSub.status; // 'active' ou 'trial'
        user.subscriptionEndDate = activeSub.endDate;
      } else {
        // Fallback sur le champ subscription du document utilisateur
        user.subscriptionStatus = 'none';
      }
      return user;
    });
    
    // Appliquer les filtres côté client pour inclure les utilisateurs sans les champs
    if (status) {
      if (status === 'active') {
        users = users.filter(u => u.isActive === true);
      } else if (status === 'suspended') {
        users = users.filter(u => u.isActive === false);
      } else if (status === 'deleted') {
        users = users.filter(u => u.isActive === false);
      }
    }
    if (subscription) {
      users = users.filter(u => u.subscription === subscription);
    }

    if (search) {
      const s = String(search).toLowerCase();
      users = users.filter(u => (u.fullName || '').toLowerCase().includes(s) || (u.email || '').toLowerCase().includes(s));
    }

    const dir = String(order).toLowerCase() === 'asc' ? 1 : -1;
    users.sort((a, b) => {
      const av = sortBy === 'createdAt' || sortBy === 'updatedAt' || sortBy === 'lastLoginAt'
        ? toDate(a[sortBy])
        : a[sortBy];
      const bv = sortBy === 'createdAt' || sortBy === 'updatedAt' || sortBy === 'lastLoginAt'
        ? toDate(b[sortBy])
        : b[sortBy];

      if (av == null && bv == null) return 0;
      if (av == null) return 1;
      if (bv == null) return -1;

      if (av instanceof Date && bv instanceof Date) return (av - bv) * dir;
      if (typeof av === 'number' && typeof bv === 'number') return (av - bv) * dir;
      return String(av).localeCompare(String(bv)) * dir;
    });

    const total = users.length;
    const offset = (page - 1) * limit;
    const paginated = users.slice(offset, offset + limit);
    const hasMore = offset + limit < total;

    return {
      users: paginated,
      pagination: { page, limit, total, hasMore, totalPages: Math.ceil(total / limit) },
    };
  }

  async getUserById(uid) {
    const db = getDb();
    const userDoc = await db.collection('users').doc(uid).get();
    if (!userDoc.exists) throw new AppError('Utilisateur introuvable', 404, 'USER_NOT_FOUND');

    // Get user's subscription
    const subSnapshot = await db.collection('subscriptions')
      .where('userId', '==', uid)
      .orderBy('createdAt', 'desc')
      .limit(1)
      .get();

    const subscription = subSnapshot.empty ? null : { id: subSnapshot.docs[0].id, ...subSnapshot.docs[0].data() };

    // Get transaction stats
    const txSnapshot = await db.collection('users').doc(uid).collection('transactions').get();
    const transactions = txSnapshot.docs.map(d => d.data());
    const totalIncome = transactions.filter(t => t.type === 'income').reduce((s, t) => s + (t.amount || 0), 0);
    const totalExpense = transactions.filter(t => t.type === 'expense').reduce((s, t) => s + (t.amount || 0), 0);

    return {
      uid,
      ...userDoc.data(),
      subscription,
      stats: {
        transactionCount: transactions.length,
        totalIncome,
        totalExpense,
        balance: totalIncome - totalExpense,
      },
    };
  }

  async updateUser(uid, updates, { allowPrivilegeChanges = false, actor } = {}) {
    const privilegeFields = ['role', 'subscription'];
    if (!allowPrivilegeChanges && privilegeFields.some((field) =>
      Object.prototype.hasOwnProperty.call(updates || {}, field),
    )) {
      throw new AppError(
        'Seul un super administrateur peut modifier le rôle ou l’abonnement.',
        403,
        'SUPERADMIN_REQUIRED',
      );
    }

    const db = getDb();
    const userRef = db.collection('users').doc(uid);
    const userDoc = await userRef.get();
    if (!userDoc.exists) throw new AppError('Utilisateur introuvable', 404, 'USER_NOT_FOUND');

    // SÉCURITÉ: seul un super admin peut agir sur un compte admin (sauf soi-même,
    // et jamais sur son propre statut).
    if (actor) {
      if (actor.uid === uid) {
        if (updates.status !== undefined) {
          throw new AppError('Vous ne pouvez pas modifier votre propre statut.', 403, 'SELF_STATUS_FORBIDDEN');
        }
      } else {
        assertCanManageTarget(actor, userDoc.data());
      }
    }

    const allowedFields = ['fullName', 'phoneNumber', 'status', 'subscription', 'role'];
    const sanitized = {};
    for (const key of allowedFields) {
      if (updates[key] !== undefined) sanitized[key] = updates[key];
    }
    sanitized.updatedAt = new Date().toISOString();

    await userRef.update(sanitized);

    // If status changed to suspended, disable Firebase Auth
    if (updates.status === 'suspended') {
      await getAuth().updateUser(uid, { disabled: true });
      logger.info(`User suspended: ${uid}`);
    } else if (updates.status === 'active') {
      await getAuth().updateUser(uid, { disabled: false });
      logger.info(`User reactivated: ${uid}`);
    }

    const updated = await userRef.get();
    return { uid, ...updated.data() };
  }

  async deleteUser(uid, { actor } = {}) {
    const db = getDb();
    const auth = getAuth();

    // SÉCURITÉ: on ne supprime pas son propre compte via l'API d'administration
    if (actor && actor.uid === uid) {
      throw new AppError('Vous ne pouvez pas supprimer votre propre compte.', 403, 'SELF_DELETE_FORBIDDEN');
    }

    const userDoc = await db.collection('users').doc(uid).get();
    if (!userDoc.exists) throw new AppError('Utilisateur introuvable', 404, 'USER_NOT_FOUND');

    // SÉCURITÉ: seul un super admin peut supprimer un compte admin
    if (actor) assertCanManageTarget(actor, userDoc.data());

    const userData = userDoc.data();

    // Invalider toutes les sessions actives
    await getSessionService().invalidateAllUserSessions(uid, 'account_deleted');

    // Nettoyer les enregistrements d'unicité
    await getUniquenessService().cleanupUserRegistrations(uid);

    // Soft delete: mark as deleted
    await db.collection('users').doc(uid).update({
      status: 'deleted',
      deletedAt: new Date().toISOString(),
      updatedAt: new Date().toISOString(),
      isActive: false,
    });

    // Disable Firebase Auth account
    await auth.updateUser(uid, { disabled: true });

    logger.info(`User deleted (soft): ${uid} - All sessions invalidated`);
    return { message: 'Utilisateur supprimé avec succès - Toutes les sessions déconnectées' };
  }

  async getUserActivity(uid, { page = 1, limit = 50 }) {
    const db = getDb();
    const offset = (page - 1) * limit;

    const snapshot = await db.collection('activity_logs')
      .where('userId', '==', uid)
      .orderBy('timestamp', 'desc')
      .offset(offset)
      .limit(limit)
      .get();

    return snapshot.docs.map(doc => ({ id: doc.id, ...doc.data() }));
  }
}

module.exports = new UserService();

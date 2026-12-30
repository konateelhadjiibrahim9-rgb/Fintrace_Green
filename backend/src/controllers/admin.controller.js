const bcrypt = require('bcryptjs');
const { getDb } = require('../config/firebase');
const { AppError } = require('../middleware/errorHandler');
const logger = require('../utils/logger');

const ACCEPTED_ADMIN_ROLES = new Set(['admin', 'superadmin', 'super_admin']);

class AdminController {
  async createAdmin(req, res, next) {
    try {
      const { email, password, fullName, role = 'admin', permissions = [] } = req.body;
      if (!email || !password || !fullName) {
        throw new AppError('Email, mot de passe et nom requis', 400, 'MISSING_FIELDS');
      }

      if (typeof role !== 'string' || !ACCEPTED_ADMIN_ROLES.has(role.trim().toLowerCase())) {
        throw new AppError('Rôle administrateur invalide', 400, 'INVALID_ADMIN_ROLE');
      }
      if (!Array.isArray(permissions)) {
        throw new AppError('Les permissions doivent être une liste', 400, 'INVALID_ADMIN_PERMISSIONS');
      }

      const db = getDb();

      // Check if admin already exists
      const existing = await db.collection('admins').where('email', '==', email).get();
      if (!existing.empty) {
        throw new AppError('Un admin avec cet email existe déjà', 409, 'ADMIN_EXISTS');
      }

      const passwordHash = await bcrypt.hash(password, 12);
      const now = new Date().toISOString();

      const adminData = {
        email,
        fullName,
        passwordHash,
        role,
        permissions,
        status: 'active',
        avatar: null,
        loginCount: 0,
        createdAt: now,
        updatedAt: now,
        createdBy: req.user.uid,
      };

      const docRef = await db.collection('admins').add(adminData);

      // Audit log
      await db.collection('admin_audit_logs').add({
        action: 'ADMIN_CREATED',
        adminId: docRef.id,
        performedBy: req.user.uid,
        details: { email, role },
        timestamp: now,
      });

      logger.info(`Admin created: ${email} by ${req.user.email}`);

      const { passwordHash: _, ...safeData } = adminData;
      res.status(201).json({ success: true, data: { id: docRef.id, ...safeData } });
    } catch (error) { next(error); }
  }

  async listAdmins(req, res, next) {
    try {
      const db = getDb();
      
      // 1. Récupérer les admins de la collection 'admins'
      const adminsSnapshot = await db.collection('admins').orderBy('createdAt', 'desc').get();
      const adminsFromAdmins = adminsSnapshot.docs.map(doc => {
        const { passwordHash, ...data } = doc.data();
        return { id: doc.id, ...data };
      });

      // 2. Récupérer les superadmins de la collection 'users' (role = superadmin/admin)
      const usersSnapshot = await db.collection('users')
        .where('role', 'in', ['superadmin', 'admin'])
        .get();
      
      const adminsFromUsers = usersSnapshot.docs.map(doc => {
        const data = doc.data();
        return {
          id: doc.id,
          email: data.email,
          fullName: data.fullName || data.full_name || data.displayName || data.email,
          role: data.role,
          status: data.status || (data.isActive ? 'active' : 'inactive'),
          permissions: data.permissions || [],
          avatar: data.profileImage || data.avatar || null,
          createdAt: data.createdAt,
          updatedAt: data.updatedAt,
          lastLoginAt: data.lastLoginAt || data.last_login_at || null,
          loginCount: data.loginCount || 0,
          source: 'users_collection' // Indique la provenance
        };
      });

      // 3. Combiner et dédupliquer par email
      const allAdmins = [...adminsFromAdmins, ...adminsFromUsers];
      const uniqueAdmins = allAdmins.filter((admin, index, self) =>
        index === self.findIndex(a => a.email === admin.email)
      );

      // 4. Trier par date de création (plus récent en premier)
      uniqueAdmins.sort((a, b) => {
        const dateA = a.createdAt ? new Date(a.createdAt) : new Date(0);
        const dateB = b.createdAt ? new Date(b.createdAt) : new Date(0);
        return dateB - dateA;
      });

      res.json({ success: true, data: uniqueAdmins });
    } catch (error) { next(error); }
  }

  async updateAdmin(req, res, next) {
    try {
      const { id } = req.params;
      const { fullName, role, permissions, status } = req.body;
      const db = getDb();

      const ref = db.collection('admins').doc(id);
      const doc = await ref.get();
      if (!doc.exists) throw new AppError('Admin introuvable', 404, 'ADMIN_NOT_FOUND');

      const updates = { updatedAt: new Date().toISOString() };
      if (fullName) updates.fullName = fullName;
      if (role) updates.role = role;
      if (permissions) updates.permissions = permissions;
      if (status) updates.status = status;

      await ref.update(updates);

      await db.collection('admin_audit_logs').add({
        action: 'ADMIN_UPDATED',
        adminId: id,
        performedBy: req.user.uid,
        details: updates,
        timestamp: new Date().toISOString(),
      });

      const updated = await ref.get();
      const { passwordHash, ...safeData } = updated.data();
      res.json({ success: true, data: { id, ...safeData } });
    } catch (error) { next(error); }
  }

  async deleteAdmin(req, res, next) {
    try {
      const { id } = req.params;
      const db = getDb();

      if (id === req.user.uid) {
        throw new AppError('Vous ne pouvez pas supprimer votre propre compte', 400, 'SELF_DELETE');
      }

      const ref = db.collection('admins').doc(id);
      const doc = await ref.get();
      if (!doc.exists) throw new AppError('Admin introuvable', 404, 'ADMIN_NOT_FOUND');

      await ref.update({ status: 'deleted', deletedAt: new Date().toISOString() });

      await db.collection('admin_audit_logs').add({
        action: 'ADMIN_DELETED',
        adminId: id,
        performedBy: req.user.uid,
        timestamp: new Date().toISOString(),
      });

      res.json({ success: true, message: 'Admin supprimé' });
    } catch (error) { next(error); }
  }

  async getAuditLogs(req, res, next) {
    try {
      const { page = 1, limit = 50 } = req.query;
      const db = getDb();
      const offset = (parseInt(page) - 1) * parseInt(limit);

      const snapshot = await db.collection('admin_audit_logs')
        .orderBy('timestamp', 'desc')
        .offset(offset)
        .limit(parseInt(limit))
        .get();

      const logs = snapshot.docs.map(doc => ({ id: doc.id, ...doc.data() }));
      res.json({ success: true, data: logs });
    } catch (error) { next(error); }
  }

  async changePassword(req, res, next) {
    try {
      const { currentPassword, newPassword } = req.body;
      if (!currentPassword || !newPassword) {
        throw new AppError('Mot de passe actuel et nouveau requis', 400, 'MISSING_FIELDS');
      }

      const db = getDb();
      const ref = db.collection('admins').doc(req.user.uid);
      const doc = await ref.get();
      if (!doc.exists) throw new AppError('Admin introuvable', 404, 'ADMIN_NOT_FOUND');

      const isValid = await bcrypt.compare(currentPassword, doc.data().passwordHash);
      if (!isValid) throw new AppError('Mot de passe actuel incorrect', 401, 'WRONG_PASSWORD');

      const newHash = await bcrypt.hash(newPassword, 12);
      await ref.update({ passwordHash: newHash, updatedAt: new Date().toISOString() });

      res.json({ success: true, message: 'Mot de passe modifié' });
    } catch (error) { next(error); }
  }
}

module.exports = new AdminController();

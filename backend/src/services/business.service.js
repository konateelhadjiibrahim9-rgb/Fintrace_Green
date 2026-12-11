const { getDb, getAuth } = require('../config/firebase');
const admin = require('firebase-admin');
const { AppError } = require('../middleware/errorHandler');
const {
  validateBusinessInput,
  validateMemberInput,
  assertCanManageMembers,
  assertCanUseBusiness,
  assertBusinessPermission,
} = require('./business.policy');

function timestamp() {
  return admin.firestore.Timestamp.now();
}

function serialize(data, id) {
  const result = { id, ...data };
  for (const field of ['createdAt', 'updatedAt', 'joinedAt']) {
    const value = result[field];
    if (value && typeof value.toDate === 'function') result[field] = value.toDate().toISOString();
  }
  return result;
}

class BusinessService {
  async createBusiness(uid, input) {
    const db = getDb();
    const values = validateBusinessInput(input);
    const businessRef = db.collection('businesses').doc();
    const memberRef = businessRef.collection('members').doc(uid);
    const now = timestamp();
    const business = {
      ...values,
      ownerUid: uid,
      status: 'active',
      createdAt: now,
      updatedAt: now,
    };
    const member = { uid, role: 'owner', status: 'active', joinedAt: now, addedBy: uid };

    await db.runTransaction(async (transaction) => {
      transaction.create(businessRef, business);
      transaction.create(memberRef, member);
    });
    return { business: serialize(business, businessRef.id), member: serialize(member, uid) };
  }

  async listForUser(uid) {
    const db = getDb();
    const membershipSnapshot = await db.collectionGroup('members')
      .where('uid', '==', uid)
      .where('status', '==', 'active')
      .get();
    const businessDocs = await Promise.all(membershipSnapshot.docs.map(async (membership) => {
      const businessRef = membership.ref.parent.parent;
      if (!businessRef || businessRef.parent.id !== 'businesses') return null;
      const businessDoc = await businessRef.get();
      return businessDoc.exists
        ? { ...serialize(businessDoc.data(), businessDoc.id), role: membership.get('role') }
        : null;
    }));
    return businessDocs.filter(Boolean).sort((a, b) => a.name.localeCompare(b.name, 'fr'));
  }

  async getBusiness(uid, businessId) {
    const { business, member } = await this._loadMembership(uid, businessId);
    return { ...serialize(business, businessId), role: member.role };
  }

  async requirePermission(uid, businessId, permission) {
    const context = await this._loadMembership(uid, businessId);
    assertBusinessPermission(context.member, permission);
    return { businessId, ...context };
  }

  async listMembers(uid, businessId) {
    const db = getDb();
    await this._loadMembership(uid, businessId);
    const snapshot = await db.collection('businesses').doc(businessId)
      .collection('members').where('status', '==', 'active').get();
    return snapshot.docs.map((doc) => serialize(doc.data(), doc.id))
      .sort((a, b) => (a.role === 'owner' ? -1 : b.role === 'owner' ? 1 : a.uid.localeCompare(b.uid)));
  }

  async addMember(uid, businessId, input) {
    const db = getDb();
    const { business, member: actor } = await this._loadMembership(uid, businessId);
    assertCanManageMembers(actor.role);
    const { email, role } = validateMemberInput(input);
    let authUser;
    try {
      authUser = await getAuth().getUserByEmail(email);
    } catch (error) {
      if (error.code === 'auth/user-not-found') throw new AppError('Aucun compte actif ne correspond à cet e-mail.', 404, 'MEMBER_USER_NOT_FOUND');
      throw error;
    }
    const profile = await db.collection('users').doc(authUser.uid).get();
    if (authUser.disabled || !profile.exists || profile.data().isActive === false || profile.data().status === 'suspended') {
      throw new AppError('Ce compte ne peut pas rejoindre une entreprise.', 409, 'MEMBER_USER_INACTIVE');
    }
    const ref = db.collection('businesses').doc(businessId).collection('members').doc(authUser.uid);
    const now = timestamp();
    const record = {
      uid: authUser.uid,
      email: authUser.email || email,
      displayName: profile.data().fullName || profile.data().displayName || authUser.displayName || null,
      role,
      status: 'active',
      joinedAt: now,
      addedBy: uid,
    };
    await db.runTransaction(async (transaction) => {
      const existing = await transaction.get(ref);
      if (existing.exists) throw new AppError('Cet utilisateur est déjà membre de l’entreprise.', 409, 'BUSINESS_MEMBER_EXISTS');
      transaction.create(ref, record);
    });
    return { businessId, businessName: business.name, member: serialize(record, authUser.uid) };
  }

  async updateMemberRole(uid, businessId, memberUid, input) {
    const db = getDb();
    const { member: actor } = await this._loadMembership(uid, businessId);
    assertCanManageMembers(actor.role);
    if (memberUid === uid) throw new AppError('Le propriétaire ne peut pas modifier son propre rôle.', 409, 'OWNER_ROLE_IMMUTABLE');
    const role = input?.role;
    if (!['admin', 'manager', 'member', 'viewer'].includes(role)) {
      throw new AppError('Rôle membre invalide.', 400, 'INVALID_MEMBER_ROLE');
    }
    const ref = db.collection('businesses').doc(businessId).collection('members').doc(memberUid);
    const doc = await ref.get();
    if (!doc.exists || doc.data().status !== 'active' || doc.data().role === 'owner') {
      throw new AppError('Membre introuvable ou non modifiable.', 404, 'BUSINESS_MEMBER_NOT_FOUND');
    }
    await ref.update({ role, updatedAt: timestamp() });
    return serialize({ ...doc.data(), role, updatedAt: timestamp() }, memberUid);
  }

  async removeMember(uid, businessId, memberUid) {
    const db = getDb();
    const { member: actor } = await this._loadMembership(uid, businessId);
    assertCanManageMembers(actor.role);
    if (memberUid === uid) throw new AppError('Le propriétaire ne peut pas quitter l’entreprise sans transfert de propriété.', 409, 'OWNER_CANNOT_LEAVE');
    const ref = db.collection('businesses').doc(businessId).collection('members').doc(memberUid);
    const doc = await ref.get();
    if (!doc.exists || doc.data().role === 'owner') {
      throw new AppError('Membre introuvable ou non supprimable.', 404, 'BUSINESS_MEMBER_NOT_FOUND');
    }
    await ref.update({ status: 'removed', removedAt: timestamp(), removedBy: uid });
    return { uid: memberUid, removed: true };
  }

  async listAllForAdmin({ page = 1, limit = 25 } = {}) {
    const db = getDb();
    const safePage = Math.max(1, Number.parseInt(page, 10) || 1);
    const safeLimit = Math.min(100, Math.max(1, Number.parseInt(limit, 10) || 25));
    const businessesQuery = db.collection('businesses').orderBy('createdAt', 'desc');
    const [snapshot, countSnapshot] = await Promise.all([
      businessesQuery.limit(safeLimit).offset((safePage - 1) * safeLimit).get(),
      businessesQuery.count().get(),
    ]);
    const businesses = await Promise.all(snapshot.docs.map(async (doc) => {
      const members = await doc.ref.collection('members').where('status', '==', 'active').get();
      return { ...serialize(doc.data(), doc.id), memberCount: members.size };
    }));
    const total = countSnapshot.data().count;
    return { businesses, pagination: { page: safePage, limit: safeLimit, total, totalPages: Math.ceil(total / safeLimit) } };
  }

  async _loadMembership(uid, businessId) {
    if (typeof businessId !== 'string' || !/^[A-Za-z0-9_-]{1,128}$/.test(businessId)) {
      throw new AppError('Identifiant entreprise invalide.', 400, 'INVALID_BUSINESS_ID');
    }
    const db = getDb();
    const businessRef = db.collection('businesses').doc(businessId);
    const [businessDoc, memberDoc] = await Promise.all([
      businessRef.get(),
      businessRef.collection('members').doc(uid).get(),
    ]);
    if (!businessDoc.exists) throw new AppError('Entreprise introuvable.', 404, 'BUSINESS_NOT_FOUND');
    const member = memberDoc.exists ? memberDoc.data() : null;
    assertCanUseBusiness(member);
    if (businessDoc.data().status !== 'active') throw new AppError('Entreprise inactive.', 403, 'BUSINESS_INACTIVE');
    return { business: businessDoc.data(), member };
  }
}

module.exports = new BusinessService();

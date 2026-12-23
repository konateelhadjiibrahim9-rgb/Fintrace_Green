'use strict';

/**
 * Safe staging E2E smoke test.
 *
 * This suite deliberately uses the authenticated API for financial mutations.
 * It refuses production, requires the staging backend, creates a unique user,
 * and cleans the user and all of its financial data in a finally block.
 */
const crypto = require('crypto');
const { getAuth, getDb, initializeFirebase } = require('./src/config/firebase');

const STAGING_PROJECT_ID = 'fintrace-green-staging';
const API_BASE_URL = String(process.env.STAGING_API_BASE_URL || 'http://127.0.0.1:3000/api')
  .replace(/\/$/, '');

function assertStagingEnvironment() {
  if (process.env.FINTRACE_ENV !== 'staging' ||
      process.env.FIREBASE_PROJECT_ID !== STAGING_PROJECT_ID ||
      process.env.FIREBASE_PROJECT_ID === 'fintrace-green-pro') {
    throw new Error(
      'E2E staging refusée: FINTRACE_ENV=staging et FIREBASE_PROJECT_ID=fintrace-green-staging sont requis.',
    );
  }
  if (process.env.FIRESTORE_EMULATOR_HOST || process.env.FIREBASE_AUTH_EMULATOR_HOST) {
    throw new Error('E2E staging refusée: les variables Emulator Suite ne doivent pas être présentes.');
  }
}

async function api(path, {
  token,
  method = 'GET',
  body,
  idempotencyKey,
  timeoutMs = 30000,
} = {}) {
  const headers = { Accept: 'application/json' };
  if (body !== undefined) headers['Content-Type'] = 'application/json';
  if (token) headers.Authorization = `Bearer ${token}`;
  if (idempotencyKey) headers['Idempotency-Key'] = idempotencyKey;

  const controller = new AbortController();
  const timeout = setTimeout(() => controller.abort(), timeoutMs);
  let response;
  try {
    response = await fetch(`${API_BASE_URL}${path}`, {
      method,
      headers,
      body: body === undefined ? undefined : JSON.stringify(body),
      signal: controller.signal,
    });
  } catch (error) {
    if (error.name === 'AbortError') {
      throw new Error(`${method} ${path} -> délai dépassé après ${timeoutMs} ms`);
    }
    throw error;
  } finally {
    clearTimeout(timeout);
  }
  const payload = await response.json().catch(() => ({}));
  if (!response.ok) {
    const code = payload?.error?.code || payload?.code || 'UNKNOWN_ERROR';
    throw new Error(`${method} ${path} -> HTTP ${response.status} ${code}`);
  }
  return payload;
}

async function deleteQuery(query) {
  let deleted = 0;
  while (true) {
    const snapshot = await query.limit(450).get();
    if (snapshot.empty) return deleted;
    const batch = getDb().batch();
    snapshot.docs.forEach((doc) => batch.delete(doc.ref));
    await batch.commit();
    deleted += snapshot.size;
  }
}

async function cleanup({ uid, email, token }) {
  let cleanupUid = uid;
  if (!cleanupUid && email) {
    const userRecord = await getAuth().getUserByEmail(email).catch((error) => {
      if (error.code === 'auth/user-not-found') return null;
      throw error;
    });
    cleanupUid = userRecord?.uid;
  }

  if (token) {
    // This is only a best-effort API cleanup. The scoped Admin cleanup below
    // is authoritative and removes the whole E2E user tree even if a local
    // proxy delays the reset endpoint.
    await api('/accounts/me/reset', { token, method: 'POST', timeoutMs: 10000 }).catch(() => {});
  }

  const db = getDb();
  if (cleanupUid) {
    await deleteQuery(db.collection('transactions').where('userId', '==', cleanupUid));
    // A Firestore document deletion does not remove its subcollections. The
    // run owns this UID exclusively, so recursively removing this one user
    // guarantees that staging test metadata cannot accumulate between runs.
    await db.recursiveDelete(db.collection('users').doc(cleanupUid));
    await db.collection('uniqueEmails').doc(email.toLowerCase()).delete().catch(() => {});
    await getAuth().deleteUser(cleanupUid).catch((error) => {
      if (error.code !== 'auth/user-not-found') throw error;
    });
  }
}

async function main() {
  assertStagingEnvironment();
  initializeFirebase();

  const runId = `${Date.now()}-${crypto.randomBytes(4).toString('hex')}`;
  const email = `fintrace-e2e-${runId}@staging.invalid`;
  const password = `StagingE2E-${crypto.randomBytes(18).toString('base64url')}!`;
  let uid;
  let token;

  try {
    const registration = await api('/auth/register', {
      method: 'POST',
      body: { email, password, fullName: 'FinTrace Staging E2E' },
    });
    token = registration.data.token;
    uid = registration.data.user.uid;
    if (!token || !uid) throw new Error('Inscription staging sans token ou UID.');
    console.log('STAGING_E2E_STEP:registered');

    const bank = await api('/accounts/me', {
      token,
      method: 'POST',
      idempotencyKey: `staging-account-bank-${runId}`,
      body: {
        name: 'Compte bancaire staging',
        type: 'BANK',
        initialBalance: 0,
        currency: 'XOF',
        bankName: 'Test Bank',
        accountNumber: `STAGING-${runId}`,
      },
    });
    const bankId = bank.data.id;
    console.log('STAGING_E2E_STEP:bank-account-created');

    const mobileMoney = await api('/accounts/me', {
      token,
      method: 'POST',
      idempotencyKey: `staging-account-mm-${runId}`,
      body: {
        type: 'MOBILE_MONEY',
        provider: 'test-provider',
        phoneNumber: `+225070000${String(runId).slice(-4)}`,
        initialBalance: 0,
        currency: 'XOF',
      },
    });
    const mobileMoneyId = mobileMoney.data.id;
    console.log('STAGING_E2E_STEP:mobile-money-account-created');

    const beforeMobileTransactions = await getDb()
      .collection('users').doc(uid).collection('mobileMoneyTransactions').get();
    if (!beforeMobileTransactions.empty) {
      throw new Error('Le compte Mobile Money staging a créé un mouvement initial.');
    }

    await api('/transactions', {
      token,
      method: 'POST',
      idempotencyKey: `staging-income-${runId}`,
      body: {
        accountType: 'bank',
        accountId: bankId,
        title: 'Revenu staging',
        type: 'income',
        amount: 1700000,
        category: 'Salaire',
        date: new Date().toISOString(),
      },
    });
    console.log('STAGING_E2E_STEP:income-created');
    await api('/transactions', {
      token,
      method: 'POST',
      idempotencyKey: `staging-expense-${runId}`,
      body: {
        accountType: 'bank',
        accountId: bankId,
        title: 'Dépense staging',
        type: 'expense',
        amount: 200000,
        category: 'Test',
        date: new Date().toISOString(),
      },
    });
    console.log('STAGING_E2E_STEP:expense-created');

    const bankDoc = await getDb().collection('users').doc(uid).collection('accounts').doc(bankId).get();
    const mobileMoneyDoc = await getDb().collection('users').doc(uid).collection('mobileMoneyAccounts').doc(mobileMoneyId).get();
    const bankBalance = Number(bankDoc.data()?.currentBalance || 0);
    const mobileMoneyBalance = Number(mobileMoneyDoc.data()?.currentBalance ?? mobileMoneyDoc.data()?.balance ?? 0);
    if (bankBalance !== 1500000 || mobileMoneyBalance !== 0) {
      throw new Error(`Soldes staging inattendus: bank=${bankBalance}, mobileMoney=${mobileMoneyBalance}.`);
    }

    const subscription = await api('/subscriptions/me', { token });
    if (subscription.data && subscription.data.tier?.toLowerCase() === 'premium') {
      throw new Error('Le nouvel utilisateur staging est Premium sans paiement autorisé.');
    }

    console.log(JSON.stringify({
      project: STAGING_PROJECT_ID,
      userCreated: true,
      bankAccountCreated: true,
      mobileMoneyAccountCreated: true,
      mobileMoneyOpeningTransactions: beforeMobileTransactions.size,
      income: 1700000,
      expense: 200000,
      bankBalance,
      mobileMoneyBalance,
      premiumWithoutPayment: false,
      cleanup: 'pending',
    }, null, 2));
  } finally {
    await cleanup({ uid, email, token });
    console.log(JSON.stringify({ project: STAGING_PROJECT_ID, cleanup: 'completed' }));
  }
}

main().catch((error) => {
  console.error(`STAGING_E2E_FAILED: ${error.message}`);
  process.exitCode = 1;
});

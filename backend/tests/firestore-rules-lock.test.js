const fs = require('fs');
const path = require('path');
const {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} = require('@firebase/rules-unit-testing');
const {
  deleteDoc,
  doc,
  getDoc,
  setDoc,
  updateDoc,
} = require('@firebase/firestore');

const projectId = 'fintrace-green-emulator';
const rulesPath = process.env.FIRESTORE_RULES_PATH
  ? path.resolve(process.env.FIRESTORE_RULES_PATH)
  : path.join(__dirname, '..', '..', 'firestore.rules');
const rules = fs.readFileSync(rulesPath, 'utf8');

let testEnv;
let alice;
let bob;
let charlie;
const rulesEmulatorHost = process.env.FIRESTORE_EMULATOR_HOST;
function parseLoopbackHost(value) {
  if (!value) return null;
  const match = /^(localhost|127\.0\.0\.1):(\d{1,5})$/.exec(value);
  if (!match || Number(match[2]) < 1 || Number(match[2]) > 65535) {
    throw new Error('FIRESTORE_EMULATOR_HOST must be localhost or 127.0.0.1 with a valid port');
  }
  return { host: match[1], port: Number(match[2]) };
}
const emulatorTarget = parseLoopbackHost(rulesEmulatorHost);
const rulesDescribe = emulatorTarget ? describe : describe.skip;

const aliceRule = () => doc(alice.firestore(), 'users/alice/transactionRules/r1');
const bobRule = () => doc(bob.firestore(), 'users/alice/transactionRules/r1');
const aliceNotification = () => doc(alice.firestore(), 'users/alice/notifications/n1');
const bobNotification = () => doc(bob.firestore(), 'users/alice/notifications/n1');
const aliceInvoice = (id = 'i1') =>
  doc(alice.firestore(), `users/alice/invoices/${id}`);
const bobInvoice = () => doc(bob.firestore(), 'users/alice/invoices/i1');
const aliceSettings = (id = 'preferences') =>
  doc(alice.firestore(), `users/alice/settings/${id}`);
const bobSettings = () => doc(bob.firestore(), 'users/alice/settings/preferences');
const aliceUser = () => doc(alice.firestore(), 'users/alice');
const alicePartner = () => doc(alice.firestore(), 'partners/p1');
const aliceApiSubscription = () =>
  doc(alice.firestore(), 'api_subscriptions/api1');

const metadataRule = {
  id: 'r1',
  userId: 'alice',
  name: 'Catégoriser salaire',
  description: 'Règle personnelle',
  targetField: 'category',
  condition: 'equals',
  conditionValue: 'Salaire',
  transactionType: 'income',
  targetCategory: 'Revenus',
  targetTags: ['mensuel'],
  action: 'categorize',
  priority: 1,
  isActive: true,
  notes: 'Métadonnées uniquement',
  createdAt: '2026-10-01T00:00:00.000Z',
  updatedAt: '2026-10-01T00:00:00.000Z',
};

const notification = {
  id: 'n1',
  userId: 'alice',
  type: 'budget',
  severity: 'info',
  title: 'Budget',
  message: 'Budget bientôt atteint',
  description: 'Notification système',
  dataJson: '{}',
  channels: ['in_app'],
  isRead: false,
  createdAt: '2026-10-01T00:00:00.000Z',
  expiresAt: '2026-11-01T00:00:00.000Z',
};

const invoice = {
  id: 'i1',
  userId: 'alice',
  accountId: 'account-1',
  title: 'Facture internet',
  description: 'Abonnement mensuel',
  amount: 15000,
  category: 'services',
  dueDate: '2026-10-15T00:00:00.000Z',
  status: 'PENDING',
  createdAt: '2026-10-01T00:00:00.000Z',
};

const settings = {
  userId: 'alice',
  themeMode: 'system',
  languageCode: 'fr',
  currencyDisplay: 'fcfa',
  dateFormat: 'ddMMyyyy',
  enableBiometric: false,
  enableNotifications: true,
  enableDataBackup: false,
  autoBackup: false,
  autoBackupFrequencyDays: 30,
  enableOfflineMode: true,
  shareAnonymousAnalytics: false,
};

async function seed(pathName, data) {
  await testEnv.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), pathName), data);
  });
}

beforeAll(async () => {
  if (!rulesEmulatorHost) return;
  testEnv = await initializeTestEnvironment({
    projectId,
    firestore: { rules },
  });
  alice = testEnv.authenticatedContext('alice');
  bob = testEnv.authenticatedContext('bob');
  charlie = testEnv.authenticatedContext('charlie');
  await seed('users/alice', {
    uid: 'alice',
    email: 'alice@example.test',
    fullName: 'Alice',
    role: 'user',
    isPremium: false,
    subscription: { status: 'free' },
    permissions: [],
    verificationStatus: 'verified',
    referralCode: 'ALICE',
    esgScore: 72,
    quota: { transactions: 1 },
    createdAt: '2026-10-01T00:00:00.000Z',
    updatedAt: '2026-10-01T00:00:00.000Z',
  });
  await seed('users/alice/transactionRules/r1', metadataRule);
  await seed('users/alice/notifications/n1', notification);
  await seed('users/alice/invoices/i1', invoice);
  await seed('users/alice/settings/preferences', settings);
  await seed('partners/p1', {
    id: 'p1',
    name: 'Partenaire de test',
    isActive: true,
  });
  await seed('api_subscriptions/api1', {
    organizationId: 'org-1',
    status: 'active',
  });
}, 30000);

afterAll(async () => {
  if (testEnv) await testEnv.cleanup();
});

rulesDescribe('transactionRules: owner and metadata contract', () => {
  test('owner can read and another user cannot', async () => {
    await assertSucceeds(getDoc(aliceRule()));
    await assertFails(getDoc(bobRule()));
  });

  test('owner can create with matching userId, foreign owner cannot', async () => {
    await assertSucceeds(
      setDoc(doc(alice.firestore(), 'users/alice/transactionRules/r2'), {
        ...metadataRule,
        id: 'r2',
      }),
    );
    await assertFails(
      setDoc(doc(alice.firestore(), 'users/alice/transactionRules/r3'), {
        ...metadataRule,
        id: 'r3',
        userId: 'bob',
      }),
    );
  });

  test('owner cannot change userId or inject executionCount/server fields', async () => {
    await assertFails(updateDoc(aliceRule(), { userId: 'bob' }));
    await assertFails(updateDoc(aliceRule(), { executionCount: 99 }));
    await assertFails(updateDoc(aliceRule(), { accountId: 'account-1' }));
    await assertFails(updateDoc(aliceRule(), { transactionId: 'tx-1' }));
  });

  test('owner can update metadata only and delete its rule', async () => {
    await assertSucceeds(updateDoc(aliceRule(), { isActive: false }));
    await assertSucceeds(deleteDoc(doc(alice.firestore(), 'users/alice/transactionRules/r2')));
  });
});

rulesDescribe('users: profile allowlist and server-field protection', () => {
  test('owner can read/update profile fields but cannot change auth/server fields', async () => {
    await assertSucceeds(getDoc(aliceUser()));
    await assertSucceeds(updateDoc(aliceUser(), { fullName: 'Alice Updated' }));

    for (const field of [
      'role',
      'isAdmin',
      'isPremium',
      'subscription',
      'permissions',
      'verificationStatus',
      'referralCode',
      'esgScore',
      'quota',
      'email',
    ]) {
      await assertFails(updateDoc(aliceUser(), { [field]: 'tampered' }));
    }
  });

  test('new profile cannot inject server-managed fields or foreign ownership', async () => {
    await assertFails(
      setDoc(doc(charlie.firestore(), 'users/charlie'), {
        uid: 'charlie',
        email: 'charlie@example.test',
        fullName: 'Charlie',
        role: 'admin',
        isPremium: true,
        subscription: { status: 'active' },
        quota: { transactions: 999 },
      }),
    );
    await assertFails(
      setDoc(doc(alice.firestore(), 'users/charlie'), {
        uid: 'charlie',
        email: 'charlie@example.test',
        fullName: 'Charlie',
      }),
    );
  });
});

rulesDescribe('notifications: backend/system generated contract', () => {
  test('owner can read, another user cannot', async () => {
    await assertSucceeds(getDoc(aliceNotification()));
    await assertFails(getDoc(bobNotification()));
  });

  test('client cannot create or delete notifications', async () => {
    await assertFails(
      setDoc(doc(alice.firestore(), 'users/alice/notifications/n2'), {
        ...notification,
        id: 'n2',
      }),
    );
    await assertFails(deleteDoc(aliceNotification()));
  });

  test('owner can update isRead only; ownership and system fields are immutable', async () => {
    await assertSucceeds(updateDoc(aliceNotification(), { isRead: true }));
    await assertFails(updateDoc(aliceNotification(), { userId: 'bob' }));
    await assertFails(updateDoc(aliceNotification(), { severity: 'critical' }));
  });
});

rulesDescribe('partner catalog and administrative ESG isolation', () => {
  test('authenticated users can read the partner catalog but cannot write it', async () => {
    await assertSucceeds(getDoc(alicePartner()));
    await assertSucceeds(getDoc(doc(bob.firestore(), 'partners/p1')));
    await assertFails(
      updateDoc(alicePartner(), { name: 'Tampered partner' }),
    );
  });

  test('legacy ESG/API subscription collections are not client-readable', async () => {
    await assertFails(getDoc(aliceApiSubscription()));
    await assertFails(
      setDoc(aliceApiSubscription(), {
        organizationId: 'org-1',
        status: 'active',
      }),
    );
  });
});

rulesDescribe('invoices and settings: owner allowlists', () => {
  test('invoices are isolated and owner can create with the immutable owner', async () => {
    await assertSucceeds(getDoc(aliceInvoice()));
    await assertFails(getDoc(bobInvoice()));
    await assertSucceeds(
      setDoc(aliceInvoice('i2'), { ...invoice, id: 'i2' }),
    );
    await assertFails(
      setDoc(aliceInvoice('i3'), { ...invoice, id: 'i3', userId: 'bob' }),
    );
  });

  test('invoice owners can update metadata but cannot claim payment', async () => {
    await assertSucceeds(updateDoc(aliceInvoice(), { title: 'Internet fibre' }));
    await assertFails(updateDoc(aliceInvoice(), { userId: 'bob' }));
    await assertFails(updateDoc(aliceInvoice(), { status: 'CANCELLED' }));
    await assertFails(
      updateDoc(aliceInvoice(), {
        status: 'PAID',
        paidAt: '2026-10-02T00:00:00.000Z',
        paymentNote: 'Réglée',
      }),
    );
    await assertSucceeds(deleteDoc(aliceInvoice('i2')));
  });

  test('settings are isolated, owner-bound and limited to preferences', async () => {
    await assertSucceeds(getDoc(aliceSettings()));
    await assertFails(getDoc(bobSettings()));
    await assertSucceeds(updateDoc(aliceSettings(), { languageCode: 'en' }));
    await assertFails(updateDoc(aliceSettings(), { userId: 'bob' }));
    await assertFails(updateDoc(aliceSettings(), { maxOfflineTransactions: 999 }));
    await assertFails(updateDoc(aliceSettings(), { role: 'admin' }));
    await assertSucceeds(
      setDoc(aliceSettings('backup_test'), {
        ...settings,
        backupDate: '2026-10-01T00:00:00.000Z',
      }),
    );
    await assertFails(
      setDoc(aliceSettings('backup_foreign'), {
        ...settings,
        userId: 'bob',
        backupDate: '2026-10-01T00:00:00.000Z',
      }),
    );
  });
});

rulesDescribe('financial collections: client writes are denied', () => {
  const targets = [
    ['users/alice/accounts/a1', { userId: 'alice', currentBalance: 100 }],
    ['users/alice/mobileMoneyAccounts/m1', { userId: 'alice', currentBalance: 100 }],
    ['users/alice/mobileMoneyTransactions/mm1', { userId: 'alice', amount: 10 }],
    ['users/alice/transactions/t1', { userId: 'alice', amount: 10 }],
    ['users/alice/budgets/b1', { userId: 'alice', amount: 10 }],
    ['users/alice/savings_goals/s1', { userId: 'alice', currentAmount: 10 }],
    ['paymentMethods/pm1', { userId: 'alice', type: 'card' }],
    ['subscriptions/sub1', { userId: 'alice', status: 'active' }],
    ['payment_transactions/pay1', { userId: 'alice', amount: 10 }],
    ['cinetpay_transactions/cp1', { userId: 'alice', amount: 10 }],
    ['aiInsights/i1', { userId: 'alice', content: 'fake' }],
    ['financialPredictions/p1', { userId: 'alice', value: 999 }],
  ];

  beforeAll(async () => {
    for (const [pathName, data] of targets) {
      await seed(pathName, data);
    }
  });

  test.each(targets)('%s rejects create/update/delete', async (pathName, data) => {
    const ref = doc(alice.firestore(), pathName);
    await assertFails(setDoc(ref, data));
    await assertFails(updateDoc(ref, { tampered: true }));
    await assertFails(deleteDoc(ref));
  });

  test('owner reads remain available only where explicitly exposed', async () => {
    const readable = targets.filter(([pathName]) =>
      pathName.startsWith('users/alice/') ||
      /^(paymentMethods|subscriptions|payment_transactions|cinetpay_transactions)\//.test(pathName),
    );

    for (const [pathName] of readable) {
      await assertSucceeds(getDoc(doc(alice.firestore(), pathName)));
      await assertFails(getDoc(doc(bob.firestore(), pathName)));
    }

    await assertFails(getDoc(doc(alice.firestore(), 'aiInsights/i1')));
    await assertFails(getDoc(doc(alice.firestore(), 'financialPredictions/p1')));
  });

  test('unlisted and server-only paths deny reads and all client mutations', async () => {
    const deniedPaths = [
      'transactions/global-t1',
      'accounts/global-a1',
      'mobileMoneyAccounts/global-m1',
      'mobileMoneyTransactions/global-mm1',
      'budgets/global-b1',
      'savings_goals/global-s1',
      'paymentTransactions/legacy-p1',
      'userSessions/global-s1',
      'reports/global-r1',
      'exports/global-e1',
      'carbon_footprints/global-c1',
      'api_keys/key1',
      'api_usage/usage1',
      'promo_codes/promo1',
      'esg_benchmarks/global',
      'esg_scores/score1',
      'users/alice/userSessions/session1',
    ];

    for (const pathName of deniedPaths) {
      const ref = doc(alice.firestore(), pathName);
      await assertFails(getDoc(ref));
      await assertFails(setDoc(ref, { userId: 'alice' }));
      await assertFails(updateDoc(ref, { tampered: true }));
      await assertFails(deleteDoc(ref));
    }
  });
});

describe('Firestore lock contract', () => {
  test('loaded rules use deny-by-default and contain no legacy broad mutation', () => {
    expect(rules).toContain('match /{document=**}');
    expect(rules).toContain('allow read, write: if false;');
    expect(rules).not.toContain(
      'allow read, write: if request.auth != null && request.auth.uid == userId;',
    );
  });
});

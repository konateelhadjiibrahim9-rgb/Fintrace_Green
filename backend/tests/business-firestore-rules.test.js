const fs = require('fs');
const path = require('path');
const {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} = require('@firebase/rules-unit-testing');
const { deleteDoc, doc, getDoc, setDoc } = require('@firebase/firestore');

const projectId = 'fintrace-green-emulator';
const rulesPath = process.env.FIRESTORE_RULES_PATH
  ? path.resolve(process.env.FIRESTORE_RULES_PATH)
  : path.join(__dirname, '..', '..', 'firestore.rules');
const rules = fs.readFileSync(rulesPath, 'utf8');
const firestoreEmulatorHost = process.env.FIRESTORE_EMULATOR_HOST;
function parseLoopbackHost(value) {
  if (!value) return null;
  const match = /^(localhost|127\.0\.0\.1):(\d{1,5})$/.exec(value);
  if (!match || Number(match[2]) < 1 || Number(match[2]) > 65535) {
    throw new Error('FIRESTORE_EMULATOR_HOST must be localhost or 127.0.0.1 with a valid port');
  }
  return { host: match[1], port: Number(match[2]) };
}
const emulatorTarget = parseLoopbackHost(firestoreEmulatorHost);
const rulesDescribe = emulatorTarget ? describe : describe.skip;

let env;
let alice;
let bob;
let charlie;

async function seed(pathName, data) {
  await env.withSecurityRulesDisabled((context) =>
    setDoc(doc(context.firestore(), pathName), data),
  );
}

beforeAll(async () => {
  if (!emulatorTarget) return;
  env = await initializeTestEnvironment({ projectId, firestore: { rules } });
  alice = env.authenticatedContext('alice');
  bob = env.authenticatedContext('bob');
  charlie = env.authenticatedContext('charlie');
  await seed('businesses/shop-1', { name: 'Boutique A', ownerUid: 'alice', status: 'active' });
  await seed('businesses/shop-1/members/alice', { uid: 'alice', role: 'owner', status: 'active' });
  await seed('businesses/shop-1/members/bob', { uid: 'bob', role: 'viewer', status: 'active' });
  await seed('businesses/shop-1/members/charlie', { uid: 'charlie', role: 'member', status: 'removed' });
  await seed('businesses/shop-1/cashboxes/cash-1', { name: 'Espèces', status: 'active', currentBalance: 5000 });
  await seed('businesses/shop-1/journalEntries/entry-1', { amount: 5000, entryType: 'income', cashboxId: 'cash-1' });
  await seed('businesses/shop-1/payables/payable-1', { initialAmount: 5000, openAmount: 3000, currency: 'XOF' });
  await seed('businesses/shop-1/payables/payable-1/settlements/settlement-1', { amount: 2000, currency: 'XOF' });
});

afterAll(async () => {
  if (env) await env.cleanup();
});

rulesDescribe('business Firestore access', () => {
  test('active members can read the business and member directory', async () => {
    await assertSucceeds(getDoc(doc(alice.firestore(), 'businesses/shop-1')));
    await assertSucceeds(getDoc(doc(bob.firestore(), 'businesses/shop-1/members/alice')));
    await assertSucceeds(getDoc(doc(alice.firestore(), 'businesses/shop-1/cashboxes/cash-1')));
    await assertSucceeds(getDoc(doc(bob.firestore(), 'businesses/shop-1/journalEntries/entry-1')));
    await assertSucceeds(getDoc(doc(bob.firestore(), 'businesses/shop-1/payables/payable-1')));
    await assertSucceeds(getDoc(doc(alice.firestore(), 'businesses/shop-1/payables/payable-1/settlements/settlement-1')));
  });

  test('non-members and removed members cannot read business data', async () => {
    await assertFails(getDoc(doc(charlie.firestore(), 'businesses/shop-1')));
    await assertFails(getDoc(doc(charlie.firestore(), 'businesses/shop-1/members/alice')));
    await assertFails(getDoc(doc(charlie.firestore(), 'businesses/shop-1/members/charlie')));
    await assertFails(getDoc(doc(charlie.firestore(), 'businesses/shop-1/cashboxes/cash-1')));
    await assertFails(getDoc(doc(charlie.firestore(), 'businesses/shop-1/journalEntries/entry-1')));
    await assertFails(getDoc(doc(charlie.firestore(), 'businesses/shop-1/payables/payable-1')));
    await assertFails(getDoc(doc(charlie.firestore(), 'businesses/shop-1/payables/payable-1/settlements/settlement-1')));
  });

  test('clients cannot create, change roles, or delete business membership', async () => {
    await assertFails(setDoc(doc(alice.firestore(), 'businesses/shop-2'), { name: 'Forgery' }));
    await assertFails(setDoc(doc(alice.firestore(), 'businesses/shop-1/members/eve'), {
      uid: 'eve', role: 'owner', status: 'active',
    }));
    await assertFails(setDoc(doc(bob.firestore(), 'businesses/shop-1/members/bob'), {
      uid: 'bob', role: 'owner', status: 'active',
    }));
    await assertFails(deleteDoc(doc(alice.firestore(), 'businesses/shop-1/members/bob')));
  });

  test('cashbox and journal writes remain backend-only for every client role', async () => {
    await assertFails(setDoc(doc(alice.firestore(), 'businesses/shop-1/cashboxes/cash-2'), {
      name: 'Caisse falsifiée', status: 'active', currentBalance: 999999,
    }));
    await assertFails(setDoc(doc(alice.firestore(), 'businesses/shop-1/journalEntries/entry-2'), {
      entryType: 'income', cashboxId: 'cash-1', amount: 999999,
    }));
    await assertFails(deleteDoc(doc(bob.firestore(), 'businesses/shop-1/journalEntries/entry-1')));
    await assertFails(getDoc(doc(alice.firestore(), 'businesses/shop-1/journalIdempotency/key')));
  });

  test('obligation documents, settlements, and idempotency state remain backend-written', async () => {
    await assertFails(setDoc(doc(alice.firestore(), 'businesses/shop-1/payables/payable-2'), {
      initialAmount: 1000, openAmount: 1000, currency: 'XOF',
    }));
    await assertFails(setDoc(doc(bob.firestore(), 'businesses/shop-1/payables/payable-1/settlements/forged'), {
      amount: 1, currency: 'XOF',
    }));
    await assertFails(getDoc(doc(alice.firestore(), 'businesses/shop-1/obligationSettlementIdempotency/hash')));
    await assertFails(getDoc(doc(alice.firestore(), 'businesses/shop-1/obligationCreateIdempotency/hash')));
  });
});

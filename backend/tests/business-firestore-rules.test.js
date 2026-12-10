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
const rulesDescribe = process.env.FIRESTORE_EMULATOR_HOST ? describe : describe.skip;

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
  if (!process.env.FIRESTORE_EMULATOR_HOST) return;
  env = await initializeTestEnvironment({ projectId, firestore: { rules } });
  alice = env.authenticatedContext('alice');
  bob = env.authenticatedContext('bob');
  charlie = env.authenticatedContext('charlie');
  await seed('businesses/shop-1', { name: 'Boutique A', ownerUid: 'alice', status: 'active' });
  await seed('businesses/shop-1/members/alice', { uid: 'alice', role: 'owner', status: 'active' });
  await seed('businesses/shop-1/members/bob', { uid: 'bob', role: 'viewer', status: 'active' });
  await seed('businesses/shop-1/members/charlie', { uid: 'charlie', role: 'member', status: 'removed' });
});

afterAll(async () => {
  if (env) await env.cleanup();
});

rulesDescribe('business Firestore access', () => {
  test('active members can read the business and member directory', async () => {
    await assertSucceeds(getDoc(doc(alice.firestore(), 'businesses/shop-1')));
    await assertSucceeds(getDoc(doc(bob.firestore(), 'businesses/shop-1/members/alice')));
  });

  test('non-members and removed members cannot read business data', async () => {
    await assertFails(getDoc(doc(charlie.firestore(), 'businesses/shop-1')));
    await assertFails(getDoc(doc(charlie.firestore(), 'businesses/shop-1/members/alice')));
    await assertFails(getDoc(doc(charlie.firestore(), 'businesses/shop-1/members/charlie')));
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
});

const fs = require('fs');
const path = require('path');
const {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} = require('@firebase/rules-unit-testing');
const { getBytes, ref, uploadBytes } = require('firebase/storage');

const projectId = 'fintrace-storage-rules-emulator';
const rules = fs.readFileSync(
  path.join(__dirname, '..', '..', 'storage.rules'),
  'utf8',
);
const storageEmulatorHost = process.env.FIREBASE_STORAGE_EMULATOR_HOST;
const storageDescribe = storageEmulatorHost ? describe : describe.skip;
const userFiles = [
  'profiles/alice/profile.jpg',
  'exports/alice/transactions.json',
  'reports/alice/monthly/report.pdf',
];

describe('Firebase Storage rules contract', () => {
  test('only exposes owner-scoped profile, export and report paths', () => {
    for (const directory of ['profiles', 'exports', 'reports']) {
      expect(rules).toContain(`match /${directory}/{userId}/{allPaths=**}`);
      expect(rules).toContain('allow read, write: if owner(userId);');
    }
    expect(rules).toContain('match /{allPaths=**}');
    expect(rules).toContain('allow read, write: if false;');
  });
});

storageDescribe('Firebase Storage owner access', () => {
  let testEnv;
  let aliceStorage;
  let bobStorage;
  let unauthenticatedStorage;

  beforeAll(async () => {
    const [host, port] = storageEmulatorHost.split(':');
    testEnv = await initializeTestEnvironment({
      projectId,
      storage: {
        host,
        port: Number(port || 9199),
        rules,
      },
    });
    aliceStorage = testEnv.authenticatedContext('alice').storage();
    bobStorage = testEnv.authenticatedContext('bob').storage();
    unauthenticatedStorage = testEnv.unauthenticatedContext().storage();
  }, 30000);

  afterAll(async () => {
    if (testEnv) await testEnv.cleanup();
  });

  test.each(userFiles)('%s is writable and readable only by its owner', async (filePath) => {
    const aliceFile = ref(aliceStorage, filePath);
    await assertSucceeds(uploadBytes(aliceFile, Buffer.from('test')));
    await assertSucceeds(getBytes(aliceFile));
    await assertFails(uploadBytes(ref(bobStorage, filePath), Buffer.from('other')));
    await assertFails(getBytes(ref(bobStorage, filePath)));
    await assertFails(getBytes(ref(unauthenticatedStorage, filePath)));
  });

  test('unlisted paths remain inaccessible', async () => {
    await assertFails(
      uploadBytes(ref(aliceStorage, 'misc/alice/file.txt'), Buffer.from('test')),
    );
  });
});

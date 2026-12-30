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
function parseLoopbackHost(value, variable) {
  if (!value) return null;
  const match = /^(localhost|127\.0\.0\.1):(\d{1,5})$/.exec(value);
  if (!match || Number(match[2]) < 1 || Number(match[2]) > 65535) {
    throw new Error(`${variable} must be localhost or 127.0.0.1 with a valid port`);
  }
  return { host: match[1], port: Number(match[2]) };
}
const emulatorTarget = parseLoopbackHost(storageEmulatorHost, 'FIREBASE_STORAGE_EMULATOR_HOST');
const storageDescribe = emulatorTarget ? describe : describe.skip;
const userFiles = [
  'profiles/alice/profile.jpg',
  'exports/alice/transactions.json',
  'reports/alice/monthly/report.pdf',
];

describe('Firebase Storage rules contract', () => {
  test('only exposes owner-scoped profile, export and report paths', () => {
    for (const directory of ['profiles', 'exports', 'reports']) {
      expect(rules).toContain(`match /${directory}/{userId}/{allPaths=**}`);
      expect(rules).toContain('allow read: if owner(userId);');
      expect(rules).toContain('request.resource.contentType.matches');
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
    testEnv = await initializeTestEnvironment({
      projectId,
      storage: {
        host: emulatorTarget.host,
        port: emulatorTarget.port,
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
    const contentType = filePath.endsWith('.jpg') ? 'image/jpeg'
      : filePath.endsWith('.json') ? 'application/json' : 'application/pdf';
    await assertSucceeds(uploadBytes(aliceFile, Buffer.from('test'), { contentType }));
    await assertSucceeds(getBytes(aliceFile));
    await assertFails(uploadBytes(ref(bobStorage, filePath), Buffer.from('other')));
    await assertFails(getBytes(ref(bobStorage, filePath)));
    await assertFails(getBytes(ref(unauthenticatedStorage, filePath)));
  });

  test('rejects oversized profile image', async () => {
    const bytes = new Uint8Array(5 * 1024 * 1024);
    await assertFails(uploadBytes(ref(aliceStorage, 'profiles/alice/large.png'), bytes,
      { contentType: 'image/png' }));
  });

  test.each([
    ['profiles/alice/wrong.txt', 'text/plain'],
    ['exports/alice/wrong.bin', 'application/octet-stream'],
    ['reports/alice/wrong.txt', 'text/plain'],
  ])('rejects disallowed MIME for %s', async (filePath, contentType) => {
    await assertFails(uploadBytes(ref(aliceStorage, filePath), Buffer.from('test'), { contentType }));
  });

  test('unlisted paths remain inaccessible', async () => {
    await assertFails(
      uploadBytes(ref(aliceStorage, 'misc/alice/file.txt'), Buffer.from('test')),
    );
  });
});

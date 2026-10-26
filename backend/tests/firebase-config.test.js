describe('Firebase configuration safety', () => {
  const productionProjectId = 'fintrace-green-pro';
  const isolatedEnvironmentKeys = [
    'FINTRACE_ENV',
    'FIREBASE_PROJECT_ID',
    'FIRESTORE_EMULATOR_HOST',
    'FIREBASE_AUTH_EMULATOR_HOST',
  ];
  const originalEnvironment = new Map();

  beforeEach(() => {
    for (const key of isolatedEnvironmentKeys) {
      originalEnvironment.set(key, process.env[key]);
      delete process.env[key];
    }
  });

  afterEach(() => {
    jest.resetModules();
    for (const key of isolatedEnvironmentKeys) {
      const value = originalEnvironment.get(key);
      if (value === undefined) {
        delete process.env[key];
      } else {
        process.env[key] = value;
      }
    }
    originalEnvironment.clear();
  });

  test('refuses a test backend without an explicit isolated project', () => {
    process.env.NODE_ENV = 'test';
    process.env.FINTRACE_ENV = 'test';
    const firebaseConfig = require('../src/config/firebase');

    expect(() => firebaseConfig.getFirebaseCredentialConfiguration()).toThrow(
      /environnement de test exige FIREBASE_PROJECT_ID dédié/,
    );
  });

  test('refuses the production project in test mode before reading credentials', () => {
    process.env.NODE_ENV = 'test';
    process.env.FINTRACE_ENV = 'test';
    process.env.FIREBASE_PROJECT_ID = productionProjectId;
    const firebaseConfig = require('../src/config/firebase');

    expect(() => firebaseConfig.getFirebaseCredentialConfiguration()).toThrow(
      /environnement de test exige FIREBASE_PROJECT_ID dédié/,
    );
  });

  test('does not accept production service-account metadata in test mode', () => {
    const firebaseConfig = require('../src/config/firebase');

    expect(() =>
      firebaseConfig.assertTestProjectIsolated(
        'fintrace-green-emulator',
        productionProjectId,
      )
    ).toThrow(
      /credentials locaux doivent correspondre au projet Firebase de test/,
    );
  });

  test('fails closed when test mode is not routed to the Emulator Suite', () => {
    process.env.NODE_ENV = 'test';
    process.env.FINTRACE_ENV = 'test';
    process.env.FIREBASE_PROJECT_ID = 'fintrace-green-emulator';
    const firebaseConfig = require('../src/config/firebase');

    expect(() => firebaseConfig.getFirebaseCredentialConfiguration()).toThrow(
      /backend de test doit utiliser Firebase Local Emulator Suite/,
    );
  });
});

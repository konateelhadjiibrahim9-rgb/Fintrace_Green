const { createFakeDb } = require('../../tests/helpers/fakeFirestore');

jest.mock('firebase-admin', () => ({}));
jest.mock('../utils/logger', () => ({ info: jest.fn(), warn: jest.fn(), error: jest.fn(), debug: jest.fn() }));

const otpService = require('./otp.service');
const { hashCode } = require('../utils/otpSecurity');

const SECRET = 'test-secret-with-more-than-16-chars';

function setup() {
  const db = createFakeDb();
  otpService.db = db;
  otpService.auth = { updateUser: jest.fn().mockResolvedValue(undefined) };
  return db;
}

async function startSession(db, userId = 'user-1') {
  await db.collection('users').doc(userId).set({ emailVerified: false });
  return otpService.createVerificationSession(userId, 'email', `${userId}@fintrace.ci`);
}

beforeEach(() => {
  process.env.OTP_HMAC_SECRET = SECRET;
});

describe('OTP storage', () => {
  test('stores only an HMAC of the code, never the code', async () => {
    const db = setup();
    const session = await startSession(db);
    const stored = db.store.get(`otpSessions/${session.sessionId}`);

    expect(stored.otp).toBeUndefined();
    expect(stored.otpHash).toBe(hashCode(session.sessionId, session.otp));
    expect(JSON.stringify(stored)).not.toContain(session.otp);
  });

  test('generates 6-digit numeric codes, zero-padded', async () => {
    const db = setup();
    const session = await startSession(db);
    expect(session.otp).toMatch(/^\d{6}$/);
  });

  test('refuses to create a code when OTP_HMAC_SECRET is missing', async () => {
    const db = setup();
    delete process.env.OTP_HMAC_SECRET;
    await expect(startSession(db)).rejects.toMatchObject({ statusCode: 500, code: 'OTP_CREATION_ERROR' });
  });
});

describe('OTP verification', () => {
  test('accepts the right code and marks the user verified', async () => {
    const db = setup();
    const session = await startSession(db);
    const result = await otpService.verifyOTP(session.sessionId, session.otp);

    expect(result).toMatchObject({ success: true, userId: 'user-1' });
    expect(db.store.get('users/user-1').emailVerified).toBe(true);
  });

  test('counts a wrong attempt (the increment must persist) and locks after 3', async () => {
    const db = setup();
    const session = await startSession(db);
    const wrong = session.otp === '000000' ? '111111' : '000000';

    for (let i = 1; i <= 3; i += 1) {
      await expect(otpService.verifyOTP(session.sessionId, wrong)).rejects.toMatchObject({ code: 'OTP_INVALID' });
      expect(db.store.get(`otpSessions/${session.sessionId}`).attempts).toBe(i);
    }

    // Même le BON code est refusé une fois la limite atteinte
    await expect(otpService.verifyOTP(session.sessionId, session.otp)).rejects.toMatchObject({ code: 'OTP_MAX_ATTEMPTS' });
    expect(db.store.get('users/user-1').emailVerified).toBe(false);
  });

  test('rejects an expired session', async () => {
    const db = setup();
    const session = await startSession(db);
    const ref = `otpSessions/${session.sessionId}`;
    db.store.set(ref, { ...db.store.get(ref), expiresAt: new Date(Date.now() - 1000).toISOString() });

    await expect(otpService.verifyOTP(session.sessionId, session.otp)).rejects.toMatchObject({ code: 'OTP_EXPIRED' });
  });

  test('a resent code invalidates the previous one', async () => {
    const db = setup();
    const first = await startSession(db);
    const second = await otpService.resendOTP(first.sessionId);

    await expect(otpService.verifyOTP(first.sessionId, first.otp)).rejects.toMatchObject({ code: 'OTP_SESSION_REPLACED' });
    await expect(otpService.verifyOTP(second.sessionId, second.otp)).resolves.toMatchObject({ success: true });
  });

  test('still accepts a legacy plaintext session during the transition', async () => {
    const db = setup();
    await db.collection('users').doc('user-1').set({});
    await db.collection('otpSessions').doc('legacy').set({
      userId: 'user-1', otp: '123456', method: 'email', contact: 'a@b.ci', attempts: 0,
      maxAttempts: 3, verified: false, status: 'pending',
      expiresAt: new Date(Date.now() + 60000).toISOString(),
    });
    await expect(otpService.verifyOTP('legacy', '123456')).resolves.toMatchObject({ success: true });
  });
});

describe('OTP rate limiting', () => {
  test('refuses the 6th code requested by the same user within the window', async () => {
    const db = setup();
    await db.collection('users').doc('user-1').set({});
    for (let i = 0; i < 5; i += 1) {
      await otpService.createVerificationSession('user-1', 'email', `target${i}@fintrace.ci`);
    }
    await expect(otpService.createVerificationSession('user-1', 'email', 'another@fintrace.ci'))
      .rejects.toMatchObject({ statusCode: 429, code: 'OTP_RATE_LIMITED' });
  });

  test('refuses flooding one recipient from several accounts', async () => {
    const db = setup();
    for (let i = 0; i < 5; i += 1) {
      await otpService.createVerificationSession(`attacker-${i}`, 'sms', '+2250700000001');
    }
    await expect(otpService.createVerificationSession('attacker-9', 'sms', '+2250700000001'))
      .rejects.toMatchObject({ statusCode: 429 });
  });
});

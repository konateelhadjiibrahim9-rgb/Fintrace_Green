jest.mock('firebase-admin', () => ({
  messaging: jest.fn(),
  firestore: Object.assign(jest.fn(), {
    FieldValue: {
      delete: jest.fn(() => 'DELETE_FIELD'),
      serverTimestamp: jest.fn(() => 'SERVER_TIMESTAMP'),
    },
  }),
}));

jest.mock('../utils/logger', () => ({
  info: jest.fn(),
  warn: jest.fn(),
  error: jest.fn(),
}));

const admin = require('firebase-admin');
const PushNotificationService = require('./pushNotificationService');

describe('PushNotificationService invalid-token cleanup', () => {
  let firestore;
  let messaging;
  let transaction;
  let userRef;

  beforeEach(() => {
    jest.clearAllMocks();

    messaging = { send: jest.fn() };
    transaction = {
      get: jest.fn(),
      update: jest.fn(),
    };
    userRef = { get: jest.fn() };
    firestore = {
      collection: jest.fn(() => ({
        doc: jest.fn(() => userRef),
      })),
      runTransaction: jest.fn((callback) => callback(transaction)),
    };

    admin.messaging.mockReturnValue(messaging);
    admin.firestore.mockReturnValue(firestore);
  });

  test('removes the invalid token when it is still current', async () => {
    const invalidToken = 'invalid-token';
    userRef.get.mockResolvedValue({
      exists: true,
      data: () => ({ fcmToken: invalidToken }),
    });
    transaction.get.mockResolvedValue({
      exists: true,
      data: () => ({ fcmToken: invalidToken }),
    });
    messaging.send.mockRejectedValue({
      code: 'messaging/registration-token-not-registered',
    });

    const service = new PushNotificationService();
    await expect(
      service.sendToUser('user-1', { title: 'Title', body: 'Body' }),
    ).resolves.toBe(false);

    expect(transaction.update).toHaveBeenCalledWith(userRef, {
      fcmToken: 'DELETE_FIELD',
    });
  });

  test('preserves a token refreshed after the notification lookup', async () => {
    userRef.get.mockResolvedValue({
      exists: true,
      data: () => ({ fcmToken: 'invalid-token' }),
    });
    transaction.get.mockResolvedValue({
      exists: true,
      data: () => ({ fcmToken: 'refreshed-token' }),
    });
    messaging.send.mockRejectedValue({
      code: 'messaging/registration-token-not-registered',
    });

    const service = new PushNotificationService();
    await service.sendToUser('user-1', { title: 'Title', body: 'Body' });

    expect(transaction.update).not.toHaveBeenCalled();
  });
});

const {
  buildNotificationDocument,
  createNotification,
  normalizeNotificationInput,
} = require('./notification.service');
const { getDb } = require('../config/firebase');

jest.mock('../config/firebase', () => ({
  getDb: jest.fn(),
}));

describe('notification service server-owned contract', () => {
  test('normalizes the client allowlist and rejects server-owned fields', () => {
    const normalized = normalizeNotificationInput({
      type: 'budgetWarning',
      title: ' Budget ',
      message: ' Limite proche ',
      dataJson: { budgetId: 'b1' },
      channels: ['inApp', 'inApp'],
    });

    expect(normalized).toEqual({
      type: 'budgetWarning',
      title: 'Budget',
      message: 'Limite proche',
      dataJson: { budgetId: 'b1' },
      channels: ['inApp'],
    });
    expect(() => normalizeNotificationInput({
      type: 'systemNotification',
      title: 'x',
      message: 'y',
      channels: ['inApp'],
      userId: 'other-user',
    })).toThrow('Les champs réservés au serveur sont interdits');
    expect(() => normalizeNotificationInput({
      type: 'systemNotification',
      title: 'x',
      message: 'y',
      channels: ['inApp'],
      severity: 'critical',
    })).toThrow('Les champs réservés au serveur sont interdits');
  });

  test('derives ownership, severity, read state and expiry on the server', () => {
    const now = new Date('2026-10-01T00:00:00.000Z');
    const document = buildNotificationDocument('alice', {
      type: 'systemNotification',
      title: 'Information',
      message: 'Message',
      channels: ['inApp'],
    }, now);

    expect(document.userId).toBe('alice');
    expect(document.severity).toBe('info');
    expect(document.isRead).toBe(false);
    expect(document.expiresAt).toEqual(new Date('2026-10-08T00:00:00.000Z'));
    expect(document.createdAt).toBeDefined();
    expect(document).not.toHaveProperty('id');
  });

  test('does not allow reserved fields nested in client metadata', () => {
    expect(() => normalizeNotificationInput({
      type: 'transactionAlert',
      title: 'x',
      message: 'y',
      channels: ['inApp'],
      dataJson: { nested: { expiresAt: 'tampered' } },
    })).toThrow('Le champ système dataJson.nested.expiresAt est réservé au serveur');
  });

  test('persists under the authenticated user path and returns the generated id', async () => {
    const set = jest.fn().mockResolvedValue(undefined);
    const doc = jest.fn(() => ({ id: 'server-id', set }));
    const notifications = { doc };
    const user = { collection: jest.fn(() => notifications) };
    getDb.mockReturnValue({ collection: jest.fn(() => ({ doc: jest.fn(() => user) })) });

    await expect(createNotification('alice', {
      type: 'transactionAlert',
      title: 'Transaction',
      message: 'Reçu',
      channels: ['inApp'],
    })).resolves.toEqual({ notificationId: 'server-id' });

    expect(getDb().collection).toHaveBeenCalledWith('users');
    expect(set).toHaveBeenCalledWith(expect.objectContaining({
      userId: 'alice',
      severity: 'info',
      isRead: false,
    }));
  });
});

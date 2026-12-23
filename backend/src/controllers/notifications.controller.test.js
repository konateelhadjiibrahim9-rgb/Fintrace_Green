const notificationService = require('../services/notification.service');
const controller = require('./notifications.controller');

jest.mock('../services/notification.service', () => ({
  createNotification: jest.fn(),
}));

describe('notifications controller authentication boundary', () => {
  test('rejects requests without a server-authenticated UID', async () => {
    const next = jest.fn();
    await controller.createNotification({ body: {} }, {}, next);

    expect(next).toHaveBeenCalledWith(expect.objectContaining({
      statusCode: 401,
      code: 'AUTH_REQUIRED',
    }));
    expect(notificationService.createNotification).not.toHaveBeenCalled();
  });

  test('uses the token UID and never accepts a client owner field', async () => {
    notificationService.createNotification.mockResolvedValue({ notificationId: 'n1' });
    const res = { status: jest.fn().mockReturnThis(), json: jest.fn() };
    const next = jest.fn();
    const body = {
      type: 'transactionAlert',
      title: 'Transaction',
      message: 'Reçu',
      channels: ['inApp'],
    };

    await controller.createNotification({ user: { uid: 'alice' }, body }, res, next);

    expect(next).not.toHaveBeenCalled();
    expect(notificationService.createNotification).toHaveBeenCalledWith('alice', body);
    expect(res.status).toHaveBeenCalledWith(201);
    expect(res.json).toHaveBeenCalledWith({
      success: true,
      data: { notificationId: 'n1' },
    });
  });
});

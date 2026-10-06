const notificationService = require('../services/notification.service');
const { AppError } = require('../middleware/errorHandler');

exports.createNotification = async (req, res, next) => {
  try {
    const uid = req.user?.uid;
    if (!uid) {
      throw new AppError('Token Firebase requis', 401, 'AUTH_REQUIRED');
    }

    const data = await notificationService.createNotification(uid, req.body || {});
    res.status(201).json({ success: true, data });
  } catch (error) {
    next(error);
  }
};

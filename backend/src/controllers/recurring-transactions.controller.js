const recurringTransactionService = require('../services/recurring-transaction.service');

exports.create = async (req, res, next) => {
  try {
    const result = await recurringTransactionService.create(req.user.uid, req.body || {});
    res.status(201).json({ success: true, data: result });
  } catch (error) {
    next(error);
  }
};

exports.update = async (req, res, next) => {
  try {
    const result = await recurringTransactionService.update(
      req.user.uid,
      req.params.id,
      req.body || {},
    );
    res.json({ success: true, data: result });
  } catch (error) {
    next(error);
  }
};

exports.remove = async (req, res, next) => {
  try {
    const result = await recurringTransactionService.remove(req.user.uid, req.params.id);
    res.json({ success: true, data: result });
  } catch (error) {
    next(error);
  }
};

exports.markExecuted = async (req, res, next) => {
  try {
    const result = await recurringTransactionService.markExecuted(
      req.user.uid,
      req.params.id,
      req.body?.remainingCount,
    );
    res.json({ success: true, data: result });
  } catch (error) {
    next(error);
  }
};

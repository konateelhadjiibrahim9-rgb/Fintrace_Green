const accountService = require('../services/account.service');

function idempotencyKey(req) {
  return req.get('Idempotency-Key') || req.body?.idempotencyKey;
}

exports.createCurrentUserAccount = async (req, res, next) => {
  try {
    const result = await accountService.createUserAccount(req.user.uid, {
      ...req.body,
      idempotencyKey: idempotencyKey(req),
    });
    res.status(201).json({ success: true, data: result });
  } catch (error) {
    next(error);
  }
};

exports.updateCurrentUserAccount = async (req, res, next) => {
  try {
    const result = await accountService.updateUserAccount(req.user.uid, req.params.accountId, {
      ...req.body,
      idempotencyKey: idempotencyKey(req),
    });
    res.json({ success: true, data: result });
  } catch (error) {
    next(error);
  }
};

exports.deleteCurrentUserAccount = async (req, res, next) => {
  try {
    const result = await accountService.deleteUserAccount(
      req.user.uid,
      req.params.accountId,
      idempotencyKey(req),
    );
    res.json({ success: true, data: result });
  } catch (error) {
    next(error);
  }
};

exports.resetCurrentUserFinancialData = async (req, res, next) => {
  try {
    const result = await accountService.resetUserFinancialData(req.user.uid);
    res.json({ success: true, data: result });
  } catch (error) {
    next(error);
  }
};

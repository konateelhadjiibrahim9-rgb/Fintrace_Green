const savingsGoalService = require('../services/savings-goal.service');

function idempotencyKey(req) {
  return req.get('Idempotency-Key') || req.body?.idempotencyKey;
}

exports.create = async (req, res, next) => {
  try {
    const data = await savingsGoalService.createGoal(req.user.uid, {
      ...req.body,
      idempotencyKey: idempotencyKey(req),
    });
    res.status(201).json({ success: true, data });
  } catch (error) {
    next(error);
  }
};

exports.update = async (req, res, next) => {
  try {
    const data = await savingsGoalService.updateGoal(req.user.uid, req.params.goalId, {
      ...req.body,
      idempotencyKey: idempotencyKey(req),
    });
    res.json({ success: true, data });
  } catch (error) {
    next(error);
  }
};

exports.remove = async (req, res, next) => {
  try {
    const data = await savingsGoalService.deleteGoal(req.user.uid, req.params.goalId, idempotencyKey(req));
    res.json({ success: true, data });
  } catch (error) {
    next(error);
  }
};

exports.createContribution = async (req, res, next) => {
  try {
    const data = await savingsGoalService.createContribution(req.user.uid, req.params.goalId, {
      ...req.body,
      idempotencyKey: idempotencyKey(req),
    });
    res.status(201).json({ success: true, data });
  } catch (error) {
    next(error);
  }
};

exports.updateContribution = async (req, res, next) => {
  try {
    const data = await savingsGoalService.updateContribution(req.user.uid, req.params.contributionId, {
      ...req.body,
      idempotencyKey: idempotencyKey(req),
    });
    res.json({ success: true, data });
  } catch (error) {
    next(error);
  }
};

exports.deleteContribution = async (req, res, next) => {
  try {
    const data = await savingsGoalService.deleteContribution(req.user.uid, req.params.contributionId, {
      ...req.body,
      idempotencyKey: idempotencyKey(req),
    });
    res.json({ success: true, data });
  } catch (error) {
    next(error);
  }
};

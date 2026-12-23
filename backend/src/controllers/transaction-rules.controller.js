const transactionRuleService = require('../services/transaction-rule.service');

exports.incrementExecutionCount = async (req, res, next) => {
  try {
    const result = await transactionRuleService.incrementExecutionCount(
      req.user.uid,
      req.params.id,
    );
    res.json({ success: true, data: result });
  } catch (error) {
    next(error);
  }
};

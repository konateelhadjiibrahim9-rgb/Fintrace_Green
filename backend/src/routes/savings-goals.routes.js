const express = require('express');
const controller = require('../controllers/savings-goals.controller');
const { authenticateUser } = require('../middleware/auth');

const router = express.Router();
router.use(authenticateUser);

router.post('/', controller.create);
router.put('/:goalId', controller.update);
router.delete('/:goalId', controller.remove);
router.post('/:goalId/contributions', controller.createContribution);
router.put('/contributions/:contributionId', controller.updateContribution);
router.delete('/contributions/:contributionId', controller.deleteContribution);

module.exports = router;

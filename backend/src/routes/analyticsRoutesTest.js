const express = require('express');
const router = express.Router();

// Routes de test sans authentification (pour debug uniquement)
router.get('/dashboard', (req, res) => {
  res.json({
    success: true,
    data: {
      message: 'Test dashboard - utilisez /api/counters/dashboard pour les compteurs automatiques'
    }
  });
});

router.get('/esg', (req, res) => res.json({ success: true, data: { message: 'ESG test - à implémenter' } }));
router.get('/transactions', (req, res) => res.json({ success: true, data: { message: 'Transaction test - à implémenter' } }));
router.get('/recommendations', (req, res) => res.json({ success: true, data: { message: 'Recommendation test - à implémenter' } }));

module.exports = router;

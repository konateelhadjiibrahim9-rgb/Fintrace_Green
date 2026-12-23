const { getDb } = require('../config/firebase');

async function checkReadiness(req, res) {
  try {
    // A non-existent sentinel read is enough to prove Firestore connectivity;
    // it does not create or alter production/staging data.
    await getDb().collection('_health_check').doc('readiness').get();
    return res.status(200).json({ status: 'ready', dependencies: { firestore: 'ok' } });
  } catch (_) {
    // Do not expose SDK errors, project metadata, or credential details.
    return res.status(503).json({ status: 'unavailable', dependencies: { firestore: 'unavailable' } });
  }
}

module.exports = { checkReadiness };

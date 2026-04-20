const express = require('express');
const { getSyncStatus, syncWithServer } = require('../controllers/sync.controller');
const { requireAuth } = require('../middleware/auth.middleware');

const router = express.Router();

router.use(requireAuth);

router.get('/status', getSyncStatus);
router.post('/run', syncWithServer);

module.exports = router;

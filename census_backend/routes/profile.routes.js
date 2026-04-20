const express = require('express');
const { getProfile } = require('../controllers/profile.controller');
const { requireAuth } = require('../middleware/auth.middleware');

const router = express.Router();

router.use(requireAuth);

router.get('/', getProfile);

module.exports = router;

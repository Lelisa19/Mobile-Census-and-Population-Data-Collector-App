const express = require('express');
const authRoutes = require('../auth.routes');
const householdRoutes = require('../household.routes');
const syncRoutes = require('../sync.routes');
const profileRoutes = require('../profile.routes');
const adminRoutes = require('../admin.routes');

const router = express.Router();

router.use('/auth', authRoutes);
router.use('/households', householdRoutes);
router.use('/sync', syncRoutes);
router.use('/profile', profileRoutes);
router.use('/admin', adminRoutes);

module.exports = router;

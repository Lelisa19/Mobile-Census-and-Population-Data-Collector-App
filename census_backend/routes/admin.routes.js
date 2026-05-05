const express = require('express');
const { 
  getAdminStats, 
  listEnumerators, 
  updateAssignment, 
  getRealTimeMonitoring 
} = require('../controllers/admin.controller');
const { requireAuth, requireRole } = require('../middleware/auth.middleware');

const router = express.Router();

router.use(requireAuth);
router.use(requireRole(['Admin', 'Supervisor']));

router.get('/stats', getAdminStats);
router.get('/enumerators', listEnumerators);
router.patch('/assignment', updateAssignment);
router.get('/monitoring', getRealTimeMonitoring);
router.get('/households', listAllHouseholds);
router.delete('/households/:id', deleteHouseholdAdmin);
router.get('/demographics', getDemographics);
router.get('/export', exportData);

module.exports = router;

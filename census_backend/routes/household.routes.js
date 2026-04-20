const express = require('express');
const {
  createHousehold,
  listHouseholds,
  getHousehold,
  updateHousehold,
  deleteHousehold,
  addMember,
  dashboardStats,
} = require('../controllers/household.controller');
const { requireAuth } = require('../middleware/auth.middleware');

const router = express.Router();

router.use(requireAuth);

router.get('/dashboard/stats', dashboardStats);
router.get('/', listHouseholds);
router.post('/', createHousehold);
router.get('/:id', getHousehold);
router.patch('/:id', updateHousehold);
router.delete('/:id', deleteHousehold);
router.post('/:id/members', addMember);

module.exports = router;

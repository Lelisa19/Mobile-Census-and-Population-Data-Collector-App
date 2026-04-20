const Household = require('../models/Household');

async function createHousehold(req, res, next) {
  try {
    const payload = {
      ...req.body,
      createdBy: req.user.userId,
      status: req.body.status || 'pending',
    };
    const doc = await Household.create(payload);
    return res.status(201).json(doc);
  } catch (error) {
    return next(error);
  }
}

async function listHouseholds(req, res, next) {
  try {
    const docs = await Household.find({ createdBy: req.user.userId }).sort({ createdAt: -1 });
    return res.status(200).json({
      total: docs.length,
      records: docs.map((h) => ({
        id: h._id,
        householdId: h.householdId,
        villageArea: h.villageArea,
        familySize: h.familySize,
        membersCount: h.members.length || h.familySize,
        status: h.status,
        updatedAt: h.updatedAt,
      })),
    });
  } catch (error) {
    return next(error);
  }
}

async function getHousehold(req, res, next) {
  try {
    const doc = await Household.findOne({
      _id: req.params.id,
      createdBy: req.user.userId,
    });
    if (!doc) {
      const err = new Error('Household not found');
      err.statusCode = 404;
      throw err;
    }
    return res.status(200).json(doc);
  } catch (error) {
    return next(error);
  }
}

async function updateHousehold(req, res, next) {
  try {
    const doc = await Household.findOneAndUpdate(
      { _id: req.params.id, createdBy: req.user.userId },
      req.body,
      { new: true, runValidators: true }
    );
    if (!doc) {
      const err = new Error('Household not found');
      err.statusCode = 404;
      throw err;
    }
    return res.status(200).json(doc);
  } catch (error) {
    return next(error);
  }
}

async function deleteHousehold(req, res, next) {
  try {
    const deleted = await Household.findOneAndDelete({
      _id: req.params.id,
      createdBy: req.user.userId,
    });
    if (!deleted) {
      const err = new Error('Household not found');
      err.statusCode = 404;
      throw err;
    }
    return res.status(200).json({ message: 'Household deleted' });
  } catch (error) {
    return next(error);
  }
}

async function addMember(req, res, next) {
  try {
    const household = await Household.findOne({
      _id: req.params.id,
      createdBy: req.user.userId,
    });
    if (!household) {
      const err = new Error('Household not found');
      err.statusCode = 404;
      throw err;
    }

    household.members.push(req.body);
    household.familySize = household.members.length;
    await household.save();

    return res.status(201).json(household);
  } catch (error) {
    return next(error);
  }
}

async function dashboardStats(req, res, next) {
  try {
    const baseQuery = { createdBy: req.user.userId };
    const [totalHouseholds, pendingSync, latestRecord] = await Promise.all([
      Household.countDocuments(baseQuery),
      Household.countDocuments({ ...baseQuery, status: 'pending' }),
      Household.findOne(baseQuery).sort({ updatedAt: -1 }),
    ]);

    return res.status(200).json({
      totalHouseholds,
      pendingSync,
      assignedArea: 'Zone 3-A',
      latestHouseholdId: latestRecord?.householdId || null,
    });
  } catch (error) {
    return next(error);
  }
}

module.exports = {
  createHousehold,
  listHouseholds,
  getHousehold,
  updateHousehold,
  deleteHousehold,
  addMember,
  dashboardStats,
};

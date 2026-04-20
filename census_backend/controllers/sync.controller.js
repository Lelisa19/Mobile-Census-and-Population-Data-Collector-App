const Household = require('../models/Household');

async function getSyncStatus(req, res, next) {
  try {
    const baseQuery = { createdBy: req.user.userId };
    const [pendingCount, syncedCount] = await Promise.all([
      Household.countDocuments({ ...baseQuery, status: 'pending' }),
      Household.countDocuments({ ...baseQuery, status: 'synced' }),
    ]);

    return res.status(200).json({
      connectionStatus: 'Online',
      pendingRecords: pendingCount,
      totalSynced: syncedCount,
      serverStatus: 'Active',
      lastSync: new Date().toISOString(),
    });
  } catch (error) {
    return next(error);
  }
}

async function syncWithServer(req, res, next) {
  try {
    const result = await Household.updateMany(
      { createdBy: req.user.userId, status: 'pending' },
      { $set: { status: 'synced' } }
    );

    return res.status(200).json({
      message: 'Sync completed',
      syncedCount: result.modifiedCount,
      syncedAt: new Date().toISOString(),
    });
  } catch (error) {
    return next(error);
  }
}

module.exports = {
  getSyncStatus,
  syncWithServer,
};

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
    const { households } = req.body;
    if (!households || !Array.isArray(households)) {
      const err = new Error('Invalid sync payload: "households" array required');
      err.statusCode = 400;
      throw err;
    }

    const results = {
      created: 0,
      updated: 0,
      ignored: 0,
      errors: [],
    };

    for (const clientData of households) {
      try {
        const { householdId, version, ...rest } = clientData;
        
        // Find existing record by householdId (client-side UUID)
        let serverDoc = await Household.findOne({ householdId, createdBy: req.user.userId });

        if (!serverDoc) {
          // New record from client
          await Household.create({
            ...rest,
            householdId,
            version: version || 1,
            createdBy: req.user.userId,
            status: 'synced',
          });
          results.created++;
        } else {
          // Existing record, check version
          const serverVersion = serverDoc.version || 0;
          const clientVersion = version || 0;

          if (clientVersion > serverVersion) {
            // Client has newer data
            Object.assign(serverDoc, rest);
            serverDoc.version = clientVersion;
            serverDoc.status = 'synced';
            await serverDoc.save();
            results.updated++;
          } else {
            // Server has same or newer data, ignore client's older version
            results.ignored++;
          }
        }
      } catch (error) {
        results.errors.push({
          householdId: clientData.householdId,
          message: error.message,
        });
      }
    }

    // Also update any remaining 'pending' status for this user (legacy)
    await Household.updateMany(
      { createdBy: req.user.userId, status: 'pending' },
      { $set: { status: 'synced' } }
    );

    return res.status(200).json({
      message: 'Sync completed',
      ...results,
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

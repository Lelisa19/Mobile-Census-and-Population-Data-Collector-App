const User = require('../models/User');
const Household = require('../models/Household');

async function getAdminStats(req, res, next) {
  try {
    const [totalEnumerators, totalHouseholds, pendingSync, syncedCount] = await Promise.all([
      User.countDocuments({ role: 'Field Enumerator' }),
      Household.countDocuments({}),
      Household.countDocuments({ status: 'pending' }),
      Household.countDocuments({ status: 'synced' }),
    ]);

    // Get recent activity (last 5 synced households)
    const recentActivity = await Household.find({ status: 'synced' })
      .sort({ updatedAt: -1 })
      .limit(5)
      .populate('createdBy', 'fullName');

    return res.status(200).json({
      totalEnumerators,
      totalHouseholds,
      pendingSync,
      syncedCount,
      recentActivity: recentActivity.map(h => ({
        id: h._id,
        householdId: h.householdId,
        enumerator: h.createdBy?.fullName || 'Unknown',
        area: h.villageArea,
        time: h.updatedAt
      }))
    });
  } catch (error) {
    return next(error);
  }
}

async function listEnumerators(req, res, next) {
  try {
    const enumerators = await User.find({ role: 'Field Enumerator' })
      .select('-password')
      .sort({ fullName: 1 });

    const enumeratorData = await Promise.all(enumerators.map(async (e) => {
      const stats = await Household.aggregate([
        { $match: { createdBy: e._id } },
        { $group: { 
            _id: '$status', 
            count: { $sum: 1 } 
          } 
        }
      ]);

      const total = stats.reduce((acc, curr) => acc + curr.count, 0);
      const synced = stats.find(s => s._id === 'synced')?.count || 0;

      return {
        id: e._id,
        fullName: e.fullName,
        email: e.email,
        employeeId: e.employeeId,
        assignedDistrict: e.assignedDistrict,
        lastActive: e.lastActive,
        performance: {
          total,
          synced,
          rate: total > 0 ? Math.round((synced / total) * 100) : 0
        }
      };
    }));

    return res.status(200).json(enumeratorData);
  } catch (error) {
    return next(error);
  }
}

async function updateAssignment(req, res, next) {
  try {
    const { userId, assignedDistrict, coverageArea } = req.body;
    const user = await User.findByIdAndUpdate(
      userId,
      { assignedDistrict, coverageArea },
      { new: true }
    );
    if (!user) {
      const err = new Error('User not found');
      err.statusCode = 404;
      throw err;
    }
    return res.status(200).json({ message: 'Assignment updated', user });
  } catch (error) {
    return next(error);
  }
}

async function getRealTimeMonitoring(req, res, next) {
  try {
    const fiveMinutesAgo = new Date(Date.now() - 5 * 60 * 1000);
    const inactiveThreshold = new Date(Date.now() - 24 * 60 * 60 * 1000); // 24 hours

    const activeEnumerators = await User.countDocuments({ 
      role: 'Field Enumerator', 
      lastActive: { $gte: fiveMinutesAgo } 
    });

    const inactiveEnumerators = await User.find({
      role: 'Field Enumerator',
      lastActive: { $lt: inactiveThreshold }
    }).select('fullName email employeeId lastActive');

    return res.status(200).json({
      activeNow: activeEnumerators,
      alerts: inactiveEnumerators.map(e => ({
        type: 'INACTIVE',
        enumerator: e.fullName,
        id: e.employeeId,
        lastSeen: e.lastActive
      }))
    });
  } catch (error) {
    return next(error);
  }
}

async function deleteHouseholdAdmin(req, res, next) {
  try {
    const { id } = req.params;
    const deleted = await Household.findByIdAndDelete(id);
    if (!deleted) {
      const err = new Error('Record not found');
      err.statusCode = 404;
      throw err;
    }
    return res.status(200).json({ message: 'Record deleted by Administrator' });
  } catch (error) {
    return next(error);
  }
}

async function listAllHouseholds(req, res, next) {
  try {
    const households = await Household.find({})
      .sort({ updatedAt: -1 })
      .populate('createdBy', 'fullName employeeId');
    
    return res.status(200).json(households);
  } catch (error) {
    return next(error);
  }
}

async function getDemographics(req, res, next) {
  try {
    const households = await Household.find({});
    
    const stats = {
      gender: { Male: 0, Female: 0 },
      ageGroups: { '0-18': 0, '19-35': 0, '36-60': 0, '60+': 0 },
      waterSources: {},
      housingTypes: {},
      anomalies: [],
    };

    households.forEach(h => {
      // 1. Intelligent Anomaly Detection
      // Check for family size vs member count mismatch
      if (h.members.length > 0 && h.familySize !== h.members.length) {
        stats.anomalies.push({
          type: 'SIZE_MISMATCH',
          householdId: h.householdId,
          message: `Declared size ${h.familySize} but found ${h.members.length} members`
        });
      }

      // Check for extremely large family size (outlier detection)
      if (h.familySize > 15) {
        stats.anomalies.push({
          type: 'OUTLIER_SIZE',
          householdId: h.householdId,
          message: `Unusually large family size: ${h.familySize}`
        });
      }

      // Check for rapid data collection (if we had timestamps for each form start/end)
      // For now, let's check for impossible age gaps
      const parents = h.members.filter(m => m.relationToHead === 'Head' || m.relationToHead === 'Spouse');
      const children = h.members.filter(m => m.relationToHead === 'Child');
      if (parents.length > 0 && children.length > 0) {
        const minParentAge = Math.min(...parents.map(p => p.age));
        const maxChildAge = Math.max(...children.map(c => c.age));
        if (minParentAge - maxChildAge < 12) {
          stats.anomalies.push({
            type: 'AGE_GAP_ANOMALY',
            householdId: h.householdId,
            message: `Parent age (${minParentAge}) too close to child age (${maxChildAge})`
          });
        }
      }

      // Housing & Water
      stats.waterSources[h.waterSource] = (stats.waterSources[h.waterSource] || 0) + 1;
      stats.housingTypes[h.housingType] = (stats.housingTypes[h.housingType] || 0) + 1;

      // Members
      h.members.forEach(m => {
        // Gender
        if (m.gender === 'Male') stats.gender.Male++;
        else if (m.gender === 'Female') stats.gender.Female++;

        // Age
        if (m.age <= 18) stats.ageGroups['0-18']++;
        else if (m.age <= 35) stats.ageGroups['19-35']++;
        else if (m.age <= 60) stats.ageGroups['36-60']++;
        else stats.ageGroups['60+']++;
      });
    });

    return res.status(200).json(stats);
  } catch (error) {
    return next(error);
  }
}

async function exportData(req, res, next) {
  try {
    const format = req.query.format || 'json';
    const households = await Household.find({}).populate('createdBy', 'fullName employeeId');

    if (format === 'json') {
      return res.status(200).json(households);
    }

    if (format === 'sdmx') {
      // Basic SDMX-JSON representation
      const sdmx = {
        header: {
          id: `IREF${Date.now()}`,
          test: true,
          prepared: new Date().toISOString(),
          sender: { id: 'ETH_CSA', name: 'Ethiopian Central Statistical Agency' }
        },
        dataSets: [{
          action: 'Information',
          observations: households.map(h => ({
            id: h.householdId,
            village: h.villageArea,
            size: h.familySize,
            water: h.waterSource,
            housing: h.housingType
          }))
        }]
      };
      return res.status(200).json(sdmx);
    }

    if (format === 'csv') {
      let csv = 'HouseholdID,Village,GPS,FamilySize,WaterSource,HousingType,Status,Enumerator,CreatedAt\n';
      households.forEach(h => {
        csv += `"${h.householdId}","${h.villageArea}","${h.gpsLocation}",${h.familySize},"${h.waterSource}","${h.housingType}","${h.status}","${h.createdBy?.fullName || 'N/A'}",${h.createdAt}\n`;
      });
      res.setHeader('Content-Type', 'text/csv');
      res.setHeader('Content-Disposition', 'attachment; filename=census_data.csv');
      return res.status(200).send(csv);
    }

    const err = new Error('Unsupported format');
    err.statusCode = 400;
    throw err;
  } catch (error) {
    return next(error);
  }
}

module.exports = {
  getAdminStats,
  listEnumerators,
  updateAssignment,
  getRealTimeMonitoring,
  deleteHouseholdAdmin,
  listAllHouseholds,
  getDemographics,
  exportData
};

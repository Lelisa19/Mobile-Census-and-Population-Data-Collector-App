const Household = require('../models/Household');
const User = require('../models/User');

async function getProfile(req, res, next) {
  try {
    const user = await User.findById(req.user.userId).select('-password');
    if (!user) {
      const err = new Error('User not found');
      err.statusCode = 404;
      throw err;
    }

    const [totalHouseholds, syncedHouseholds] = await Promise.all([
      Household.countDocuments({ createdBy: user._id }),
      Household.countDocuments({ createdBy: user._id, status: 'synced' }),
    ]);

    return res.status(200).json({
      user,
      performance: {
        householdsCollected: totalHouseholds,
        completionRate: totalHouseholds === 0 ? 0 : Math.round((syncedHouseholds / totalHouseholds) * 100),
      },
    });
  } catch (error) {
    return next(error);
  }
}

module.exports = { getProfile };

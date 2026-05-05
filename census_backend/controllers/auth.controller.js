const crypto = require('crypto');
const jwt = require('jsonwebtoken');
const User = require('../models/User');
const Household = require('../models/Household');

function signToken(user) {
  return jwt.sign(
    {
      userId: user._id,
      email: user.email,
      fullName: user.fullName,
      role: user.role,
    },
    process.env.JWT_SECRET || 'dev_secret',
    { expiresIn: '7d' }
  );
}

async function ensureDemoUser() {
  const email = 'enumerator@census.gov.et';
  const existing = await User.findOne({ email });
  
  // Create Admin if not exists
  const adminEmail = 'admin@census.gov.et';
  const existingAdmin = await User.findOne({ email: adminEmail });
  if (!existingAdmin) {
    await User.create({
      fullName: 'Super Admin',
      role: 'Admin',
      email: adminEmail,
      password: 'adminpassword',
      employeeId: 'ADM-001',
    });
  }

  if (existing) {
    // In local/dev runs, keep demo credentials predictable.
    if (process.env.NODE_ENV !== 'production') {
      existing.password = 'password123';
      existing.passwordResetToken = undefined;
      existing.passwordResetExpires = undefined;
      await existing.save();
    }
    return existing;
  }

  const user = await User.create({
    fullName: 'Abebe Kebede',
    role: 'Field Enumerator',
    email,
    password: 'password123',
    employeeId: 'ENU-2026-1547',
  });

  const existingHouseholds = await Household.countDocuments();
  if (existingHouseholds === 0) {
    await Household.insertMany([
      {
        householdId: 'HH-2026-001',
        villageArea: 'Bole, Addis Ababa',
        gpsLocation: '9.03,38.74',
        familySize: 5,
        waterSource: 'Piped',
        electricityAvailability: 'Available',
        housingType: 'Apartment',
        members: [],
        status: 'synced',
        createdBy: user._id,
      },
      {
        householdId: 'HH-2026-002',
        villageArea: 'Merkato, Addis Ababa',
        gpsLocation: '9.04,38.75',
        familySize: 7,
        waterSource: 'Well',
        electricityAvailability: 'Partial',
        housingType: 'Traditional House',
        members: [],
        status: 'pending',
        createdBy: user._id,
      },
      {
        householdId: 'HH-2026-003',
        villageArea: 'Piazza, Addis Ababa',
        gpsLocation: '9.05,38.76',
        familySize: 4,
        waterSource: 'Piped',
        electricityAvailability: 'Available',
        housingType: 'Apartment',
        members: [],
        status: 'pending',
        createdBy: user._id,
      },
      {
        householdId: 'HH-2026-004',
        villageArea: 'Bole, Addis Ababa',
        gpsLocation: '9.06,38.77',
        familySize: 3,
        waterSource: 'Piped',
        electricityAvailability: 'Available',
        housingType: 'Condominium',
        members: [],
        status: 'synced',
        createdBy: user._id,
      },
    ]);
  }

  return user;
}

async function login(req, res, next) {
  try {
    const { email, password } = req.body;
    if (!email || !password) {
      const err = new Error('Email and password are required');
      err.statusCode = 400;
      throw err;
    }

    await ensureDemoUser();
    const user = await User.findOne({ email: String(email).toLowerCase() });
    if (!user) {
      const err = new Error('Invalid credentials');
      err.statusCode = 401;
      throw err;
    }

    const valid = await user.comparePassword(password);
    if (!valid) {
      const err = new Error('Invalid credentials');
      err.statusCode = 401;
      throw err;
    }

    const token = signToken(user);
    return res.status(200).json({
      token,
      user: {
        id: user._id,
        fullName: user.fullName,
        role: user.role,
        email: user.email,
      },
    });
  } catch (error) {
    return next(error);
  }
}

async function register(req, res, next) {
  try {
    const { fullName, employeeId, email, password, role } = req.body;
    if (!fullName || !employeeId || !email || !password) {
      const err = new Error('Full name, employee ID, email, and password are required');
      err.statusCode = 400;
      throw err;
    }
    if (String(password).length < 6) {
      const err = new Error('Password must be at least 6 characters');
      err.statusCode = 400;
      throw err;
    }

    const normalizedEmail = String(email).toLowerCase().trim();
    const normalizedEmployeeId = String(employeeId).trim();

    const existingByEmail = await User.findOne({ email: normalizedEmail });
    if (existingByEmail) {
      const err = new Error('Email is already registered');
      err.statusCode = 409;
      throw err;
    }

    const existingByEmployeeId = await User.findOne({ employeeId: normalizedEmployeeId });
    if (existingByEmployeeId) {
      const err = new Error('Employee ID is already registered');
      err.statusCode = 409;
      throw err;
    }

    const user = await User.create({
      fullName: String(fullName).trim(),
      employeeId: normalizedEmployeeId,
      email: normalizedEmail,
      password: String(password),
      role: role ? String(role).trim() : 'Field Enumerator',
    });

    const token = signToken(user);
    return res.status(201).json({
      token,
      user: {
        id: user._id,
        fullName: user.fullName,
        role: user.role,
        email: user.email,
        employeeId: user.employeeId,
      },
    });
  } catch (error) {
    return next(error);
  }
}

async function forgotPassword(req, res, next) {
  try {
    const { email } = req.body;
    if (!email) {
      const err = new Error('Email is required');
      err.statusCode = 400;
      throw err;
    }

    await ensureDemoUser();
    const user = await User.findOne({ email: String(email).toLowerCase() }).select(
      '+passwordResetToken +passwordResetExpires'
    );

    const genericResponse = {
      message: 'If an account exists for this email, reset instructions have been sent.',
    };

    if (!user) {
      return res.status(200).json(genericResponse);
    }

    const token = crypto.randomBytes(32).toString('hex');
    user.passwordResetToken = token;
    user.passwordResetExpires = new Date(Date.now() + 60 * 60 * 1000);
    await user.save();

    const payload = { ...genericResponse };
    if (process.env.NODE_ENV !== 'production') {
      payload.resetToken = token;
    }

    return res.status(200).json(payload);
  } catch (error) {
    return next(error);
  }
}

async function resetPassword(req, res, next) {
  try {
    const { email, token, newPassword } = req.body;
    if (!email || !token || !newPassword) {
      const err = new Error('Email, token, and new password are required');
      err.statusCode = 400;
      throw err;
    }
    if (String(newPassword).length < 6) {
      const err = new Error('Password must be at least 6 characters');
      err.statusCode = 400;
      throw err;
    }

    const user = await User.findOne({
      email: String(email).toLowerCase(),
      passwordResetToken: String(token),
      passwordResetExpires: { $gt: new Date() },
    }).select('+passwordResetToken +passwordResetExpires');

    if (!user) {
      const err = new Error('Invalid or expired reset token');
      err.statusCode = 400;
      throw err;
    }

    user.password = newPassword;
    user.passwordResetToken = undefined;
    user.passwordResetExpires = undefined;
    await user.save();

    return res.status(200).json({ message: 'Password updated. You can sign in now.' });
  } catch (error) {
    return next(error);
  }
}

module.exports = {
  register,
  login,
  forgotPassword,
  resetPassword,
};

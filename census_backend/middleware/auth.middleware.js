const jwt = require('jsonwebtoken');
const User = require('../models/User');

async function requireAuth(req, _res, next) {
  const authHeader = req.headers.authorization || '';
  let token = authHeader.startsWith('Bearer ') ? authHeader.slice(7) : null;

  // Fallback to query param for exports
  if (!token && req.query.token) {
    token = req.query.token;
  }

  if (!token) {
    const err = new Error('Missing auth token');
    err.statusCode = 401;
    return next(err);
  }

  try {
    const payload = jwt.verify(token, process.env.JWT_SECRET || 'dev_secret');
    req.user = payload;
    
    // Update last active timestamp
    await User.findByIdAndUpdate(payload.userId, { lastActive: new Date() });
    
    return next();
  } catch (_error) {
    const err = new Error('Invalid or expired token');
    err.statusCode = 401;
    return next(err);
  }
}

function requireRole(allowedRoles) {
  return (req, res, next) => {
    if (!req.user || !req.user.role) {
      const err = new Error('Unauthorized');
      err.statusCode = 401;
      return next(err);
    }
    
    if (!allowedRoles.includes(req.user.role)) {
      const err = new Error('Forbidden: Insufficient privileges');
      err.statusCode = 403;
      return next(err);
    }
    
    next();
  };
}

module.exports = { requireAuth, requireRole };

const jwt = require('jsonwebtoken');

function requireAuth(req, _res, next) {
  const authHeader = req.headers.authorization || '';
  const token = authHeader.startsWith('Bearer ') ? authHeader.slice(7) : null;

  if (!token) {
    const err = new Error('Missing auth token');
    err.statusCode = 401;
    return next(err);
  }

  try {
    const payload = jwt.verify(token, process.env.JWT_SECRET || 'dev_secret');
    req.user = payload;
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

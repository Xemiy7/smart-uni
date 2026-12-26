const jwt = require('jsonwebtoken');
const pool = require('../config/db');

function authenticateToken(req, res, next) {
  const authHeader = req.headers['authorization'];
  const token = authHeader && authHeader.split(' ')[1];

  if (!token) {
    return res.status(401).json({ error: 'Token required' });
  }

  jwt.verify(token, process.env.JWT_SECRET, (err, user) => {
    if (err) {
      return res.status(403).json({ error: 'Invalid or expired token' });
    }
    req.user = user;
    next();
  });
}

function authorizeRole(role) {
  return (req, res, next) => {
    if (req.user.role !== role) {
      return res.status(403).json({ error: 'Access denied: insufficient permissions' });
    }
    next();
  };
}

async function authorizeSuperAdmin(req, res, next) {
  try {
    if (req.user.role === 'admin') {
      return next();
    }
    if (req.user.role === 'staff') {
      const [rows] = await pool.query(
        'SELECT sub_role FROM staff WHERE staff_id = ?',
        [req.user.id],
      );
      if (rows.length > 0 && rows[0].sub_role === 'superadmin') {
        return next();
      }
    }
    return res.status(403).json({ error: 'Superadmin access required' });
  } catch (err) {
    return res.status(500).json({ error: err.message });
  }
}

module.exports = {
  authenticateToken,
  authorizeRole,
  authorizeSuperAdmin,
};

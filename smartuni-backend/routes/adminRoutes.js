const express = require('express');
const router = express.Router();
const adminController = require('../controllers/adminController');
const {
  authenticateToken,
  authorizeRole,
  authorizeSuperAdmin,
} = require('../middleware/authMiddleware');

// Legacy admin role routes
router.get('/users', authenticateToken, authorizeRole('admin'), adminController.getAllUsers);
router.put(
  '/users/:id/status',
  authenticateToken,
  authorizeRole('admin'),
  adminController.updateUserStatus,
);

// Superadmin management (staff superadmin + legacy admin role)
router.get(
  '/registrations/pending',
  authenticateToken,
  authorizeSuperAdmin,
  adminController.getPendingRegistrations,
);
router.get(
  '/superadmin/users',
  authenticateToken,
  authorizeSuperAdmin,
  adminController.getAllUsers,
);
router.put(
  '/registrations/:id/approve',
  authenticateToken,
  authorizeSuperAdmin,
  adminController.approveRegistration,
);
router.put(
  '/registrations/:id/reject',
  authenticateToken,
  authorizeSuperAdmin,
  adminController.rejectRegistration,
);
router.put(
  '/superadmin/users/:id/status',
  authenticateToken,
  authorizeSuperAdmin,
  adminController.updateUserStatus,
);
router.delete(
  '/superadmin/users/:id',
  authenticateToken,
  authorizeSuperAdmin,
  adminController.deleteUser,
);

// Vendor withdrawals
router.get(
  '/withdrawals',
  authenticateToken,
  authorizeRole('admin'),
  adminController.getWithdrawalRequests,
);
router.put(
  '/withdrawals/:id/approve',
  authenticateToken,
  authorizeRole('admin'),
  adminController.approveWithdrawal,
);
router.put(
  '/withdrawals/:id/reject',
  authenticateToken,
  authorizeRole('admin'),
  adminController.rejectWithdrawal,
);

router.post(
  '/messages/broadcast',
  authenticateToken,
  authorizeRole('admin'),
  adminController.sendBroadcastMessage,
);

module.exports = router;

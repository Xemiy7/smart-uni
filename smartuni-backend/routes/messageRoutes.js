const express = require('express');
const router = express.Router();
const messageController = require('../controllers/messageController');
const { authenticateToken, authorizeRole } = require('../middleware/authMiddleware');

// Admin broadcast
router.post('/admin/general', authenticateToken, authorizeRole('admin'), messageController.sendGeneralMessage);

// Staff to department
router.post('/staff/department', authenticateToken, authorizeRole('staff'), messageController.sendDepartmentMessage);

// Get user messages
router.get('/:userId', authenticateToken, messageController.getMessages);

module.exports = router;

const express = require('express');
const router = express.Router();
const notificationController = require('../controllers/notificationController');
const { authenticateToken } = require('../middleware/authMiddleware');

router.get('/:userId', authenticateToken, notificationController.getNotifications);
router.put('/:notifId/read', authenticateToken, notificationController.markAsRead);

module.exports = router;

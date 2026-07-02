const express = require('express');
const router = express.Router();
const { authenticateToken, authorizeRole } = require('../middleware/authMiddleware');
const vendorController = require('../controllers/vendorController');

router.post('/register', vendorController.registerVendor);
router.post('/login', vendorController.loginVendor);

router.get('/wallet/:vendorId', authenticateToken, authorizeRole('vendor'), vendorController.getWalletBalance);
router.get('/generate-qr/:vendorId/:amount', authenticateToken, authorizeRole('vendor'), vendorController.generateQr);
router.post('/:vendorId/withdraw-request', authenticateToken, authorizeRole('vendor'), vendorController.withdrawRequest);

module.exports = router;

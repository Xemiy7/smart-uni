const pool = require('../config/db');
const QRCode = require('qrcode');
const jwt = require('jsonwebtoken'); // for login token
const bcrypt = require('bcrypt');


// ===============================
// REGISTER VENDOR
// ===============================

exports.registerVendor = async (req, res) => {
  const { username, email, password, pin } = req.body;
  try {
    const hashedPassword = await bcrypt.hash(password, 10);

    await pool.query(
      'INSERT INTO users (username, email, role, password_hash, pin) VALUES (?, ?, "vendor", ?, ?)',
      [username, email, hashedPassword, pin]
    );

    res.json({ message: 'Vendor registered successfully' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
};

// ===============================
// LOGIN VENDOR
// ===============================

exports.loginVendor = async (req, res) => {
  const { email, password } = req.body;
  try {
    const [rows] = await pool.query('SELECT * FROM users WHERE email = ?', [email]);
    if (!rows.length) return res.status(401).json({ error: 'Invalid credentials' });

    const vendor = rows[0];
    const valid = await bcrypt.compare(password, vendor.password_hash);
    if (!valid) return res.status(401).json({ error: 'Invalid credentials' });

    const token = jwt.sign({ id: vendor.id, role: vendor.role }, process.env.JWT_SECRET, { expiresIn: '1h' });

    res.json({ message: 'Login successful', token });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
};


// ===============================
// GET VENDOR WALLET BALANCE
// ===============================
exports.getWalletBalance = async (req, res) => {
  const { vendorId } = req.params;
  try {
    const [wallet] = await pool.query('SELECT balance FROM wallets WHERE user_id = ?', [vendorId]);
    if (!wallet.length) return res.status(404).json({ error: 'Wallet not found' });
    res.json({ balance: wallet[0].balance });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
};

// ===============================
// GENERATE QR CODE FOR PAYMENT
// ===============================
exports.generateQr = async (req, res) => {
  const { vendorId, amount } = req.params;
  const payload = {
    vendor_id: parseInt(vendorId),
    amount: parseFloat(amount),
    description: 'Vendor payment'
  };

  try {
    const qrString = JSON.stringify(payload);
    const qrImage = await QRCode.toDataURL(qrString);
    res.json({ qr_payload: payload, qr_code: qrImage });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
};

// ===============================
// VENDOR WITHDRAW REQUEST
// ===============================
exports.withdrawRequest = async (req, res) => {
  const { vendorId } = req.params;
  const { amount } = req.body;
  try {
    await pool.query(
      'INSERT INTO withdrawal_requests (vendor_id, amount, status) VALUES (?, ?, "pending")',
      [vendorId, amount]
    );
    res.json({ message: 'Withdrawal request submitted, awaiting admin approval' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
};

const express = require('express');
const crypto = require('crypto');
const router = express.Router();
const pool = require('../config/db');
const { authenticateToken, authorizeRole } = require('../middleware/authMiddleware');
const {
  PaymentError,
  withTransaction,
  transferBetweenWallets,
} = require('../utils/funds');

function buildReferenceNo(sessionId) {
  return `SMU-${sessionId.substring(0, 8).toUpperCase()}`;
}

async function ensureWallet(userId) {
  const [existing] = await pool.query(
    'SELECT wallet_id, balance FROM wallets WHERE user_id = ?',
    [userId],
  );
  if (existing.length > 0) return existing[0];

  await pool.query('INSERT INTO wallets (user_id, balance) VALUES (?, 0.00)', [
    userId,
  ]);
  const [created] = await pool.query(
    'SELECT wallet_id, balance FROM wallets WHERE user_id = ?',
    [userId],
  );
  return created[0];
}

async function verifyUserPin(userId, pin) {
  const [rows] = await pool.query('SELECT pin FROM users WHERE id = ?', [
    userId,
  ]);
  if (!rows.length) return false;
  const stored = rows[0].pin?.toString() ?? '';
  return stored === pin?.toString();
}

const DAILY_STUDENT_TRANSFER_LIMIT = 7000;

async function getStudentTransferUsageToday(userId) {
  const [completed] = await pool.query(
    `SELECT COALESCE(SUM(t.amount), 0) AS total
     FROM transactions t
     JOIN wallets w ON t.wallet_id = w.wallet_id
     WHERE w.user_id = ?
       AND t.txn_type = 'debit'
       AND t.category = 'transfer'
       AND t.status = 'completed'
       AND DATE(t.timestamp) = CURDATE()`,
    [userId],
  );
  const [pending] = await pool.query(
    `SELECT COALESCE(SUM(amount), 0) AS total
     FROM transfer_sessions
     WHERE sender_id = ? AND status = 'pending' AND DATE(created_at) = CURDATE()`,
    [userId],
  );
  return parseFloat(completed[0].total) + parseFloat(pending[0].total);
}

function resolveCategory(txn) {
  if (txn.category) return txn.category;
  const desc = (txn.description || '').toLowerCase();
  if (desc.includes('welcome') || desc.includes('allowance')) return 'accreditation';
  if (desc.includes('payment to')) return 'feeding';
  if (desc.includes('transfer')) return 'transfer';
  return txn.txn_type === 'credit' ? 'accreditation' : 'feeding';
}

function resolveCounterparty(txn) {
  const peer = txn.peer_name?.toString() ?? '';
  const category = resolveCategory(txn);
  if (category === 'transfer') {
    if (txn.txn_type === 'debit') {
      return peer ? `To ${peer}` : 'Student transfer';
    }
    return peer ? `From ${peer}` : 'Student transfer';
  }
  if (category === 'feeding' && txn.txn_type === 'debit') {
    return txn.vendor_name || txn.vendor_user_name || txn.description || 'Restaurant';
  }
  if (category === 'accreditation') return 'Wallet accreditation';
  return txn.description || 'Transaction';
}

async function fetchFailedSessionReceipts(userId) {
  const [rows] = await pool.query(
    `SELECT session_id, sender_id, receiver_id, amount, status, reference_no,
            created_at, expires_at
     FROM transfer_sessions
     WHERE (sender_id = ? OR receiver_id = ?)
       AND status IN ('expired', 'cancelled')
     ORDER BY created_at DESC LIMIT 20`,
    [userId, userId],
  );

  return rows.map((row) => ({
    txn_id: null,
    amount: row.amount,
    txn_type: parseInt(row.sender_id, 10) === parseInt(userId, 10) ? 'debit' : 'credit',
    status: 'failed',
    category: 'transfer',
    reference_no: row.reference_no || buildReferenceNo(row.session_id),
    description: row.status === 'expired' ? 'Transfer expired' : 'Transfer failed',
    timestamp: row.expires_at || row.created_at,
    counterparty_name: 'Student transfer',
  }));
}

// GET current user balance — must be before /:userId
router.get('/balance', authenticateToken, async (req, res) => {
  try {
    const wallet = await ensureWallet(req.user.id);
    res.json({ balance: wallet.balance });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// GET transaction history / receipts for current user
router.get('/history', authenticateToken, async (req, res) => {
  try {
    const wallet = await ensureWallet(req.user.id);
    const [transactions] = await pool.query(
      `SELECT t.*,
              su.username AS student_name,
              vu.username AS vendor_user_name,
              v.business_name AS vendor_name,
              peer.username AS peer_name,
              fs.reference_no AS session_reference
       FROM transactions t
       LEFT JOIN users su ON t.recipient_id = su.id AND su.role = 'student'
       LEFT JOIN users vu ON t.recipient_id = vu.id AND vu.role = 'vendor'
       LEFT JOIN users peer ON t.recipient_id = peer.id
       LEFT JOIN vendors v ON vu.id = v.vendor_id
       LEFT JOIN feeding_sessions fs
         ON fs.student_id = ?
         AND fs.vendor_id = t.recipient_id
         AND fs.amount = t.amount
         AND fs.status = 'completed'
         AND ABS(TIMESTAMPDIFF(SECOND, fs.completed_at, t.timestamp)) <= 5
       WHERE t.wallet_id = ?
       ORDER BY t.timestamp DESC LIMIT 50`,
      [req.user.id, wallet.wallet_id],
    );

    const enriched = transactions.map((txn) => {
      const referenceNo =
        txn.reference_no ||
        txn.session_reference ||
        (txn.txn_id ? `TXN-${String(txn.txn_id).padStart(6, '0')}` : null);
      const category = resolveCategory(txn);
      const status = txn.status || 'completed';
      return {
        ...txn,
        reference_no: referenceNo,
        category,
        status,
        counterparty_name: resolveCounterparty({ ...txn, category }),
        restaurant_name: txn.vendor_name,
      };
    });

    const failedSessions = await fetchFailedSessionReceipts(req.user.id);
    const receipts = [...enriched, ...failedSessions].sort(
      (a, b) => new Date(b.timestamp) - new Date(a.timestamp),
    );

    res.json({ balance: wallet.balance, transactions: receipts });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Student peer transfer daily limit
router.get('/transfer/daily-limit', authenticateToken, async (req, res) => {
  if (req.user.role !== 'student') {
    return res.status(403).json({ error: 'Only students can transfer funds' });
  }

  try {
    const used = await getStudentTransferUsageToday(req.user.id);
    const remaining = Math.max(0, DAILY_STUDENT_TRANSFER_LIMIT - used);
    res.json({
      daily_limit: DAILY_STUDENT_TRANSFER_LIMIT,
      used_today: used,
      remaining_today: remaining,
    });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Vendor today's earnings
router.get('/vendor/today-earnings', authenticateToken, async (req, res) => {
  if (req.user.role !== 'vendor') {
    return res.status(403).json({ error: 'Only vendors can access earnings' });
  }

  try {
    const wallet = await ensureWallet(req.user.id);
    const [summary] = await pool.query(
      `SELECT COALESCE(SUM(amount), 0) AS today_earnings, COUNT(*) AS transaction_count
       FROM transactions
       WHERE wallet_id = ? AND txn_type = 'credit' AND DATE(timestamp) = CURDATE()`,
      [wallet.wallet_id],
    );
    const [todayTxns] = await pool.query(
      `SELECT t.*, fs.reference_no AS session_reference
       FROM transactions t
       LEFT JOIN feeding_sessions fs
         ON fs.vendor_id = ?
         AND fs.student_id = t.recipient_id
         AND fs.amount = t.amount
         AND fs.status = 'completed'
         AND ABS(TIMESTAMPDIFF(SECOND, fs.completed_at, t.timestamp)) <= 5
       WHERE t.wallet_id = ? AND t.txn_type = 'credit' AND DATE(t.timestamp) = CURDATE()
       ORDER BY t.timestamp DESC`,
      [req.user.id, wallet.wallet_id],
    );

    const transactions = todayTxns.map((txn) => ({
      ...txn,
      reference_no:
        txn.reference_no ||
        txn.session_reference ||
        (txn.txn_id ? `TXN-${String(txn.txn_id).padStart(6, '0')}` : null),
    }));

    res.json({
      today_earnings: summary[0].today_earnings,
      transaction_count: summary[0].transaction_count,
      balance: wallet.balance,
      transactions,
    });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// GET wallet by user ID
router.get('/:userId', authenticateToken, async (req, res) => {
  const { userId } = req.params;
  if (userId === 'balance' || userId === 'history' || userId === 'vendor') {
    return res.status(404).json({ error: 'Not found' });
  }
  if (String(req.user.id) !== String(userId) && req.user.role !== 'admin') {
    return res.status(403).json({ error: 'You can only view your own wallet' });
  }

  try {
    const wallet = await ensureWallet(userId);
    const [transactions] = await pool.query(
      `SELECT * FROM transactions
       WHERE wallet_id = ? OR recipient_id = ?
       ORDER BY timestamp DESC LIMIT 10`,
      [wallet.wallet_id, userId],
    );
    res.json({ balance: wallet.balance, recent_transactions: transactions });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Create feeding payment session (student verifies PIN, gets QR payload)
router.post('/feeding/session', authenticateToken, async (req, res) => {
  const { vendor_id, amount, pin } = req.body;
  const studentId = req.user.id;

  if (!vendor_id || !amount || !pin) {
    return res.status(400).json({ error: 'vendor_id, amount and pin are required' });
  }

  const parsedAmount = parseFloat(amount);
  if (Number.isNaN(parsedAmount) || parsedAmount <= 0) {
    return res.status(400).json({ error: 'Invalid amount' });
  }

  if (pin.toString().length !== 4) {
    return res.status(400).json({ error: 'PIN must be 4 digits' });
  }

  try {
    const pinValid = await verifyUserPin(studentId, pin);
    if (!pinValid) {
      return res.status(403).json({ error: 'Invalid PIN' });
    }

    const [vendorRows] = await pool.query(
      `SELECT u.id, v.business_name
       FROM users u
       JOIN vendors v ON u.id = v.vendor_id
       WHERE u.id = ? AND u.role = 'vendor'`,
      [vendor_id],
    );
    if (!vendorRows.length) {
      return res.status(404).json({ error: 'Restaurant not found' });
    }

    const studentWallet = await ensureWallet(studentId);
    if (parseFloat(studentWallet.balance) < parsedAmount) {
      return res.status(400).json({ error: 'Insufficient balance' });
    }

    await ensureWallet(vendor_id);

    const sessionId = crypto.randomBytes(16).toString('hex');
    const referenceNo = buildReferenceNo(sessionId);
    const expiresAt = new Date(Date.now() + 10 * 60 * 1000);

    await pool.query(
      `INSERT INTO feeding_sessions
       (session_id, student_id, vendor_id, amount, status, expires_at, reference_no)
       VALUES (?, ?, ?, ?, 'pending', ?, ?)`,
      [sessionId, studentId, vendor_id, parsedAmount, expiresAt, referenceNo],
    );

    const qrPayload = {
      type: 'smartuni_feeding',
      session_id: sessionId,
      student_id: studentId,
      vendor_id: parseInt(vendor_id, 10),
      amount: parsedAmount,
      vendor_name: vendorRows[0].business_name,
    };

    res.json({
      message: 'Payment session created. Show QR code to the restaurant.',
      session_id: sessionId,
      reference_no: referenceNo,
      qr_payload: JSON.stringify(qrPayload),
      expires_at: expiresAt.toISOString(),
    });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Poll feeding session status (student)
router.get('/feeding/session/:sessionId', authenticateToken, async (req, res) => {
  try {
    const [rows] = await pool.query(
      'SELECT * FROM feeding_sessions WHERE session_id = ?',
      [req.params.sessionId],
    );
    if (!rows.length) {
      return res.status(404).json({ error: 'Session not found' });
    }
    const session = rows[0];
    if (
      session.status === 'pending' &&
      new Date(session.expires_at) < new Date()
    ) {
      await pool.query(
        "UPDATE feeding_sessions SET status = 'expired' WHERE session_id = ?",
        [session.session_id],
      );
      session.status = 'expired';
    }
    res.json(session);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Vendor scans student QR to complete payment
router.post('/feeding/complete', authenticateToken, async (req, res) => {
  const { qr_payload } = req.body;
  const scanningVendorId = req.user.id;

  if (req.user.role !== 'vendor') {
    return res.status(403).json({ error: 'Only vendors can scan payment codes' });
  }

  try {
    let payload;
    try {
      payload = typeof qr_payload === 'string' ? JSON.parse(qr_payload) : qr_payload;
    } catch (e) {
      return res.status(400).json({ error: 'Invalid QR code' });
    }

    if (payload.type !== 'smartuni_feeding' || !payload.session_id) {
      return res.status(400).json({ error: 'Invalid payment QR code' });
    }

    if (parseInt(payload.vendor_id, 10) !== parseInt(scanningVendorId, 10)) {
      return res.status(403).json({ error: 'Wrong restaurant' });
    }

    const [sessionRows] = await pool.query(
      'SELECT * FROM feeding_sessions WHERE session_id = ?',
      [payload.session_id],
    );
    if (!sessionRows.length) {
      return res.status(404).json({ error: 'Payment session not found' });
    }

    const session = sessionRows[0];
    if (session.status === 'completed') {
      const referenceNo =
        session.reference_no || buildReferenceNo(session.session_id);
      return res.json({
        message: 'Payment already completed',
        status: 'completed',
        reference_no: referenceNo,
      });
    }
    if (session.status !== 'pending') {
      return res.status(400).json({ error: 'Payment session is no longer valid' });
    }
    if (new Date(session.expires_at) < new Date()) {
      await pool.query(
        "UPDATE feeding_sessions SET status = 'expired' WHERE session_id = ?",
        [session.session_id],
      );
      return res.status(400).json({ error: 'Payment session expired' });
    }
    if (parseInt(session.vendor_id, 10) !== parseInt(scanningVendorId, 10)) {
      return res.status(403).json({ error: 'Wrong restaurant' });
    }

    const amount = parseFloat(session.amount);
    const studentId = session.student_id;
    const referenceNo =
      session.reference_no || buildReferenceNo(session.session_id);

    const [vendorRows] = await pool.query(
      `SELECT v.business_name, u.username
       FROM vendors v
       JOIN users u ON v.vendor_id = u.id
       WHERE v.vendor_id = ?`,
      [scanningVendorId],
    );
    const vendorName = vendorRows[0]?.business_name || 'Restaurant';

    const studentWallet = await ensureWallet(studentId);
    const vendorWallet = await ensureWallet(scanningVendorId);

    let claimed;
    try {
      claimed = await withTransaction(pool, async (conn) => {
        // Claim the session first: if the same QR code is scanned twice at
        // once, only one scan gets the row and the other one charges nothing.
        const [claim] = await conn.query(
          `UPDATE feeding_sessions
           SET status = 'completed', completed_at = NOW(), reference_no = ?
           WHERE session_id = ? AND status = 'pending'`,
          [referenceNo, session.session_id],
        );
        if (claim.affectedRows === 0) return false;

        await transferBetweenWallets(
          conn,
          studentId,
          scanningVendorId,
          amount,
          'Student has insufficient balance',
        );
        await conn.query(
          `INSERT INTO transactions (wallet_id, recipient_id, amount, txn_type, description, reference_no, category, status)
           VALUES (?, ?, ?, 'debit', ?, ?, 'feeding', 'completed')`,
          [studentWallet.wallet_id, scanningVendorId, amount, `Payment to ${vendorName}`, referenceNo],
        );
        await conn.query(
          `INSERT INTO transactions (wallet_id, recipient_id, amount, txn_type, description, reference_no, category, status)
           VALUES (?, ?, ?, 'credit', ?, ?, 'feeding', 'completed')`,
          [vendorWallet.wallet_id, studentId, amount, 'Feeding payment', referenceNo],
        );
        return true;
      });
    } catch (err) {
      if (err instanceof PaymentError) return res.status(err.status).json(err.body);
      throw err;
    }

    if (!claimed) {
      const [latest] = await pool.query(
        'SELECT status FROM feeding_sessions WHERE session_id = ?',
        [session.session_id],
      );
      if (latest[0]?.status === 'completed') {
        return res.json({
          message: 'Payment already completed',
          status: 'completed',
          reference_no: referenceNo,
        });
      }
      return res.status(400).json({ error: 'Payment session is no longer valid' });
    }

    res.json({
      message: 'Payment completed successfully',
      status: 'completed',
      amount,
      reference_no: referenceNo,
      vendor_name: vendorName,
      receipt: {
        amount,
        reference_no: referenceNo,
        vendor_name: vendorName,
        completed_at: new Date().toISOString(),
      },
    });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Create peer transfer session (sender verifies PIN, gets QR for receiver)
router.post('/transfer/session', authenticateToken, async (req, res) => {
  const { amount, pin } = req.body;
  const senderId = req.user.id;

  if (req.user.role !== 'student') {
    return res.status(403).json({ error: 'Only students can transfer funds' });
  }

  if (!amount || !pin) {
    return res.status(400).json({ error: 'amount and pin are required' });
  }

  const parsedAmount = parseFloat(amount);
  if (Number.isNaN(parsedAmount) || parsedAmount <= 0) {
    return res.status(400).json({ error: 'Invalid amount' });
  }

  if (pin.toString().length !== 4) {
    return res.status(400).json({ error: 'PIN must be 4 digits' });
  }

  try {
    const pinValid = await verifyUserPin(senderId, pin);
    if (!pinValid) {
      return res.status(403).json({ error: 'Invalid PIN' });
    }

    const usedToday = await getStudentTransferUsageToday(senderId);
    if (usedToday + parsedAmount > DAILY_STUDENT_TRANSFER_LIMIT) {
      const remaining = Math.max(0, DAILY_STUDENT_TRANSFER_LIMIT - usedToday);
      return res.status(400).json({
        error: `Daily transfer limit exceeded. You can send up to ₦${remaining.toFixed(2)} more today.`,
        remaining_today: remaining,
        daily_limit: DAILY_STUDENT_TRANSFER_LIMIT,
      });
    }

    const senderWallet = await ensureWallet(senderId);
    if (parseFloat(senderWallet.balance) < parsedAmount) {
      return res.status(400).json({ error: 'Insufficient balance' });
    }

    const sessionId = crypto.randomBytes(16).toString('hex');
    const referenceNo = buildReferenceNo(sessionId);
    const expiresAt = new Date(Date.now() + 10 * 60 * 1000);

    await pool.query(
      `INSERT INTO transfer_sessions
       (session_id, sender_id, amount, status, expires_at, reference_no)
       VALUES (?, ?, ?, 'pending', ?, ?)`,
      [sessionId, senderId, parsedAmount, expiresAt, referenceNo],
    );

    const qrPayload = {
      type: 'smartuni_transfer',
      session_id: sessionId,
      sender_id: senderId,
      amount: parsedAmount,
      reference_no: referenceNo,
    };

    res.json({
      message: 'Transfer session created. Show QR code to the receiver.',
      session_id: sessionId,
      reference_no: referenceNo,
      qr_payload: JSON.stringify(qrPayload),
      expires_at: expiresAt.toISOString(),
      remaining_today: DAILY_STUDENT_TRANSFER_LIMIT - usedToday - parsedAmount,
    });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Poll transfer session status
router.get('/transfer/session/:sessionId', authenticateToken, async (req, res) => {
  try {
    const [rows] = await pool.query(
      'SELECT * FROM transfer_sessions WHERE session_id = ?',
      [req.params.sessionId],
    );
    if (!rows.length) {
      return res.status(404).json({ error: 'Session not found' });
    }
    const session = rows[0];
    if (
      session.status === 'pending' &&
      new Date(session.expires_at) < new Date()
    ) {
      await pool.query(
        "UPDATE transfer_sessions SET status = 'expired' WHERE session_id = ?",
        [session.session_id],
      );
      session.status = 'expired';
    }
    res.json(session);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Receiver scans sender QR to complete peer transfer
router.post('/transfer/complete', authenticateToken, async (req, res) => {
  const { qr_payload } = req.body;
  const receiverId = req.user.id;

  if (req.user.role !== 'student') {
    return res.status(403).json({ error: 'Only students can receive transfers' });
  }

  try {
    let payload;
    try {
      payload = typeof qr_payload === 'string' ? JSON.parse(qr_payload) : qr_payload;
    } catch (e) {
      return res.status(400).json({ error: 'Invalid QR code' });
    }

    if (payload.type !== 'smartuni_transfer' || !payload.session_id) {
      return res.status(400).json({ error: 'Invalid transfer QR code' });
    }

    const [sessionRows] = await pool.query(
      'SELECT * FROM transfer_sessions WHERE session_id = ?',
      [payload.session_id],
    );
    if (!sessionRows.length) {
      return res.status(404).json({ error: 'Transfer session not found' });
    }

    const session = sessionRows[0];
    if (parseInt(session.sender_id, 10) === parseInt(receiverId, 10)) {
      return res.status(400).json({ error: 'You cannot receive your own transfer' });
    }

    if (session.status === 'completed') {
      const referenceNo =
        session.reference_no || buildReferenceNo(session.session_id);
      return res.json({
        message: 'Transfer already completed',
        status: 'completed',
        reference_no: referenceNo,
      });
    }

    if (session.status !== 'pending') {
      return res.status(400).json({ error: 'Transfer session is no longer valid' });
    }

    if (new Date(session.expires_at) < new Date()) {
      await pool.query(
        "UPDATE transfer_sessions SET status = 'expired' WHERE session_id = ?",
        [session.session_id],
      );
      return res.status(400).json({ error: 'Transfer session expired' });
    }

    const amount = parseFloat(session.amount);
    const senderId = session.sender_id;
    const referenceNo =
      session.reference_no || buildReferenceNo(session.session_id);

    const [senderRows] = await pool.query(
      'SELECT username FROM users WHERE id = ?',
      [senderId],
    );
    const [receiverRows] = await pool.query(
      'SELECT username FROM users WHERE id = ?',
      [receiverId],
    );
    const senderName = senderRows[0]?.username || 'Student';
    const receiverName = receiverRows[0]?.username || 'Student';

    const senderWallet = await ensureWallet(senderId);
    const receiverWallet = await ensureWallet(receiverId);

    let claimed;
    try {
      claimed = await withTransaction(pool, async (conn) => {
        // Claim the session first so a transfer can only be paid out once.
        const [claim] = await conn.query(
          `UPDATE transfer_sessions
           SET status = 'completed', receiver_id = ?, completed_at = NOW(), reference_no = ?
           WHERE session_id = ? AND status = 'pending'`,
          [receiverId, referenceNo, session.session_id],
        );
        if (claim.affectedRows === 0) return false;

        await transferBetweenWallets(
          conn,
          senderId,
          receiverId,
          amount,
          'Sender has insufficient balance',
        );
        await conn.query(
          `INSERT INTO transactions (wallet_id, recipient_id, amount, txn_type, description, reference_no, category, status)
           VALUES (?, ?, ?, 'debit', ?, ?, 'transfer', 'completed')`,
          [senderWallet.wallet_id, receiverId, amount, `Transfer to ${receiverName}`, referenceNo],
        );
        await conn.query(
          `INSERT INTO transactions (wallet_id, recipient_id, amount, txn_type, description, reference_no, category, status)
           VALUES (?, ?, ?, 'credit', ?, ?, 'transfer', 'completed')`,
          [receiverWallet.wallet_id, senderId, amount, `Transfer from ${senderName}`, referenceNo],
        );
        return true;
      });
    } catch (err) {
      if (err instanceof PaymentError) return res.status(err.status).json(err.body);
      throw err;
    }

    if (!claimed) {
      const [latest] = await pool.query(
        'SELECT status FROM transfer_sessions WHERE session_id = ?',
        [session.session_id],
      );
      if (latest[0]?.status === 'completed') {
        return res.json({
          message: 'Transfer already completed',
          status: 'completed',
          reference_no: referenceNo,
        });
      }
      return res.status(400).json({ error: 'Transfer session is no longer valid' });
    }

    res.json({
      message: 'Transfer completed successfully',
      status: 'completed',
      amount,
      reference_no: referenceNo,
      sender_name: senderName,
      receiver_name: receiverName,
    });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Legacy direct pay (kept for compatibility). The payer is always the
// signed-in student; a student_id in the body is ignored.
router.post('/pay-vendor', authenticateToken, async (req, res) => {
  const studentId = req.user.id;
  const { vendor_id, amount, pin } = req.body;

  if (req.user.role !== 'student') {
    return res.status(403).json({ error: 'Only students can pay vendors' });
  }
  if (!vendor_id || amount === undefined || !pin) {
    return res.status(400).json({ error: 'vendor_id, amount and pin are required' });
  }
  if (!/^\d{4}$/.test(pin.toString())) {
    return res.status(400).json({ error: 'PIN must be 4 digits' });
  }
  const parsedAmount = Number(amount);
  if (!Number.isFinite(parsedAmount) || parsedAmount <= 0) {
    return res.status(400).json({ error: 'Invalid amount' });
  }

  try {
    const pinValid = await verifyUserPin(studentId, pin);
    if (!pinValid) {
      return res.status(403).json({ error: 'Invalid PIN' });
    }

    const [vendorRows] = await pool.query(
      "SELECT id FROM users WHERE id = ? AND role = 'vendor'",
      [vendor_id],
    );
    if (!vendorRows.length) {
      return res.status(404).json({ error: 'Vendor not found' });
    }

    const studentWallet = await ensureWallet(studentId);
    const vendorWallet = await ensureWallet(vendor_id);

    await withTransaction(pool, async (conn) => {
      await transferBetweenWallets(conn, studentId, vendor_id, parsedAmount);
      await conn.query(
        'INSERT INTO transactions (wallet_id, recipient_id, amount, txn_type) VALUES (?, ?, ?, ?)',
        [studentWallet.wallet_id, vendor_id, parsedAmount, 'debit'],
      );
      await conn.query(
        'INSERT INTO transactions (wallet_id, recipient_id, amount, txn_type) VALUES (?, ?, ?, ?)',
        [vendorWallet.wallet_id, studentId, parsedAmount, 'credit'],
      );
    });

    res.json({ message: 'Payment successful' });
  } catch (err) {
    if (err instanceof PaymentError) return res.status(err.status).json(err.body);
    res.status(500).json({ error: err.message });
  }
});

router.post('/credit-feeding', authenticateToken, authorizeRole('admin'), async (req, res) => {
  const { student_id } = req.body;
  try {
    const wallet = await ensureWallet(student_id);
    await pool.query(
      'UPDATE wallets SET balance = balance + 100000 WHERE user_id = ?',
      [student_id],
    );
    await pool.query(
      'INSERT INTO transactions (wallet_id, recipient_id, amount, txn_type) VALUES (?, ?, ?, ?)',
      [wallet.wallet_id, student_id, 100000, 'credit'],
    );
    res.json({ message: 'Feeding funds credited successfully' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;

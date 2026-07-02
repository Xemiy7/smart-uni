const pool = require('../config/db');

const USER_LIST_QUERY = `
  SELECT u.id, u.username, u.email, u.role, u.status, u.password_hash, u.pin,
         u.contact_info, u.gender, u.date_of_birth, u.created_at, u.reviewed_at,
         st.sub_role, st.faculty AS staff_faculty, st.department AS staff_department,
         st.departments,
         v.business_name,
         s.matric_no, s.department AS student_department, s.level, s.faculty AS student_faculty
  FROM users u
  LEFT JOIN staff st ON u.id = st.staff_id
  LEFT JOIN vendors v ON u.id = v.vendor_id
  LEFT JOIN students s ON u.id = s.student_id
`;

function mapUserRow(row) {
  let departments = row.departments;
  if (typeof departments === 'string') {
    try {
      departments = JSON.parse(departments);
    } catch (_) {
      departments = [];
    }
  }
  return {
    ...row,
    departments,
    display_role:
      row.sub_role ||
      (row.role === 'vendor' ? 'vendor' : row.role),
  };
}

async function ensureWallet(userId) {
  const [existing] = await pool.query(
    'SELECT wallet_id FROM wallets WHERE user_id = ?',
    [userId],
  );
  if (existing.length === 0) {
    await pool.query('INSERT INTO wallets (user_id, balance) VALUES (?, 0)', [
      userId,
    ]);
  }
}

exports.getAllUsers = async (req, res) => {
  try {
    const [rows] = await pool.query(
      `${USER_LIST_QUERY} ORDER BY u.created_at DESC`,
    );
    res.json(rows.map(mapUserRow));
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
};

exports.getPendingRegistrations = async (req, res) => {
  try {
    const [rows] = await pool.query(
      `${USER_LIST_QUERY}
       WHERE u.status = 'pending' AND u.role IN ('vendor', 'staff')
       ORDER BY u.created_at ASC`,
    );
    res.json(rows.map(mapUserRow));
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
};

exports.approveRegistration = async (req, res) => {
  const { id } = req.params;
  const reviewerId = req.user.id;
  try {
    const [rows] = await pool.query(
      'SELECT id, role, status FROM users WHERE id = ?',
      [id],
    );
    if (!rows.length) {
      return res.status(404).json({ error: 'User not found' });
    }
    const user = rows[0];
    if (user.status !== 'pending') {
      return res.status(400).json({ error: 'User is not pending approval' });
    }
    if (!['vendor', 'staff'].includes(user.role)) {
      return res.status(400).json({ error: 'Only vendor and staff registrations require approval' });
    }

    await pool.query(
      `UPDATE users SET status = 'active', reviewed_by = ?, reviewed_at = NOW() WHERE id = ?`,
      [reviewerId, id],
    );
    await ensureWallet(id);

    res.json({ message: 'Registration approved. User can now log in.' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
};

exports.rejectRegistration = async (req, res) => {
  const { id } = req.params;
  const reviewerId = req.user.id;
  const { reason } = req.body;
  try {
    const [rows] = await pool.query(
      'SELECT id, status FROM users WHERE id = ?',
      [id],
    );
    if (!rows.length) {
      return res.status(404).json({ error: 'User not found' });
    }
    if (rows[0].status !== 'pending') {
      return res.status(400).json({ error: 'User is not pending approval' });
    }

    await pool.query(
      `UPDATE users SET status = 'rejected', reviewed_by = ?, reviewed_at = NOW() WHERE id = ?`,
      [reviewerId, id],
    );

    res.json({
      message: 'Registration rejected',
      reason: reason?.toString() || null,
    });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
};

exports.updateUserStatus = async (req, res) => {
  const { id } = req.params;
  const { status } = req.body;
  const allowed = ['active', 'inactive', 'rejected', 'pending'];
  if (!allowed.includes(status)) {
    return res.status(400).json({ error: 'Invalid status' });
  }
  try {
    if (Number(id) === Number(req.user.id)) {
      return res.status(400).json({ error: 'You cannot change your own status' });
    }
    await pool.query('UPDATE users SET status = ? WHERE id = ?', [status, id]);
    res.json({ message: `User ${id} status updated to ${status}` });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
};

exports.deleteUser = async (req, res) => {
  const { id } = req.params;
  try {
    if (Number(id) === Number(req.user.id)) {
      return res.status(400).json({ error: 'You cannot delete your own account' });
    }

    const [staffRows] = await pool.query(
      'SELECT sub_role FROM staff WHERE staff_id = ?',
      [id],
    );
    if (staffRows[0]?.sub_role === 'superadmin') {
      const [reviewerStaff] = await pool.query(
        'SELECT sub_role FROM staff WHERE staff_id = ?',
        [req.user.id],
      );
      if (reviewerStaff[0]?.sub_role !== 'superadmin' && req.user.role !== 'admin') {
        return res.status(403).json({ error: 'Cannot delete a superadmin account' });
      }
    }

    const [result] = await pool.query('DELETE FROM users WHERE id = ?', [id]);
    if (result.affectedRows === 0) {
      return res.status(404).json({ error: 'User not found' });
    }
    res.json({ message: 'User deleted successfully' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
};

exports.getWithdrawalRequests = async (req, res) => {
  try {
    const [rows] = await pool.query(
      'SELECT * FROM withdrawals WHERE status = "pending"',
    );
    res.json(rows);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
};

exports.approveWithdrawal = async (req, res) => {
  const { id } = req.params;
  try {
    await pool.query('UPDATE withdrawals SET status = "approved" WHERE id = ?', [
      id,
    ]);
    res.json({ message: `Withdrawal ${id} approved` });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
};

exports.rejectWithdrawal = async (req, res) => {
  const { id } = req.params;
  try {
    await pool.query('UPDATE withdrawals SET status = "rejected" WHERE id = ?', [
      id,
    ]);
    res.json({ message: `Withdrawal ${id} rejected` });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
};

exports.sendBroadcastMessage = async (req, res) => {
  const { senderId, text } = req.body;
  try {
    const [users] = await pool.query('SELECT id FROM users WHERE status = "active"');
    for (const user of users) {
      await pool.query(
        'INSERT INTO messages (sender, recipients, text) VALUES (?, ?, ?)',
        [senderId, user.id.toString(), text],
      );
    }
    res.json({ message: 'Broadcast message sent to all active users' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
};

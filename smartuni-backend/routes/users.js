// backend-app/routes/users.js
const express = require('express');
const router = express.Router();
const pool = require('../config/db');
const bcrypt = require('bcrypt');
const jwt = require('jsonwebtoken');
const {
  authenticateToken,
  authorizeRole,
  authorizeSuperAdmin,
} = require('../middleware/authMiddleware');
const {
  normalizeMatric,
  isValidMatric,
  calculateLevelFromMatric,
  getCurrentSemester,
} = require('../utils/matricUtils');

const DEFAULT_STUDENT_WALLET_CREDIT = 100000;

async function createStudentWalletWithWelcomeCredit(connection, userId) {
  const [walletResult] = await connection.query(
    'INSERT INTO wallets (user_id, balance) VALUES (?, ?)',
    [userId, DEFAULT_STUDENT_WALLET_CREDIT],
  );
  await connection.query(
    `INSERT INTO transactions (wallet_id, recipient_id, amount, txn_type, description, category, status)
     VALUES (?, ?, ?, 'credit', 'Welcome feeding allowance', 'accreditation', 'completed')`,
    [walletResult.insertId, userId, DEFAULT_STUDENT_WALLET_CREDIT],
  );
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


// ======================================================
// GET ALL FACULTIES
// ======================================================
router.get('/faculties', async (req, res) => {
  try {
    const [rows] = await pool.query('SELECT faculty_id, faculty_name, description FROM faculties ORDER BY faculty_name');
    res.json(rows);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// ======================================================
// GET DEPARTMENTS BY FACULTY
// ======================================================
router.get('/departments', async (req, res) => {
  const { faculty_id } = req.query;
  try {
    let query = 'SELECT department_id, department_name, faculty_id FROM departments';
    let params = [];
    
    if (faculty_id) {
      query += ' WHERE faculty_id = ?';
      params.push(faculty_id);
    }
    
    query += ' ORDER BY department_name';
    
    const [rows] = await pool.query(query, params);
    res.json(rows);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// ======================================================
// GET USER PROFILE (Protected)
// ======================================================
router.get('/profile', authenticateToken, async (req, res) => {
  try {
    console.log('Profile request for user ID:', req.user.id);
    const [rows] = await pool.query(
      `SELECT u.id, u.username, u.email, u.role, u.profile_image, u.gender,
              u.date_of_birth, u.contact_info, u.bio_quote, u.created_at,
              s.department, s.level, s.matric_no, s.faculty,
              st.sub_role, st.departments, st.faculty AS staff_faculty,
              st.department AS staff_department,
              v.business_name,
              w.balance AS wallet_balance,
              (SELECT COUNT(*) FROM student_friends sf WHERE sf.user_id = u.id) AS social_count
       FROM users u
       LEFT JOIN students s ON u.id = s.student_id
       LEFT JOIN staff st ON u.id = st.staff_id
       LEFT JOIN vendors v ON u.id = v.vendor_id
       LEFT JOIN wallets w ON u.id = w.user_id
       WHERE u.id = ?`,
      [req.user.id]
    );
    const user = rows[0];
    if (!user) {
      return res.status(404).json({ error: 'User not found' });
    }

    // Unified department field for all roles
    if (!user.department) {
      if (user.staff_department) {
        user.department = user.staff_department;
      } else if (user.departments) {
        let depts = user.departments;
        if (typeof depts === 'string') {
          try {
            depts = JSON.parse(depts);
          } catch (e) {
            depts = [];
          }
        }
        if (Array.isArray(depts) && depts.length > 0) {
          user.department = depts.join(', ');
        }
      }
    }

    // Parse departments JSON to array for staff users
    if (user && user.departments) {
      if (typeof user.departments === 'string') {
        try {
          user.departments = JSON.parse(user.departments);
        } catch (e) {
          user.departments = [];
        }
      }
      if (!Array.isArray(user.departments)) {
        user.departments = [];
      }
    }

    if (user.role === 'student') {
      const [studentRows] = await pool.query(
        'SELECT student_id, matric_no, faculty, department, level FROM students WHERE student_id = ?',
        [req.user.id],
      );
      if (studentRows.length > 0) {
        const student = studentRows[0];
        user.matric_no = student.matric_no;
        user.faculty = student.faculty;
        user.department = student.department;
        user.level = student.level;
      }

      if (user.matric_no && isValidMatric(user.matric_no)) {
        const computedLevel = calculateLevelFromMatric(user.matric_no);
        if (computedLevel && computedLevel !== user.level) {
          await pool.query(
            'UPDATE students SET level = ? WHERE student_id = ?',
            [computedLevel, req.user.id],
          );
          user.level = computedLevel;
        }
      }

      user.semester = getCurrentSemester();
      user.student_profile_incomplete =
        studentRows.length === 0 ||
        !user.matric_no ||
        !isValidMatric(user.matric_no) ||
        !user.department;
    }

    if (user.wallet_balance == null) {
      const wallet = await ensureWallet(req.user.id);
      user.wallet_balance = wallet.balance;
    }

    console.log('Profile data returned:', user);
    res.json(user);
  } catch (err) {
    console.error('Profile error:', err);
    res.status(500).json({ error: err.message });
  }
});


// ======================================================
// UPDATE USER
// ======================================================
// Only numeric ids reach this handler. Other single-segment paths such as
// /change-password and /change-pin are passed on to their own routes below.
router.put('/:id', (req, res, next) => {
  if (!/^\d+$/.test(req.params.id)) return next('route');
  next();
}, authenticateToken, async (req, res) => {
  const { id } = req.params;
  const isAdmin = req.user.role === 'admin';

  if (!isAdmin && String(req.user.id) !== id) {
    return res.status(403).json({ error: 'You can only update your own account' });
  }
  if (req.body.role !== undefined && !isAdmin) {
    return res.status(403).json({ error: 'Only an admin can change a role' });
  }

  try {
    const [rows] = await pool.query(
      'SELECT username, email, role FROM users WHERE id = ?',
      [id]
    );
    if (!rows.length) {
      return res.status(404).json({ error: 'User not found' });
    }
    const current = rows[0];
    const username = req.body.username ?? current.username;
    const email = req.body.email ?? current.email;
    const role = req.body.role ?? current.role;

    await pool.query(
      'UPDATE users SET username = ?, email = ?, role = ? WHERE id = ?',
      [username, email, role, id]
    );
    res.json({ message: 'User updated successfully' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});


// ======================================================
// DELETE USER (Admin Only)
// ======================================================
router.delete('/:id', authenticateToken, authorizeRole('admin'), async (req, res) => {
  const { id } = req.params;

  try {
    await pool.query('DELETE FROM users WHERE id = ?', [id]);
    res.json({ message: 'User deleted successfully' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});


// ======================================================
// STUDENT REGISTRATION
// ======================================================
router.post('/student', async (req, res) => {
  const { username, email, password, pin, matric_no, faculty, department, level, gender, date_of_birth, contact_info, profile_image } = req.body;
  const normalizedMatric = normalizeMatric(matric_no);
  const normalizedEmail = email?.toString().trim().toLowerCase() || '';

  if (!normalizedMatric) {
    return res.status(400).json({ error: 'Matric number is required' });
  }

  if (!isValidMatric(normalizedMatric)) {
    return res.status(400).json({
      error: 'Matric must follow format lcu/ug/22/23494 (LCU / UG or PG / entry year / 5-digit ID)',
    });
  }

  const computedLevel = calculateLevelFromMatric(normalizedMatric);

  if (!profile_image) {
    return res.status(400).json({ error: 'Profile picture is required' });
  }

  const connection = await pool.getConnection();

  try {
    const [existingEmail] = await connection.query(
      'SELECT id FROM users WHERE email = ?',
      [normalizedEmail],
    );
    if (existingEmail.length > 0) {
      return res.status(400).json({
        error: 'This email is already registered. Please sign in instead.',
      });
    }

    const [existingMatric] = await connection.query(
      'SELECT student_id FROM students WHERE matric_no = ?',
      [normalizedMatric],
    );
    if (existingMatric.length > 0) {
      return res.status(400).json({
        error: 'This matric number is already registered. Please sign in or use a different matric number.',
      });
    }

    const hashedPassword = await bcrypt.hash(password, 10);

    await connection.beginTransaction();

    const [result] = await connection.query(
      'INSERT INTO users (username, email, role, password_hash, pin, profile_image, gender, date_of_birth, contact_info) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
      [username, normalizedEmail, 'student', hashedPassword, pin ? pin.toString() : null, profile_image || null, gender || null, date_of_birth || null, contact_info || null],
    );

    const userId = result.insertId;

    await connection.query(
      'INSERT INTO students (student_id, matric_no, faculty, department, level) VALUES (?, ?, ?, ?, ?)',
      [userId, normalizedMatric, faculty, department, computedLevel || level],
    );

    await createStudentWalletWithWelcomeCredit(connection, userId);

    await connection.commit();

    const token = jwt.sign(
      { id: userId, role: 'student' },
      process.env.JWT_SECRET,
      { expiresIn: process.env.JWT_EXPIRES_IN },
    );

    res.json({
      message: 'Student registered successfully',
      userId,
      token,
      role: 'student',
      wallet_balance: DEFAULT_STUDENT_WALLET_CREDIT,
    });
  } catch (err) {
    await connection.rollback();

    if (err.code === 'ER_DUP_ENTRY') {
      if (err.message?.includes('matric_no')) {
        return res.status(400).json({
          error: 'This matric number is already registered. Please sign in or use a different matric number.',
        });
      }
      if (err.message?.includes('email')) {
        return res.status(400).json({
          error: 'This email is already registered. Please sign in instead.',
        });
      }
    }

    console.error('Student registration error:', err);
    res.status(500).json({ error: 'Registration failed. Please try again.' });
  } finally {
    connection.release();
  }
});


// ======================================================
// VENDOR REGISTRATION
// ======================================================
router.post('/vendor', async (req, res) => {
  const { username, email, password, pin, business_name, qr_code, gender, date_of_birth, contact_info, profile_image } = req.body;
  const normalizedEmail = email?.toString().trim().toLowerCase() || '';
  const withdrawalPin = pin?.toString() ?? '';

  if (!username?.toString().trim()) {
    return res.status(400).json({ error: 'Owner name is required' });
  }
  if (!business_name?.toString().trim()) {
    return res.status(400).json({ error: 'Restaurant name is required' });
  }
  if (!profile_image) {
    return res.status(400).json({ error: 'Restaurant logo/profile picture is required' });
  }
  if (withdrawalPin.length !== 4) {
    return res.status(400).json({ error: 'Withdrawal PIN must be exactly 4 digits' });
  }

  try {
    const [existing] = await pool.query('SELECT id FROM users WHERE email = ?', [normalizedEmail]);
    if (existing.length > 0) {
      return res.status(400).json({ error: 'Email already registered' });
    }

    const hashedPassword = await bcrypt.hash(password, 10);

    const [result] = await pool.query(
      'INSERT INTO users (username, email, role, password_hash, pin, profile_image, gender, date_of_birth, contact_info, status) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
      [username, normalizedEmail, 'vendor', hashedPassword, withdrawalPin, profile_image || null, gender || null, date_of_birth || null, contact_info || null, 'pending']
    );

    const userId = result.insertId;

    await pool.query(
      'INSERT INTO vendors (vendor_id, business_name, qr_code) VALUES (?, ?, ?)',
      [userId, business_name, qr_code]
    );

    res.json({
      message: 'Registration submitted. Awaiting superadmin approval.',
      userId,
      role: 'vendor',
      pending: true,
    });

  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});


// ======================================================
// ADMIN REGISTRATION (an existing admin or superadmin only; create the first
// admin with scripts/create-admin.js)
// ======================================================
router.post('/admin', authenticateToken, authorizeSuperAdmin, async (req, res) => {
  const { username, email, password, pin, role_title } = req.body;

  try {
    const [existing] = await pool.query('SELECT id FROM users WHERE email = ?', [email]);
    if (existing.length > 0) {
      return res.status(400).json({ error: 'Email already registered' });
    }

    const hashedPassword = await bcrypt.hash(password, 10);

    const [result] = await pool.query(
      'INSERT INTO users (username, email, role, password_hash, pin) VALUES (?, ?, ?, ?, ?)',
      [username, email, 'admin', hashedPassword, pin]
    );

    const userId = result.insertId;

    await pool.query(
      'INSERT INTO administrators (admin_id, role_title) VALUES (?, ?)',
      [userId, role_title]
    );

    await pool.query(
      'INSERT INTO wallets (user_id, balance) VALUES (?, 0)',
      [userId]
    );

    res.json({ message: 'Admin registered successfully', userId });

  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});


// ======================================================
// STAFF REGISTRATION
// ======================================================
router.post('/staff', async (req, res) => {
  const { username, email, password, pin, sub_role, faculty, department, departments, gender, date_of_birth, contact_info, profile_image } = req.body;
  try {
    if (sub_role === 'superadmin') {
      return res.status(403).json({
        error: 'Superadmin accounts cannot be created via public registration',
      });
    }
    if (!['lecturer', 'university_admin'].includes(sub_role)) {
      return res.status(400).json({ error: 'Invalid staff role for registration' });
    }

    const [existing] = await pool.query(
      'SELECT id FROM users WHERE email = ?', [email]
    );
    if (existing.length > 0) {
      return res.status(400).json({ error: 'Email already registered' });
    }
    const hashedPassword = await bcrypt.hash(password, 10);
    const [result] = await pool.query(
      'INSERT INTO users (username, email, role, password_hash, pin, profile_image, gender, date_of_birth, contact_info, status) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
      [username, email, 'staff', hashedPassword, pin, profile_image || null, gender || null, date_of_birth || null, contact_info || null, 'pending']
    );
    const userId = result.insertId;
    await pool.query(
      'INSERT INTO staff (staff_id, sub_role, faculty, department, departments) VALUES (?, ?, ?, ?, ?)',
      [userId, sub_role, faculty || null, department || null, JSON.stringify(departments || [])]
    );
    res.json({
      message: 'Registration submitted. Awaiting superadmin approval.',
      userId,
      role: 'staff',
      sub_role,
      pending: true,
    });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// ======================================================
// UPDATE PROFILE IMAGE
// ======================================================
router.put('/profile/image', authenticateToken, async (req, res) => {
  const { profile_image } = req.body;
  try {
    await pool.query(
      'UPDATE users SET profile_image = ? WHERE id = ?',
      [profile_image, req.user.id]
    );
    res.json({ message: 'Profile image updated successfully' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// ======================================================
// COMPLETE / UPDATE STUDENT ACADEMIC DETAILS
// ======================================================
router.put('/profile/student-details', authenticateToken, async (req, res) => {
  if (req.user.role !== 'student') {
    return res.status(403).json({ error: 'Only students can update academic details' });
  }

  const { matric_no, faculty, department } = req.body;
  const normalizedMatric = normalizeMatric(matric_no);
  const normalizedFaculty = faculty?.toString().trim() || '';
  const normalizedDepartment = department?.toString().trim() || '';

  if (!normalizedMatric || !normalizedFaculty || !normalizedDepartment) {
    return res.status(400).json({
      error: 'Matric number, faculty, and department are required',
    });
  }

  if (!isValidMatric(normalizedMatric)) {
    return res.status(400).json({
      error: 'Matric must follow format lcu/ug/22/23494 (LCU / UG or PG / entry year / 5-digit ID)',
    });
  }

  const normalizedLevel = calculateLevelFromMatric(normalizedMatric);

  const connection = await pool.getConnection();

  try {
    const [existingMatric] = await connection.query(
      'SELECT student_id FROM students WHERE matric_no = ? AND student_id != ?',
      [normalizedMatric, req.user.id],
    );
    if (existingMatric.length > 0) {
      return res.status(400).json({
        error: 'This matric number is already registered to another account',
      });
    }

    const [studentRows] = await connection.query(
      'SELECT student_id FROM students WHERE student_id = ?',
      [req.user.id],
    );

    await connection.beginTransaction();

    if (studentRows.length === 0) {
      await connection.query(
        'INSERT INTO students (student_id, matric_no, faculty, department, level) VALUES (?, ?, ?, ?, ?)',
        [req.user.id, normalizedMatric, normalizedFaculty, normalizedDepartment, normalizedLevel],
      );
    } else {
      await connection.query(
        'UPDATE students SET matric_no = ?, faculty = ?, department = ?, level = ? WHERE student_id = ?',
        [normalizedMatric, normalizedFaculty, normalizedDepartment, normalizedLevel, req.user.id],
      );
    }

    const [walletRows] = await connection.query(
      'SELECT user_id FROM wallets WHERE user_id = ?',
      [req.user.id],
    );
    if (walletRows.length === 0) {
      await createStudentWalletWithWelcomeCredit(connection, req.user.id);
    }

    await connection.commit();

    res.json({
      message: 'Student details saved successfully',
      matric_no: normalizedMatric,
      faculty: normalizedFaculty,
      department: normalizedDepartment,
      level: normalizedLevel,
      semester: getCurrentSemester(),
      student_profile_incomplete: false,
    });
  } catch (err) {
    await connection.rollback();

    if (err.code === 'ER_DUP_ENTRY' && err.message?.includes('matric_no')) {
      return res.status(400).json({
        error: 'This matric number is already registered to another account',
      });
    }

    console.error('Student details update error:', err);
    res.status(500).json({ error: 'Failed to save student details' });
  } finally {
    connection.release();
  }
});


// ======================================================
// UPDATE BASIC PROFILE INFO
// ======================================================
router.put('/profile/update', authenticateToken, async (req, res) => {
  const { username, contact_info, gender, date_of_birth } = req.body;
  try {
    if (!username?.toString().trim()) {
      return res.status(400).json({ error: 'Username is required' });
    }
    await pool.query(
      `UPDATE users SET username = ?, contact_info = ?, gender = ?, date_of_birth = ?
       WHERE id = ?`,
      [
        username.toString().trim(),
        contact_info?.toString().trim() || null,
        gender || null,
        date_of_birth || null,
        req.user.id,
      ],
    );
    res.json({ message: 'Profile updated successfully' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.put('/profile/quote', authenticateToken, async (req, res) => {
  const { bio_quote } = req.body;
  try {
    const trimmed = bio_quote?.toString().trim() ?? '';
    const value = trimmed.length > 0 ? trimmed.slice(0, 200) : null;
    await pool.query('UPDATE users SET bio_quote = ? WHERE id = ?', [
      value,
      req.user.id,
    ]);
    res.json({ message: 'Quote updated successfully', bio_quote: value });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// ======================================================
// CHANGE LOGIN PASSWORD
// ======================================================
router.put('/change-password', authenticateToken, async (req, res) => {
  const { current_password, pin, new_password } = req.body;

  if (!new_password || new_password.toString().length < 6) {
    return res.status(400).json({ error: 'New password must be at least 6 characters' });
  }

  try {
    const [rows] = await pool.query(
      'SELECT password_hash, pin FROM users WHERE id = ?',
      [req.user.id],
    );
    if (!rows.length) {
      return res.status(404).json({ error: 'User not found' });
    }

    const user = rows[0];
    let verified = false;

    if (current_password) {
      verified = await bcrypt.compare(current_password.toString(), user.password_hash);
    } else if (pin && pin.toString().length === 4) {
      verified = user.pin?.toString() === pin.toString();
    }

    if (!verified) {
      return res.status(403).json({
        error: 'Verification failed. Provide your current password or 4-digit PIN.',
      });
    }

    const hashed = await bcrypt.hash(new_password.toString(), 10);
    await pool.query('UPDATE users SET password_hash = ? WHERE id = ?', [
      hashed,
      req.user.id,
    ]);
    res.json({ message: 'Password changed successfully' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// ======================================================
// CHANGE FEEDING / TRANSACTION PIN
// ======================================================
router.put('/change-pin', authenticateToken, async (req, res) => {
  const { current_pin, new_pin } = req.body;

  if (!new_pin || new_pin.toString().length !== 4) {
    return res.status(400).json({ error: 'New PIN must be exactly 4 digits' });
  }
  if (!current_pin || current_pin.toString().length !== 4) {
    return res.status(400).json({ error: 'Current PIN is required' });
  }

  try {
    const [rows] = await pool.query('SELECT pin FROM users WHERE id = ?', [
      req.user.id,
    ]);
    if (!rows.length) {
      return res.status(404).json({ error: 'User not found' });
    }

    const stored = rows[0].pin?.toString() ?? '';
    if (stored !== current_pin.toString()) {
      return res.status(403).json({ error: 'Current PIN is incorrect' });
    }

    await pool.query('UPDATE users SET pin = ? WHERE id = ?', [
      new_pin.toString(),
      req.user.id,
    ]);
    res.json({ message: 'PIN changed successfully' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// ======================================================
// STUDENT SOCIAL CARD & FRIENDS
// ======================================================
router.get('/social/card', authenticateToken, async (req, res) => {
  try {
    const [rows] = await pool.query(
      `SELECT u.id, u.username, u.email, u.contact_info, u.profile_image,
              u.bio_quote,
              s.matric_no, s.department, s.level, s.faculty,
              (SELECT COUNT(*) FROM student_friends sf WHERE sf.user_id = u.id) AS social_count
       FROM users u
       LEFT JOIN students s ON u.id = s.student_id
       WHERE u.id = ?`,
      [req.user.id],
    );
    if (!rows.length) {
      return res.status(404).json({ error: 'User not found' });
    }
    res.json(rows[0]);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.get('/social/friends', authenticateToken, async (req, res) => {
  try {
    const [rows] = await pool.query(
      `SELECT u.id, u.username, u.email, u.contact_info, u.profile_image,
              s.matric_no, s.department, sf.created_at AS connected_at
       FROM student_friends sf
       JOIN users u ON sf.friend_id = u.id
       LEFT JOIN students s ON u.id = s.student_id
       WHERE sf.user_id = ?
       ORDER BY sf.created_at DESC`,
      [req.user.id],
    );
    res.json({ friends: rows, count: rows.length });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.post('/social/connect', authenticateToken, async (req, res) => {
  const friendId = parseInt(req.body.friend_id, 10);
  const userId = req.user.id;

  if (!friendId || Number.isNaN(friendId)) {
    return res.status(400).json({ error: 'friend_id is required' });
  }
  if (friendId === userId) {
    return res.status(400).json({ error: 'You cannot add yourself as a friend' });
  }

  try {
    const [friendRows] = await pool.query(
      'SELECT id, role FROM users WHERE id = ?',
      [friendId],
    );
    if (!friendRows.length) {
      return res.status(404).json({ error: 'Student not found' });
    }
    if (friendRows[0].role !== 'student') {
      return res.status(400).json({ error: 'You can only connect with students' });
    }

    await pool.query(
      'INSERT IGNORE INTO student_friends (user_id, friend_id) VALUES (?, ?), (?, ?)',
      [userId, friendId, friendId, userId],
    );

    const [countRows] = await pool.query(
      'SELECT COUNT(*) AS social_count FROM student_friends WHERE user_id = ?',
      [userId],
    );

    res.json({
      message: 'Friend connected successfully',
      social_count: countRows[0].social_count,
    });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// ======================================================
// SET / VERIFY FEEDING PIN (4 digits)
// ======================================================
router.post('/verify-pin', authenticateToken, async (req, res) => {
  const { pin } = req.body;
  if (!pin || pin.toString().length !== 4) {
    return res.status(400).json({ error: 'PIN must be exactly 4 digits' });
  }
  try {
    // Sets the PIN only when the account has none yet. Changing an existing
    // PIN goes through /change-pin, which asks for the current one.
    const [result] = await pool.query(
      "UPDATE users SET pin = ? WHERE id = ? AND (pin IS NULL OR pin = '')",
      [pin.toString(), req.user.id],
    );
    if (result.affectedRows === 0) {
      return res.status(409).json({
        error: 'A PIN is already set. Use change PIN to update it.',
      });
    }
    res.json({ success: true, message: 'PIN saved successfully' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// ======================================================
// LOGIN
// ======================================================
router.post('/login', async (req, res) => {
  const { email, password } = req.body;

  try {
    const [rows] = await pool.query('SELECT * FROM users WHERE email = ?', [email]);
    if (rows.length === 0) {
      return res.status(401).json({ error: 'Invalid email or password' });
    }

    const user = rows[0];
    const match = await bcrypt.compare(password, user.password_hash);

    if (!match) {
      return res.status(401).json({ error: 'Invalid email or password' });
    }

    const accountStatus = user.status || 'active';
    if (accountStatus === 'pending') {
      return res.status(403).json({
        error: 'Your account is awaiting superadmin approval. You will be able to log in once approved.',
        code: 'PENDING_APPROVAL',
      });
    }
    if (accountStatus === 'rejected') {
      return res.status(403).json({
        error: 'Your registration was not approved. Contact the university superadmin.',
        code: 'REGISTRATION_REJECTED',
      });
    }
    if (accountStatus === 'inactive') {
      return res.status(403).json({
        error: 'Your account has been deactivated. Contact support.',
        code: 'ACCOUNT_INACTIVE',
      });
    }

    let sub_role = null;
    if (user.role === 'staff') {
      const [staffRows] = await pool.query(
        'SELECT sub_role, departments FROM staff WHERE staff_id = ?', [user.id]
      );
      if (staffRows.length > 0) {
        sub_role = staffRows[0].sub_role;
      }
    }

    const token = jwt.sign(
      { id: user.id, role: user.role, sub_role: sub_role },
      process.env.JWT_SECRET,
      { expiresIn: process.env.JWT_EXPIRES_IN }
    );

    res.json({
      message: 'Login successful', token,
      role: user.role, sub_role: sub_role,
      userId: user.id, username: user.username
    });

  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});


// ======================================================
// EXPORT ROUTER (ONLY ONCE!)
// ======================================================
module.exports = router;

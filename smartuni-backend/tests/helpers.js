const bcrypt = require('bcrypt');
const jwt = require('jsonwebtoken');
const pool = require('../config/db');

const PASSWORD = 'password123';
let passwordHash;
let counter = 0;

// Empties every table that tests write to.
async function resetData() {
  const conn = await pool.getConnection();
  try {
    await conn.query('SET FOREIGN_KEY_CHECKS = 0');
    for (const table of [
      'transactions',
      'feeding_sessions',
      'transfer_sessions',
      'wallets',
      'students',
      'vendors',
      'administrators',
      'staff',
      'users',
    ]) {
      await conn.query(`TRUNCATE TABLE ${table}`);
    }
    await conn.query('SET FOREIGN_KEY_CHECKS = 1');
  } finally {
    conn.release();
  }
}

// Inserts a user straight into the database and returns it with a login token.
async function createUser({ role = 'student', pin = '1234', status = 'active', balance = 0 } = {}) {
  passwordHash ??= await bcrypt.hash(PASSWORD, 4);
  counter += 1;
  const email = `${role}${counter}@test.lcu.edu.ng`;

  const [result] = await pool.query(
    'INSERT INTO users (username, email, role, password_hash, pin, status) VALUES (?, ?, ?, ?, ?, ?)',
    [`${role} ${counter}`, email, role, passwordHash, pin, status],
  );
  const id = result.insertId;

  if (role === 'student') {
    await pool.query(
      'INSERT INTO students (student_id, matric_no, faculty, department, level) VALUES (?, ?, ?, ?, ?)',
      [id, `lcu/ug/22/${String(10000 + counter)}`, 'Science', 'Computer Science', '400'],
    );
  } else if (role === 'vendor') {
    await pool.query('INSERT INTO vendors (vendor_id, business_name) VALUES (?, ?)', [
      id,
      `Restaurant ${counter}`,
    ]);
  } else if (role === 'admin') {
    await pool.query('INSERT INTO administrators (admin_id, role_title) VALUES (?, ?)', [
      id,
      'Admin',
    ]);
  }
  await pool.query('INSERT INTO wallets (user_id, balance) VALUES (?, ?)', [id, balance]);

  const token = jwt.sign({ id, role, sub_role: null }, process.env.JWT_SECRET, {
    expiresIn: '1h',
  });
  return { id, email, role, token, auth: `Bearer ${token}` };
}

async function balanceOf(userId) {
  const [rows] = await pool.query('SELECT balance FROM wallets WHERE user_id = ?', [userId]);
  return Number(rows[0].balance);
}

async function pinOf(userId) {
  const [rows] = await pool.query('SELECT pin FROM users WHERE id = ?', [userId]);
  return rows[0].pin;
}

module.exports = { PASSWORD, pool, resetData, createUser, balanceOf, pinOf };

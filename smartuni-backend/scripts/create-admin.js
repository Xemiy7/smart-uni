// Creates an admin account from the server's command line. Use this for the
// first admin; after that, admins can be added through POST /auth/admin.
//
//   node scripts/create-admin.js <username> <email> <password> [role_title]
require('dotenv').config();
const bcrypt = require('bcrypt');
const pool = require('../config/db');

async function main() {
  const [username, email, password, roleTitle = 'Administrator'] = process.argv.slice(2);
  if (!username || !email || !password) {
    console.error('Usage: node scripts/create-admin.js <username> <email> <password> [role_title]');
    process.exitCode = 1;
    return;
  }
  if (password.length < 8) {
    console.error('Use a password of at least 8 characters.');
    process.exitCode = 1;
    return;
  }

  const normalizedEmail = email.trim().toLowerCase();
  const [existing] = await pool.query('SELECT id FROM users WHERE email = ?', [normalizedEmail]);
  if (existing.length) {
    console.error('That email is already registered.');
    process.exitCode = 1;
    return;
  }

  const hash = await bcrypt.hash(password, 10);
  const [result] = await pool.query(
    "INSERT INTO users (username, email, role, password_hash) VALUES (?, ?, 'admin', ?)",
    [username, normalizedEmail, hash],
  );
  await pool.query('INSERT INTO administrators (admin_id, role_title) VALUES (?, ?)', [
    result.insertId,
    roleTitle,
  ]);
  await pool.query('INSERT INTO wallets (user_id, balance) VALUES (?, 0)', [result.insertId]);
  console.log(`Admin created with id ${result.insertId}.`);
}

main()
  .catch((err) => {
    console.error(err.message);
    process.exitCode = 1;
  })
  .finally(() => pool.end());

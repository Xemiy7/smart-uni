require('dotenv').config();
const pool = require('../config/db');

(async () => {
  await pool.query(`
    CREATE TABLE IF NOT EXISTS feeding_sessions (
      session_id VARCHAR(64) PRIMARY KEY,
      student_id INT NOT NULL,
      vendor_id INT NOT NULL,
      amount DECIMAL(10,2) NOT NULL,
      status ENUM('pending','completed','expired','cancelled') DEFAULT 'pending',
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
      expires_at DATETIME NOT NULL,
      completed_at DATETIME NULL
    )
  `);
  console.log('feeding_sessions table ready');
  process.exit(0);
})().catch((err) => {
  console.error(err.message);
  process.exit(1);
});

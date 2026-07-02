require('dotenv').config();
const pool = require('../config/db');

(async () => {
  const tables = ['users', 'students', 'staff'];
  for (const table of tables) {
    const [rows] = await pool.query(`SHOW COLUMNS FROM ${table}`);
    console.log(`${table}:`, rows.map((r) => r.Field).join(', '));
  }
  process.exit(0);
})();

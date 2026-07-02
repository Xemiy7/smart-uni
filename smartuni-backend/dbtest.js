require('dotenv').config();
const pool = require('./config/db');

(async () => {
  try {
    const [rows] = await pool.query('SELECT DATABASE() AS db');
    console.log('Connected to:', rows[0].db);
  } catch (err) {
    console.error('Connection failed:', err.message);
  }
})();

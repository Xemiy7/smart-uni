require('dotenv').config();
const pool = require('../config/db');

(async () => {
  const [rows] = await pool.query(`
    SELECT u.id, u.email, u.username, s.matric_no, s.faculty, s.department, s.level
    FROM users u
    LEFT JOIN students s ON u.id = s.student_id
    WHERE u.email LIKE '%adetunji%' OR u.username LIKE '%adetunji%'
  `);
  console.log(JSON.stringify(rows, null, 2));
  process.exit(0);
})();

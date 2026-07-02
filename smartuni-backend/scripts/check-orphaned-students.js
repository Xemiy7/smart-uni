require('dotenv').config();
const pool = require('../config/db');

(async () => {
  const [orphaned] = await pool.query(`
    SELECT u.id, u.email, u.username, u.created_at
    FROM users u
    LEFT JOIN students s ON u.id = s.student_id
    WHERE u.role = 'student' AND s.student_id IS NULL
  `);
  console.log('Orphaned student users:', orphaned.length);
  orphaned.forEach((u) => console.log(` - ${u.id} ${u.email}`));

  const [ok] = await pool.query(`
    SELECT u.email, s.department, s.level, s.matric_no
    FROM users u
    JOIN students s ON u.id = s.student_id
    ORDER BY u.id DESC
    LIMIT 5
  `);
  console.log('\nRecent valid students:');
  ok.forEach((s) => console.log(s));
  process.exit(0);
})();

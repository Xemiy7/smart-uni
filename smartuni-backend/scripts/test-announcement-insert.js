require('dotenv').config();
const pool = require('../config/db');

(async () => {
  const [staffUsers] = await pool.query(
    'SELECT u.id FROM users u JOIN staff s ON u.id = s.staff_id LIMIT 1',
  );
  if (staffUsers.length === 0) {
    console.log('No staff user found to test');
    process.exit(0);
  }
  const staffId = staffUsers[0].id;
  await pool.query(
    `INSERT INTO announcements
     (title, content, created_by, target_role, target_department, target_level)
     VALUES ('fk_test', 'fk_test', ?, 'student', 'CS', '100')`,
    [staffId],
  );
  console.log('Insert OK for staff id', staffId);
  await pool.query(
    "DELETE FROM announcements WHERE title = 'fk_test' AND content = 'fk_test'",
  );
  process.exit(0);
})().catch((err) => {
  console.error(err.message);
  process.exit(1);
});

require('dotenv').config();
const pool = require('../config/db');

const sql = `SELECT u.id, u.username, u.email, u.role, u.profile_image, u.gender,
              u.date_of_birth, u.contact_info, u.created_at,
              s.department, s.level, s.matric_no, s.faculty,
              st.sub_role, st.departments, st.faculty AS staff_faculty,
              st.department AS staff_department,
              v.business_name,
              w.balance AS wallet_balance
       FROM users u
       LEFT JOIN students s ON u.id = s.student_id
       LEFT JOIN staff st ON u.id = st.staff_id
       LEFT JOIN vendors v ON u.id = v.vendor_id
       LEFT JOIN wallets w ON u.id = w.user_id
       LIMIT 1`;

pool
  .query(sql)
  .then(([rows]) => {
    console.log('Profile query OK, sample:', rows[0]?.username ?? 'no users');
    process.exit(0);
  })
  .catch((err) => {
    console.error('Profile query failed:', err.message);
    process.exit(1);
  });

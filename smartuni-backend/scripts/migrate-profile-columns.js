require('dotenv').config();
const pool = require('../config/db');

const alterations = [
  'ALTER TABLE users ADD COLUMN profile_image VARCHAR(255) DEFAULT NULL',
  "ALTER TABLE users ADD COLUMN gender ENUM('male','female','other') DEFAULT NULL",
  'ALTER TABLE users ADD COLUMN date_of_birth DATE DEFAULT NULL',
  'ALTER TABLE users ADD COLUMN contact_info VARCHAR(20) DEFAULT NULL',
  'ALTER TABLE students ADD COLUMN faculty VARCHAR(100) DEFAULT NULL',
  'ALTER TABLE staff ADD COLUMN faculty VARCHAR(100) DEFAULT NULL',
  'ALTER TABLE staff ADD COLUMN department VARCHAR(100) DEFAULT NULL',
];

(async () => {
  for (const sql of alterations) {
    try {
      await pool.query(sql);
      console.log('Applied:', sql);
    } catch (err) {
      if (err.code === 'ER_DUP_FIELDNAME') {
        console.log('Already exists:', sql.split(' ')[5]);
      } else {
        console.error('Failed:', err.message);
      }
    }
  }
  process.exit(0);
})();

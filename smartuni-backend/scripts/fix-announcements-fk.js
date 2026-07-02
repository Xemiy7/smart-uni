require('dotenv').config();
const pool = require('../config/db');

(async () => {
  try {
    const [constraints] = await pool.query(`
      SELECT CONSTRAINT_NAME, REFERENCED_TABLE_NAME, REFERENCED_COLUMN_NAME
      FROM information_schema.KEY_COLUMN_USAGE
      WHERE TABLE_SCHEMA = DATABASE()
        AND TABLE_NAME = 'announcements'
        AND COLUMN_NAME = 'created_by'
        AND REFERENCED_TABLE_NAME IS NOT NULL
    `);

    for (const row of constraints) {
      console.log(
        `Dropping FK ${row.CONSTRAINT_NAME} -> ${row.REFERENCED_TABLE_NAME}.${row.REFERENCED_COLUMN_NAME}`,
      );
      await pool.query(
        `ALTER TABLE announcements DROP FOREIGN KEY \`${row.CONSTRAINT_NAME}\``,
      );
    }

    const [existing] = await pool.query(`
      SELECT CONSTRAINT_NAME
      FROM information_schema.KEY_COLUMN_USAGE
      WHERE TABLE_SCHEMA = DATABASE()
        AND TABLE_NAME = 'announcements'
        AND COLUMN_NAME = 'created_by'
        AND REFERENCED_TABLE_NAME = 'users'
    `);

    if (existing.length === 0) {
      await pool.query(`
        ALTER TABLE announcements
        ADD CONSTRAINT announcements_created_by_users_fk
        FOREIGN KEY (created_by) REFERENCES users(id) ON DELETE CASCADE
      `);
      console.log('Added FK announcements.created_by -> users.id');
    } else {
      console.log('FK to users.id already exists');
    }

    console.log('Announcements FK migration complete');
    process.exit(0);
  } catch (err) {
    console.error('Migration failed:', err.message);
    process.exit(1);
  }
})();

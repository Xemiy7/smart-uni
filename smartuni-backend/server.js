require('dotenv').config();
const express = require('express');
const http = require('http');
const socketIo = require('socket.io');
const cors = require('cors');
const pool = require('./config/db'); // DB connection

const app = express();
const server = http.createServer(app);
const io = socketIo(server, { cors: { origin: "*" } });

// ===============================
// MIDDLEWARE
// ===============================
app.use(cors());
app.use(express.json({ limit: '10mb' }));

// ===============================
// TEST DATABASE CONNECTION
// ===============================
app.get('/ping', async (req, res) => {
  try {
    const [rows] = await pool.query('SELECT DATABASE() AS db');
    res.json({ connectedTo: rows[0].db });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// ===============================
// WEBSOCKET CONNECTION
// ===============================
io.on('connection', (socket) => {
  console.log('User connected:', socket.id);
  socket.on('disconnect', () => {
    console.log('User disconnected:', socket.id);
  });
});

// ===============================
// ROUTES
// ===============================
const usersRouter = require('./routes/users');
app.use('/auth', usersRouter);

const walletRoutes = require('./routes/wallet');
app.use('/wallet', walletRoutes);

const vendorRoutes = require('./routes/vendorRoutes');
app.use('/vendor', vendorRoutes);

const notificationRoutes = require('./routes/notificationRoutes');
app.use('/notifications', notificationRoutes);

const messageRoutes = require('./routes/messageRoutes');
app.use('/messages', messageRoutes);

const adminRoutes = require('./routes/adminRoutes');
app.use('/admin', adminRoutes);

const announcementRoutes = require('./routes/announcementRoutes');
app.use('/announcements', announcementRoutes);

const staffMessageRoutes = require('./routes/staffMessageRoutes');
app.use('/staff/messages', staffMessageRoutes);

const vendorListRoutes = require('./routes/vendorListRoutes');
app.use('/vendors/list', vendorListRoutes);

// ===============================
// GLOBAL ERROR HANDLER
// ===============================
app.use((err, req, res, next) => {
  console.error(err.stack);
  res.status(500).json({ error: 'Something went wrong!' });
});

// ===============================
// ENSURE USER PROFILE COLUMNS EXIST
// ===============================
async function ensureAnnouncementsForeignKey() {
  try {
    const [constraints] = await pool.query(`
      SELECT CONSTRAINT_NAME, REFERENCED_TABLE_NAME
      FROM information_schema.KEY_COLUMN_USAGE
      WHERE TABLE_SCHEMA = DATABASE()
        AND TABLE_NAME = 'announcements'
        AND COLUMN_NAME = 'created_by'
        AND REFERENCED_TABLE_NAME IS NOT NULL
    `);

    for (const row of constraints) {
      if (row.REFERENCED_TABLE_NAME === 'users') continue;
      await pool.query(
        `ALTER TABLE announcements DROP FOREIGN KEY \`${row.CONSTRAINT_NAME}\``,
      );
    }

    const [usersFk] = await pool.query(`
      SELECT CONSTRAINT_NAME
      FROM information_schema.KEY_COLUMN_USAGE
      WHERE TABLE_SCHEMA = DATABASE()
        AND TABLE_NAME = 'announcements'
        AND COLUMN_NAME = 'created_by'
        AND REFERENCED_TABLE_NAME = 'users'
    `);

    if (usersFk.length === 0) {
      await pool.query(`
        ALTER TABLE announcements
        ADD CONSTRAINT announcements_created_by_users_fk
        FOREIGN KEY (created_by) REFERENCES users(id) ON DELETE CASCADE
      `);
    }
  } catch (err) {
    console.warn('Announcements FK migration:', err.message);
  }
}

async function ensureFeedingSessionsTable() {
  try {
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
  } catch (err) {
    console.warn('Feeding sessions table migration:', err.message);
  }

  try {
    await pool.query(
      'ALTER TABLE transactions ADD COLUMN description VARCHAR(255) DEFAULT NULL',
    );
  } catch (err) {
    if (err.code !== 'ER_DUP_FIELDNAME') {
      console.warn('Transactions description column:', err.message);
    }
  }

  try {
    await pool.query(
      'ALTER TABLE transactions ADD COLUMN reference_no VARCHAR(32) DEFAULT NULL',
    );
  } catch (err) {
    if (err.code !== 'ER_DUP_FIELDNAME') {
      console.warn('Transactions reference_no column:', err.message);
    }
  }

  try {
    await pool.query(
      'ALTER TABLE feeding_sessions ADD COLUMN reference_no VARCHAR(32) DEFAULT NULL',
    );
  } catch (err) {
    if (err.code !== 'ER_DUP_FIELDNAME') {
      console.warn('Feeding sessions reference_no column:', err.message);
    }
  }
}

async function ensureTransferSessionsTable() {
  try {
    await pool.query(`
      CREATE TABLE IF NOT EXISTS transfer_sessions (
        session_id VARCHAR(64) PRIMARY KEY,
        sender_id INT NOT NULL,
        receiver_id INT NULL,
        amount DECIMAL(10,2) NOT NULL,
        status ENUM('pending','completed','expired','cancelled') DEFAULT 'pending',
        reference_no VARCHAR(32) DEFAULT NULL,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        expires_at DATETIME NOT NULL,
        completed_at DATETIME NULL
      )
    `);
  } catch (err) {
    console.warn('Transfer sessions table migration:', err.message);
  }

  const txnColumns = [
    "ALTER TABLE transactions ADD COLUMN category VARCHAR(32) DEFAULT NULL",
    "ALTER TABLE transactions ADD COLUMN status ENUM('completed','failed','pending') DEFAULT 'completed'",
  ];

  for (const sql of txnColumns) {
    try {
      await pool.query(sql);
    } catch (err) {
      if (err.code !== 'ER_DUP_FIELDNAME') {
        console.warn('Transactions column migration:', err.message);
      }
    }
  }
}

async function ensureStudentFriendsTable() {
  try {
    await pool.query(`
      CREATE TABLE IF NOT EXISTS student_friends (
        id INT AUTO_INCREMENT PRIMARY KEY,
        user_id INT NOT NULL,
        friend_id INT NOT NULL,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        UNIQUE KEY unique_friendship (user_id, friend_id),
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
        FOREIGN KEY (friend_id) REFERENCES users(id) ON DELETE CASCADE
      )
    `);
  } catch (err) {
    console.warn('Student friends table migration:', err.message);
  }
}

async function ensureUserProfileColumns() {
  const alterations = [
    'ALTER TABLE users ADD COLUMN profile_image VARCHAR(255) DEFAULT NULL',
    "ALTER TABLE users ADD COLUMN gender ENUM('male','female','other') DEFAULT NULL",
    'ALTER TABLE users ADD COLUMN date_of_birth DATE DEFAULT NULL',
    'ALTER TABLE users ADD COLUMN contact_info VARCHAR(20) DEFAULT NULL',
    'ALTER TABLE users ADD COLUMN bio_quote VARCHAR(200) DEFAULT NULL',
    'ALTER TABLE students ADD COLUMN faculty VARCHAR(100) DEFAULT NULL',
    'ALTER TABLE staff ADD COLUMN faculty VARCHAR(100) DEFAULT NULL',
    'ALTER TABLE staff ADD COLUMN department VARCHAR(100) DEFAULT NULL',
  ];

  for (const sql of alterations) {
    try {
      await pool.query(sql);
    } catch (err) {
      if (err.code !== 'ER_DUP_FIELDNAME') {
        console.warn('Profile column migration:', err.message);
      }
    }
  }

  try {
    await pool.query(
      'ALTER TABLE users MODIFY COLUMN profile_image MEDIUMTEXT DEFAULT NULL',
    );
  } catch (err) {
    console.warn('Profile image column resize:', err.message);
  }
}

async function ensureUserStatusColumn() {
  const alterations = [
    "ALTER TABLE users ADD COLUMN status ENUM('pending','active','rejected','inactive') DEFAULT 'active'",
    'ALTER TABLE users ADD COLUMN reviewed_by INT DEFAULT NULL',
    'ALTER TABLE users ADD COLUMN reviewed_at TIMESTAMP NULL DEFAULT NULL',
  ];
  for (const sql of alterations) {
    try {
      await pool.query(sql);
    } catch (err) {
      if (err.code !== 'ER_DUP_FIELDNAME') {
        console.warn('User status migration:', err.message);
      }
    }
  }
}

async function ensureAnnouncementCoverImage() {
  try {
    await pool.query(
      'ALTER TABLE announcements ADD COLUMN cover_image MEDIUMTEXT DEFAULT NULL',
    );
  } catch (err) {
    if (err.code !== 'ER_DUP_FIELDNAME') {
      console.warn('Announcement cover_image migration:', err.message);
    }
  }
}

async function ensureFacultyTables() {
  const lcuFaculties = require('./data/lcu_faculties');

  await pool.query(`
    CREATE TABLE IF NOT EXISTS faculties (
      faculty_id INT AUTO_INCREMENT PRIMARY KEY,
      faculty_name VARCHAR(150) UNIQUE NOT NULL,
      description TEXT,
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    )
  `);

  await pool.query(`
    CREATE TABLE IF NOT EXISTS departments (
      department_id INT AUTO_INCREMENT PRIMARY KEY,
      department_name VARCHAR(150) NOT NULL,
      faculty_id INT NOT NULL,
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
      FOREIGN KEY (faculty_id) REFERENCES faculties(faculty_id) ON DELETE CASCADE,
      UNIQUE KEY unique_dept_faculty (department_name, faculty_id)
    )
  `);

  const [existing] = await pool.query('SELECT COUNT(*) AS count FROM faculties');
  if (existing[0].count === 0) {
    for (const faculty of lcuFaculties) {
      const [result] = await pool.query(
        'INSERT INTO faculties (faculty_name, description) VALUES (?, ?)',
        [faculty.faculty_name, 'Lead City University'],
      );
      for (const dept of faculty.departments) {
        await pool.query(
          'INSERT INTO departments (department_name, faculty_id) VALUES (?, ?)',
          [dept, result.insertId],
        );
      }
    }
    console.log('Seeded Lead City University faculties and departments');
  } else {
    for (const faculty of lcuFaculties) {
      const [rows] = await pool.query(
        'SELECT faculty_id FROM faculties WHERE faculty_name = ?',
        [faculty.faculty_name],
      );
      let facultyId;
      if (rows.length === 0) {
        const [result] = await pool.query(
          'INSERT INTO faculties (faculty_name, description) VALUES (?, ?)',
          [faculty.faculty_name, 'Lead City University'],
        );
        facultyId = result.insertId;
      } else {
        facultyId = rows[0].faculty_id;
      }
      for (const dept of faculty.departments) {
        await pool.query(
          'INSERT IGNORE INTO departments (department_name, faculty_id) VALUES (?, ?)',
          [dept, facultyId],
        );
      }
    }
    console.log('Synced Lead City University faculties and departments');
  }
}

// ===============================
// START SERVER
// ===============================
const PORT = process.env.PORT || 3000;
Promise.all([
  ensureUserProfileColumns(),
  ensureUserStatusColumn(),
  ensureAnnouncementsForeignKey(),
  ensureAnnouncementCoverImage(),
  ensureFeedingSessionsTable(),
  ensureTransferSessionsTable(),
  ensureStudentFriendsTable(),
  ensureFacultyTables(),
])
  .then(() => {
    server.listen(PORT, '0.0.0.0', () => {
      console.log(`SmartUni backend running on http://0.0.0.0:${PORT}`);
    });
  })
  .catch((err) => {
    console.error('Failed to prepare database:', err.message);
    server.listen(PORT, '0.0.0.0', () => {
      console.log(`SmartUni backend running on http://0.0.0.0:${PORT}`);
    });
  });

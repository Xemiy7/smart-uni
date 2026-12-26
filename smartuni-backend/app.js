// The Express app, without starting a server, so tests can import it.
require('dotenv').config();
const express = require('express');
const cors = require('cors');
const pool = require('./config/db');

const app = express();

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

module.exports = app;

// server/app.js
require('dotenv').config();
const express = require('express');
const pool = require('./config/db');

const app = express();
app.use(express.json());

// Test route to check DB connection
app.get('/ping', async (req, res) => {
  try {
    const [rows] = await pool.query('SELECT DATABASE() AS db');
    res.json({ connectedTo: rows[0].db });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = app;

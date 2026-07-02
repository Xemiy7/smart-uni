const express = require('express');
const router = express.Router();
const pool = require('../config/db');
const { authenticateToken } = require('../middleware/authMiddleware');

const ANNOUNCEMENT_SENDER_SELECT = `
  SELECT a.*,
         u.username AS sender_name,
         u.profile_image AS sender_image,
         u.role AS sender_role,
         st.sub_role AS sender_sub_role
  FROM announcements a
  LEFT JOIN users u ON a.created_by = u.id
  LEFT JOIN staff st ON st.staff_id = u.id AND u.role = 'staff'
`;

function normalizeLevel(level) {
  if (!level || level === 'All Levels' || String(level).toLowerCase() === 'all') {
    return 'all';
  }
  const match = String(level).match(/^(\d+)/);
  return match ? match[1] : String(level);
}

// Send general message (university_admin and superadmin only)
router.post('/general', authenticateToken, async (req, res) => {
  const { title, content, cover_image } = req.body;
  const senderId = req.user.id;
  const subRole = req.user.sub_role;

  if (subRole !== 'university_admin' && subRole !== 'superadmin') {
    return res.status(403).json({
      error: 'Only university admins and superadmins can send general messages',
    });
  }

  if (!title || !content) {
    return res.status(400).json({
      error: 'Title and content are required',
    });
  }

  if (!cover_image || !String(cover_image).trim()) {
    return res.status(400).json({
      error: 'Cover image is required for general messages',
    });
  }

  try {
    await pool.query(
      `INSERT INTO announcements
       (title, content, cover_image, created_by, target_role, target_department, target_level)
       VALUES (?, ?, ?, ?, 'all', NULL, NULL)`,
      [title, content, cover_image, senderId],
    );
    res.json({ message: 'General message sent successfully' });
  } catch (err) {
    console.error('Error sending general message:', err);
    res.status(500).json({ error: err.message });
  }
});

// Send department message (lecturers, university_admin, superadmin)
router.post('/department', authenticateToken, async (req, res) => {
  const { title, content, department, level, cover_image } = req.body;
  const senderId = req.user.id;
  const subRole = req.user.sub_role;

  if (!title || !content || !department) {
    return res.status(400).json({
      error: 'Title, content, and department are required',
    });
  }

  if (subRole !== 'lecturer' && subRole !== 'university_admin' && subRole !== 'superadmin') {
    return res.status(403).json({
      error: 'Only lecturers, university admins, and superadmins can send department messages',
    });
  }

  try {
    if (subRole === 'lecturer') {
      const [staffRows] = await pool.query(
        'SELECT departments FROM staff WHERE staff_id = ?',
        [senderId],
      );
      if (staffRows.length > 0) {
        let depts = [];
        const rawDepts = staffRows[0].departments;
        if (rawDepts) {
          depts = typeof rawDepts === 'string' ? JSON.parse(rawDepts) : rawDepts;
          if (!Array.isArray(depts)) depts = [];
        }
        if (!depts.includes(department)) {
          return res.status(403).json({
            error: 'You are not registered to teach in this department',
          });
        }
      } else {
        return res.status(403).json({
          error: 'Staff record not found',
        });
      }
    }

    const normalizedLevel = normalizeLevel(level);
    const imageValue =
      cover_image && String(cover_image).trim() ? cover_image : null;

    await pool.query(
      `INSERT INTO announcements
       (title, content, cover_image, created_by, target_role, target_department, target_level)
       VALUES (?, ?, ?, ?, 'student', ?, ?)`,
      [title, content, imageValue, senderId, department, normalizedLevel],
    );
    res.json({ message: 'Department message sent successfully' });
  } catch (err) {
    console.error('Error sending department message:', err);
    res.status(500).json({ error: err.message });
  }
});

router.get('/history', authenticateToken, async (req, res) => {
  const senderId = req.user.id;
  try {
    const [rows] = await pool.query(
      `${ANNOUNCEMENT_SENDER_SELECT}
       WHERE a.created_by = ?
       ORDER BY a.created_at DESC`,
      [senderId],
    );
    res.json(rows);
  } catch (err) {
    console.error('Error getting message history:', err);
    res.status(500).json({ error: err.message });
  }
});

router.get('/received', authenticateToken, async (req, res) => {
  try {
    const [rows] = await pool.query(
      `${ANNOUNCEMENT_SENDER_SELECT}
       WHERE a.target_role = 'all'
       ORDER BY a.created_at DESC`,
    );
    res.json(rows);
  } catch (err) {
    console.error('Error getting received messages:', err);
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;

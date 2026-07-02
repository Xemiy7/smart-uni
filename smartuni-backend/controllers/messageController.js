const pool = require('../config/db');

// Admin/Superadmin sends a general message (broadcast to all)
exports.sendGeneralMessage = async (req, res) => {
  const { senderId, title, text } = req.body;
  try {
    // Insert announcement for all users
    await pool.query(
      'INSERT INTO announcements (title, content, created_by, target_role, target_department, target_level) VALUES (?, ?, ?, "all", NULL, NULL)',
      [title, text, senderId]
    );
    res.json({ message: 'General message sent to all users successfully' });
  } catch (err) {
    console.error('Error sending general message:', err);
    res.status(500).json({ error: err.message });
  }
};

// Staff sends message to students in a department/level
exports.sendDepartmentMessage = async (req, res) => {
  const { senderId, title, text, department, level } = req.body;
  try {
    // Insert announcement for specific department/level
    await pool.query(
      'INSERT INTO announcements (title, content, created_by, target_role, target_department, target_level) VALUES (?, ?, ?, "student", ?, ?)',
      [title, text, senderId, department, level || 'all']
    );
    res.json({ message: `Message sent to ${department}${level && level !== 'all' ? ' - ' + level : ''} department` });
  } catch (err) {
    console.error('Error sending department message:', err);
    res.status(500).json({ error: err.message });
  }
};

// Get messages for a user (students see relevant announcements)
exports.getMessages = async (req, res) => {
  const { userId } = req.params;
  try {
    // Get user's department and level
    const [userRows] = await pool.query(
      'SELECT department, level FROM students WHERE student_id = ?',
      [userId]
    );
    
    const user = userRows[0] || {};
    const userDept = user.department;
    const userLevel = user.level;
    
    // Get announcements relevant to this user
    // - General messages (target_role = 'all')
    // - Messages for their department and level
    const [rows] = await pool.query(
      `SELECT a.*, u.username as sender_name 
       FROM announcements a 
       JOIN users u ON a.created_by = u.id
       WHERE (a.target_role = 'all') 
       OR (a.target_role = 'student' AND a.target_department = ? AND (a.target_level = ? OR a.target_level = 'all'))
       ORDER BY a.created_at DESC`,
      [userDept, userLevel]
    );
    res.json(rows);
  } catch (err) {
    console.error('Error getting messages:', err);
    res.status(500).json({ error: err.message });
  }
};

// Get all announcements (for admin dashboard)
exports.getAllAnnouncements = async (req, res) => {
  try {
    const [rows] = await pool.query(
      `SELECT a.*, u.username as sender_name 
       FROM announcements a 
       JOIN users u ON a.created_by = u.id
       ORDER BY a.created_at DESC`
    );
    res.json(rows);
  } catch (err) {
    console.error('Error getting announcements:', err);
    res.status(500).json({ error: err.message });
  }
};

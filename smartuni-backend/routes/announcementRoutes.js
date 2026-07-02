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

function parseDepartments(raw) {
  if (!raw) return [];
  let depts = raw;
  if (typeof depts === 'string') {
    try {
      depts = JSON.parse(depts);
    } catch (e) {
      return depts.trim() ? [depts.trim()] : [];
    }
  }
  return Array.isArray(depts) ? depts.filter(Boolean) : [];
}

async function getStaffDepartments(userId) {
  const [rows] = await pool.query(
    'SELECT department, departments FROM staff WHERE staff_id = ?',
    [userId],
  );
  if (rows.length === 0) return [];

  const depts = parseDepartments(rows[0].departments);
  if (depts.length > 0) return depts;
  if (rows[0].department) return [rows[0].department];
  return [];
}

async function resolveStaffSubRole(req) {
  if (req.user.sub_role) return req.user.sub_role;
  const [rows] = await pool.query(
    'SELECT sub_role FROM staff WHERE staff_id = ?',
    [req.user.id],
  );
  return rows[0]?.sub_role ?? null;
}

function isStaffAdminSubRole(subRole) {
  return subRole === 'university_admin' || subRole === 'superadmin';
}

async function getStaffDepartmentAnnouncements(userId, subRole) {
  if (isStaffAdminSubRole(subRole)) {
    return [];
  }

  const staffDepartments = await getStaffDepartments(userId);
  const conditions = ['a.created_by = ?'];
  const params = [userId];

  if (staffDepartments.length > 0) {
    const placeholders = staffDepartments.map(() => '?').join(', ');
    conditions.push(`a.target_department IN (${placeholders})`);
    params.push(...staffDepartments);
  }

  const [rows] = await pool.query(
    `${ANNOUNCEMENT_SENDER_SELECT}
     WHERE a.target_role = 'student'
       AND (${conditions.join(' OR ')})
     ORDER BY a.created_at DESC`,
    params,
  );
  return rows;
}

router.get('/', authenticateToken, async (req, res) => {
  try {
    const userId = req.user.id;
    const role = req.user.role;
    const scope = req.query.scope?.toString() || 'all';

    if (role === 'student') {
      const [userRows] = await pool.query(
        'SELECT department, level FROM students WHERE student_id = ?',
        [userId],
      );
      const user = userRows[0] || {};

      if (scope === 'general') {
        const [rows] = await pool.query(
          `${ANNOUNCEMENT_SENDER_SELECT}
           WHERE a.target_role = 'all'
           ORDER BY a.created_at DESC`,
        );
        return res.json(rows);
      }

      if (scope === 'department') {
        const [rows] = await pool.query(
          `${ANNOUNCEMENT_SENDER_SELECT}
           WHERE a.target_role = 'student'
             AND a.target_department = ?
             AND (
               a.target_level IS NULL
               OR a.target_level = 'all'
               OR a.target_level = ?
             )
           ORDER BY a.created_at DESC`,
          [user.department, user.level],
        );
        return res.json(rows);
      }

      const [rows] = await pool.query(
        `${ANNOUNCEMENT_SENDER_SELECT}
         WHERE a.target_role = 'all'
            OR (
              a.target_role = 'student'
              AND a.target_department = ?
              AND (
                a.target_level IS NULL
                OR a.target_level = 'all'
                OR a.target_level = ?
              )
            )
         ORDER BY a.created_at DESC`,
        [user.department, user.level],
      );
      return res.json(rows);
    }

    if (role === 'staff' || role === 'admin') {
      if (scope === 'general') {
        const [rows] = await pool.query(
          `${ANNOUNCEMENT_SENDER_SELECT}
           WHERE a.target_role = 'all'
           ORDER BY a.created_at DESC`,
        );
        return res.json(rows);
      }

      if (scope === 'department') {
        const subRole =
          role === 'admin' ? 'superadmin' : await resolveStaffSubRole(req);
        const rows = await getStaffDepartmentAnnouncements(userId, subRole);
        return res.json(rows);
      }

      const subRole =
        role === 'admin' ? 'superadmin' : await resolveStaffSubRole(req);
      if (isStaffAdminSubRole(subRole)) {
        const [rows] = await pool.query(
          `${ANNOUNCEMENT_SENDER_SELECT}
           WHERE a.target_role = 'all'
           ORDER BY a.created_at DESC`,
        );
        return res.json(rows);
      }

      const [generalRows] = await pool.query(
        `${ANNOUNCEMENT_SENDER_SELECT}
         WHERE a.target_role = 'all'
         ORDER BY a.created_at DESC`,
      );
      const departmentRows = await getStaffDepartmentAnnouncements(
        userId,
        subRole,
      );
      const merged = [...generalRows, ...departmentRows];
      merged.sort(
        (a, b) => new Date(b.created_at) - new Date(a.created_at),
      );
      return res.json(merged);
    }

    if (role === 'vendor') {
      const [rows] = await pool.query(
        `${ANNOUNCEMENT_SENDER_SELECT}
         WHERE a.target_role = 'all'
         ORDER BY a.created_at DESC`,
      );
      return res.json(rows);
    }

    const [rows] = await pool.query(
      `${ANNOUNCEMENT_SENDER_SELECT}
       ORDER BY a.created_at DESC`,
    );
    res.json(rows);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.post('/', authenticateToken, async (req, res) => {
  const {
    title,
    content,
    message,
    target_role,
    target_department,
    target_level,
    cover_image,
  } = req.body;
  try {
    const createdBy = req.user.id;
    const role = target_role || 'all';
    if (role === 'all' && (!cover_image || !String(cover_image).trim())) {
      return res.status(400).json({
        error: 'Cover image is required for general announcements',
      });
    }

    await pool.query(
      `INSERT INTO announcements
       (title, content, cover_image, created_by, target_role, target_department, target_level)
       VALUES (?, ?, ?, ?, ?, ?, ?)`,
      [
        title,
        content || message,
        cover_image || null,
        createdBy,
        role,
        target_department || null,
        target_level || null,
      ],
    );
    res.json({ message: 'Announcement created successfully' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;

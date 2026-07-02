require('dotenv').config();
const pool = require('../config/db');
const lcuFaculties = require('../data/lcu_faculties');

async function seed() {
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
      console.log(`Seeded ${faculty.departments.length} departments under ${faculty.faculty_name}`);
    }
    console.log('LCU faculty/department seed complete.');
  } else {
    let added = 0;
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
        const [insertResult] = await pool.query(
          'INSERT IGNORE INTO departments (department_name, faculty_id) VALUES (?, ?)',
          [dept, facultyId],
        );
        if (insertResult.affectedRows > 0) added += 1;
      }
    }
    console.log(`Synced LCU faculties; added ${added} new department(s).`);
  }
  process.exit(0);
}

seed().catch((err) => {
  console.error(err.message);
  process.exit(1);
});

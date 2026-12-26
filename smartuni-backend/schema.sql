CREATE DATABASE IF NOT EXISTS smartuni;
USE smartuni;

-- Users table (base for students, admins, vendors, staff)
CREATE TABLE users (
  id INT AUTO_INCREMENT PRIMARY KEY,
  username VARCHAR(100) NOT NULL,
  email VARCHAR(255) UNIQUE NOT NULL,
  role ENUM('student','admin','vendor','staff') NOT NULL,
  password_hash VARCHAR(255) NOT NULL,
  pin VARCHAR(10),
  profile_image MEDIUMTEXT,
  gender ENUM('male','female','other') DEFAULT NULL,
  date_of_birth DATE DEFAULT NULL,
  contact_info VARCHAR(20) DEFAULT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Students table
CREATE TABLE students (
  student_id INT PRIMARY KEY,
  matric_no VARCHAR(50) UNIQUE NOT NULL,
  faculty VARCHAR(100),
  department VARCHAR(100),
  level VARCHAR(20),
  FOREIGN KEY (student_id) REFERENCES users(id) ON DELETE CASCADE
);

-- Administrators table
CREATE TABLE administrators (
  admin_id INT PRIMARY KEY,
  role_title VARCHAR(100),
  FOREIGN KEY (admin_id) REFERENCES users(id) ON DELETE CASCADE
);

-- Vendors table
CREATE TABLE vendors (
  vendor_id INT PRIMARY KEY,
  business_name VARCHAR(255) NOT NULL,
  qr_code VARCHAR(255),
  FOREIGN KEY (vendor_id) REFERENCES users(id) ON DELETE CASCADE
);

-- Staff table
CREATE TABLE staff (
  staff_id INT PRIMARY KEY,
  sub_role ENUM('university_admin', 'superadmin', 'lecturer') NOT NULL,
  faculty VARCHAR(100) DEFAULT NULL,
  department VARCHAR(100) DEFAULT NULL,
  departments JSON DEFAULT NULL,
  FOREIGN KEY (staff_id) REFERENCES users(id) ON DELETE CASCADE
);

-- Wallets table
CREATE TABLE wallets (
  wallet_id INT AUTO_INCREMENT PRIMARY KEY,
  user_id INT NOT NULL,
  balance DECIMAL(10,2) DEFAULT 0,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

-- Transactions table
CREATE TABLE transactions (
  txn_id INT AUTO_INCREMENT PRIMARY KEY,
  wallet_id INT NOT NULL,
  recipient_id INT,
  amount DECIMAL(10,2) NOT NULL,
  txn_type ENUM('credit','debit') NOT NULL,
  timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (wallet_id) REFERENCES wallets(wallet_id) ON DELETE CASCADE,
  FOREIGN KEY (recipient_id) REFERENCES users(id)
);

-- QR Payments table
CREATE TABLE qr_payments (
  qr_id INT AUTO_INCREMENT PRIMARY KEY,
  txn_id INT NOT NULL,
  vendor_id INT NOT NULL,
  status ENUM('pending','completed','failed') DEFAULT 'pending',
  FOREIGN KEY (txn_id) REFERENCES transactions(txn_id) ON DELETE CASCADE,
  FOREIGN KEY (vendor_id) REFERENCES vendors(vendor_id) ON DELETE CASCADE
);

-- Faculties table
CREATE TABLE faculties (
  faculty_id INT AUTO_INCREMENT PRIMARY KEY,
  faculty_name VARCHAR(100) UNIQUE NOT NULL,
  description TEXT,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Departments table
CREATE TABLE departments (
  department_id INT AUTO_INCREMENT PRIMARY KEY,
  department_name VARCHAR(100) NOT NULL,
  faculty_id INT,
  FOREIGN KEY (faculty_id) REFERENCES faculties(faculty_id) ON DELETE CASCADE,
  UNIQUE KEY unique_dept_faculty (department_name, faculty_id)
);

-- Courses table (updated to link to department)
CREATE TABLE courses (
  course_id INT AUTO_INCREMENT PRIMARY KEY,
  course_code VARCHAR(20) UNIQUE NOT NULL,
  course_title VARCHAR(255) NOT NULL,
  department_id INT,
  units INT,
  FOREIGN KEY (department_id) REFERENCES departments(department_id) ON DELETE CASCADE
);

-- Registrations table
CREATE TABLE registrations (
  reg_id INT AUTO_INCREMENT PRIMARY KEY,
  student_id INT NOT NULL,
  course_id INT NOT NULL,
  semester VARCHAR(20),
  session VARCHAR(20),
  FOREIGN KEY (student_id) REFERENCES students(student_id) ON DELETE CASCADE,
  FOREIGN KEY (course_id) REFERENCES courses(course_id) ON DELETE CASCADE
);

-- Results table
CREATE TABLE results (
  result_id INT AUTO_INCREMENT PRIMARY KEY,
  student_id INT NOT NULL,
  course_id INT NOT NULL,
  grade VARCHAR(5),
  session VARCHAR(20),
  FOREIGN KEY (student_id) REFERENCES students(student_id) ON DELETE CASCADE,
  FOREIGN KEY (course_id) REFERENCES courses(course_id) ON DELETE CASCADE
);

-- Announcements table
CREATE TABLE announcements (
  announcement_id INT AUTO_INCREMENT PRIMARY KEY,
  title VARCHAR(255) NOT NULL,
  content TEXT NOT NULL,
  created_by INT NOT NULL,
  target_role VARCHAR(50) DEFAULT 'all',
  target_department VARCHAR(100) DEFAULT NULL,
  target_level VARCHAR(20) DEFAULT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (created_by) REFERENCES users(id) ON DELETE CASCADE
);

-- Notifications table
CREATE TABLE notifications (
  notif_id INT AUTO_INCREMENT PRIMARY KEY,
  user_id INT NOT NULL,
  message TEXT NOT NULL,
  status ENUM('unread','read') DEFAULT 'unread',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

-- Insert Lead City University faculties and departments (see data/lcu_faculties.js for full seed)
INSERT INTO faculties (faculty_name, description) VALUES
('Faculty of Applied Sciences', 'Lead City University'),
('Faculty of Engineering', 'Lead City University'),
('Faculty of Law', 'Lead City University'),
('Faculty of Social and Management Sciences', 'Lead City University'),
('Faculty of Communication and Information Science', 'Lead City University'),
('Faculty of Environmental Design and Management', 'Lead City University'),
('Faculty of Arts and Education', 'Lead City University'),
('Faculty of Basic Medical Sciences', 'Lead City University'),
('Faculty of Clinical Sciences', 'Lead City University'),
('Faculty of Public Health', 'Lead City University');
-- -- Add user_id to vendors table if missing
-- ALTER TABLE vendors
-- ADD COLUMN IF NOT EXISTS user_id INT NOT NULL;

-- -- Drop duplicate index if it exists
-- ALTER TABLE vendors
-- DROP INDEX IF EXISTS user_id;

-- -- Drop old foreign key if it exists
-- ALTER TABLE vendors
-- DROP FOREIGN KEY IF EXISTS fk_vendors_user;

-- -- Add correct foreign key
-- ALTER TABLE vendors
-- ADD CONSTRAINT fk_vendors_user FOREIGN KEY (user_id) REFERENCES users(id);

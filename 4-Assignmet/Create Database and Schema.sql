-- 01_create_database_and_schema.sql

DROP DATABASE IF EXISTS company_assignment4_db;
CREATE DATABASE company_assignment4_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE company_assignment4_db;

-- Departments
DROP TABLE IF EXISTS departments;
CREATE TABLE departments (
  dept_id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(100) NOT NULL UNIQUE,
  location VARCHAR(100) DEFAULT 'HQ'
);

-- Employees
DROP TABLE IF EXISTS employees;
CREATE TABLE employees (
  emp_id INT AUTO_INCREMENT PRIMARY KEY,
  first_name VARCHAR(50) NOT NULL,
  last_name VARCHAR(50) NOT NULL,
  email VARCHAR(200) NOT NULL UNIQUE,
  hire_date DATE NOT NULL,
  salary DECIMAL(12,2) NOT NULL CHECK (salary >= 0),
  dept_id INT,
  active BOOLEAN NOT NULL DEFAULT TRUE,
  CONSTRAINT fk_emp_dept FOREIGN KEY (dept_id) REFERENCES departments(dept_id) ON UPDATE CASCADE ON DELETE SET NULL
);

-- Projects
DROP TABLE IF EXISTS projects;
CREATE TABLE projects (
  project_id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(150) NOT NULL,
  start_date DATE,
  end_date DATE,
  status ENUM('planned','active','completed','on-hold') NOT NULL DEFAULT 'planned'
);

-- Employee-Project assignment (many-to-many)
DROP TABLE IF EXISTS emp_project;
CREATE TABLE emp_project (
  emp_id INT NOT NULL,
  project_id INT NOT NULL,
  assigned_on DATE NOT NULL DEFAULT (CURRENT_DATE),
  role VARCHAR(100),
  PRIMARY KEY (emp_id, project_id),
  CONSTRAINT fk_ep_emp FOREIGN KEY (emp_id) REFERENCES employees(emp_id) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_ep_proj FOREIGN KEY (project_id) REFERENCES projects(project_id) ON DELETE CASCADE ON UPDATE CASCADE
);

-- Audit log to store history of modifications
DROP TABLE IF EXISTS audit_log;
CREATE TABLE audit_log (
  audit_id BIGINT AUTO_INCREMENT PRIMARY KEY,
  table_name VARCHAR(100) NOT NULL,
  operation VARCHAR(10) NOT NULL, -- INSERT, UPDATE, DELETE
  changed_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  changed_by VARCHAR(100) DEFAULT 'system',
  row_id VARCHAR(100),
  old_values JSON NULL,
  new_values JSON NULL
);

-- Archive table used for safe-delete (store deleted employees)
DROP TABLE IF EXISTS employees_archive;
CREATE TABLE employees_archive LIKE employees;
ALTER TABLE employees_archive ADD archived_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP;

-- Simple view to show employee summary
DROP VIEW IF EXISTS vw_employee_summary;
CREATE VIEW vw_employee_summary AS
SELECT e.emp_id, CONCAT(e.first_name,' ',e.last_name) AS full_name, e.email, d.name AS department, e.salary, e.hire_date
FROM employees e
LEFT JOIN departments d ON e.dept_id = d.dept_id;

-- Indexes for performance (example)
CREATE INDEX idx_employees_dept ON employees(dept_id);
CREATE INDEX idx_projects_status ON projects(status);

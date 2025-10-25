-- Assignment 4 Solution SQL Script (company_assignment4_db)
-- Full schema, seed data, tasks, archive fix, triggers, procedures

-- ============================================================
-- 1) Create database and schema
-- ============================================================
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
  salary DECIMAL(12,2) NOT NULL CHECK (salary > 0),
  dept_id INT,
  active BOOLEAN NOT NULL DEFAULT TRUE,
  CONSTRAINT fk_emp_dept FOREIGN KEY (dept_id)
    REFERENCES departments(dept_id)
    ON UPDATE CASCADE
    ON DELETE SET NULL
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

-- Audit log
DROP TABLE IF EXISTS audit_log;
CREATE TABLE audit_log (
  audit_id BIGINT AUTO_INCREMENT PRIMARY KEY,
  table_name VARCHAR(100) NOT NULL,
  operation VARCHAR(10) NOT NULL,
  changed_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  changed_by VARCHAR(100) DEFAULT 'system',
  row_id VARCHAR(100),
  old_values JSON NULL,
  new_values JSON NULL
);

-- Archive for safe-delete employees
DROP TABLE IF EXISTS employees_archive;
CREATE TABLE employees_archive LIKE employees;
ALTER TABLE employees_archive ADD archived_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP;

-- View: employee summary
DROP VIEW IF EXISTS vw_employee_summary;
CREATE VIEW vw_employee_summary AS
SELECT e.emp_id,
       CONCAT(e.first_name,' ',e.last_name) AS full_name,
       e.email,
       d.name AS department,
       e.salary,
       e.hire_date
FROM employees e
LEFT JOIN departments d ON e.dept_id = d.dept_id;

-- Indexes
CREATE INDEX idx_employees_dept ON employees(dept_id);
CREATE INDEX idx_projects_status ON projects(status);
CREATE INDEX idx_employees_lastname ON employees(last_name);

-- ============================================================
-- 2) Seed data
-- ============================================================
INSERT INTO departments (name, location) VALUES
('Engineering','Bengaluru'),
('Sales','Kolkata'),
('HR','Mumbai'),
('Finance','Delhi');

INSERT INTO employees (first_name, last_name, email, hire_date, salary, dept_id) VALUES
('Amit','Roy','amit.roy@example.com','2021-01-04',55000.00,1),
('Rina','Das','rina.das@example.com','2020-03-20',62000.00,1),
('Samar','Choudhury','samar.c@example.com','2019-07-15',48000.00,2),
('Priya','Sen','priya.sen@example.com','2022-08-01',40000.00,3),
('Vikram','Khan','vikram.k@example.com','2018-11-11',75000.00,4),
('Nisha','Roy','nisha.roy@example.com','2023-01-02',35000.00,NULL),
('Rajat','Bose','rajat.b@example.com','2017-06-01',82000.00,1),
('Meera','Paul','meera.p@example.com','2016-12-12',90000.00,4);

INSERT INTO projects (name, start_date, end_date, status) VALUES
('Website Revamp','2024-01-01',NULL,'active'),
('Mobile App','2024-05-10',NULL,'active'),
('Annual Audit','2024-10-01','2024-10-31','planned');

INSERT INTO emp_project (emp_id, project_id, assigned_on, role) VALUES
(1,1,'2024-01-15','Lead Developer'),
(2,1,'2024-01-20','Developer'),
(2,2,'2024-05-12','Developer'),
(3,3,'2024-09-20','Sales Support');

-- ============================================================
-- 3) Tasks
-- ============================================================
-- Task 1: Update salary of employees in Sales by 10%
UPDATE employees e
JOIN departments d ON e.dept_id = d.dept_id
SET e.salary = ROUND(e.salary * 1.10,2)
WHERE d.name = 'Sales';

-- Task 2: Delete employees in department 'Obsolete'
DELETE e FROM employees e
JOIN departments d ON e.dept_id = d.dept_id
WHERE d.name = 'Obsolete';

-- Task 3: Create view of high-earning employees
DROP VIEW IF EXISTS vw_high_earners;
CREATE VIEW vw_high_earners AS
SELECT emp_id, first_name, last_name, salary
FROM employees
WHERE salary > 80000;

-- Task 4: Add CHECK salary > 0
ALTER TABLE employees DROP CHECK IF EXISTS chk_salary;
ALTER TABLE employees ADD CONSTRAINT chk_salary CHECK (salary > 0);

-- Task 5: Index on last_name already created

-- Task 6: Stored procedure to get employees by department
DELIMITER $$
DROP PROCEDURE IF EXISTS get_employees_by_department $$
CREATE PROCEDURE get_employees_by_department(IN p_dept_name VARCHAR(100))
BEGIN
  SELECT e.emp_id, e.first_name, e.last_name, e.salary, d.name AS department
  FROM employees e
  JOIN departments d ON e.dept_id = d.dept_id
  WHERE d.name = p_dept_name;
END $$
DELIMITER ;

-- ============================================================
-- 4) Safe delete with archive
-- ============================================================
DELIMITER $$
DROP PROCEDURE IF EXISTS archive_and_delete_employee $$
CREATE PROCEDURE archive_and_delete_employee(IN p_emp_id INT, IN p_changed_by VARCHAR(100))
BEGIN
  START TRANSACTION;
    INSERT INTO employees_archive (emp_id, first_name, last_name, email, hire_date, salary, dept_id, active)
    SELECT emp_id, first_name, last_name, email, hire_date, salary, dept_id, active
    FROM employees
    WHERE emp_id = p_emp_id;

    DELETE FROM employees WHERE emp_id = p_emp_id;

    INSERT INTO audit_log (table_name, operation, changed_by, row_id, old_values, new_values)
    VALUES ('employees','DELETE',p_changed_by, CAST(p_emp_id AS CHAR),
            JSON_OBJECT('emp_id',p_emp_id), NULL);
  COMMIT;
END $$
DELIMITER ;

-- ============================================================
-- 5) Triggers for auditing
-- ============================================================
DELIMITER $$
DROP TRIGGER IF EXISTS trg_employees_before_update $$
CREATE TRIGGER trg_employees_before_update
BEFORE UPDATE ON employees
FOR EACH ROW
BEGIN
  INSERT INTO audit_log (table_name, operation, changed_by, row_id, old_values, new_values)
  VALUES ('employees','UPDATE','trigger',CAST(OLD.emp_id AS CHAR),
          JSON_OBJECT('first_name',OLD.first_name,'last_name',OLD.last_name,'salary',OLD.salary,'dept_id',OLD.dept_id),
          JSON_OBJECT('first_name',NEW.first_name,'last_name',NEW.last_name,'salary',NEW.salary,'dept_id',NEW.dept_id));
END $$

DROP TRIGGER IF EXISTS trg_employees_before_delete $$
CREATE TRIGGER trg_employees_before_delete
BEFORE DELETE ON employees
FOR EACH ROW
BEGIN
  INSERT INTO audit_log (table_name, operation, changed_by, row_id, old_values)
  VALUES ('employees','DELETE','trigger',CAST(OLD.emp_id AS CHAR),
          JSON_OBJECT('first_name',OLD.first_name,'last_name',OLD.last_name,'salary',OLD.salary,'dept_id',OLD.dept_id));
END $$
DELIMITER ;

-- ============================================================
-- 6) Test queries
-- ============================================================
CALL get_employees_by_department('Engineering');
CALL archive_and_delete_employee(4,'manual_test');
SELECT * FROM vw_employee_summary;
SELECT * FROM vw_high_earners;
SELECT * FROM audit_log ORDER BY changed_at DESC LIMIT 20;

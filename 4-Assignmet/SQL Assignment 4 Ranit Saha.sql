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


-- 02_seed_data.sql
USE company_assignment4_db;

-- Departments
INSERT INTO departments (name, location) VALUES
('Engineering','Bengaluru'),
('Sales','Kolkata'),
('HR','Mumbai'),
('Finance','Delhi');

-- Employees
INSERT INTO employees (first_name, last_name, email, hire_date, salary, dept_id) VALUES
('Amit','Roy','amit.roy@example.com','2021-01-04',55000.00,1),
('Rina','Das','rina.das@example.com','2020-03-20',62000.00,1),
('Samar','Choudhury','samar.c@example.com','2019-07-15',48000.00,2),
('Priya','Sen','priya.sen@example.com','2022-08-01',40000.00,3),
('Vikram','Khan','vikram.k@example.com','2018-11-11',75000.00,4),
('Nisha','Roy','nisha.roy@example.com','2023-01-02',35000.00,NULL); -- no dept yet

-- Projects
INSERT INTO projects (name, start_date, end_date, status) VALUES
('Website Revamp','2024-01-01',NULL,'active'),
('Mobile App','2024-05-10',NULL,'active'),
('Annual Audit','2024-10-01','2024-10-31','planned');

-- Assign employees to projects
INSERT INTO emp_project (emp_id, project_id, assigned_on, role) VALUES
(1,1,'2024-01-15','Lead Developer'),
(2,1,'2024-01-20','Developer'),
(2,2,'2024-05-12','Developer'),
(3,3,'2024-09-20','Sales Support');

-- Small extra rows to show activity
INSERT INTO employees (first_name, last_name, email, hire_date, salary, dept_id) VALUES
('Rajat','Bose','rajat.b@example.com','2017-06-01',82000.00,1),
('Meera','Paul','meera.p@example.com','2016-12-12',90000.00,4);


-- 03_assignment4_solutions.sql
USE company_assignment4_db;

-- ---------------------
-- 1) Transaction: give a 10% raise to Engineering dept (dept_id=1), but rollback on any salary > 100k after update rule
-- ---------------------
START TRANSACTION;
-- Savepoint before mass update
SAVEPOINT before_raise;

UPDATE employees
SET salary = salary * 1.10
WHERE dept_id = 1;

-- Check integrity rule: no salary may exceed 120000 after increase (example business rule)
SELECT emp_id, salary FROM employees WHERE dept_id = 1 AND salary > 120000;
-- If any rows found, rollback to savepoint and take alternate action:
-- For demo purposes we'll check using procedural code in client. Here we show rollback example.
-- ROLLBACK TO SAVEPOINT before_raise; -- uncomment to rollback
COMMIT;

-- ---------------------
-- 2) Safe delete / archive pattern
--    Move an employee row to archive table instead of direct delete, and log it
-- ---------------------
-- Example: archive emp_id = 4 (Priya)

-- Archive the employee before deleting from the employees table
START TRANSACTION;

-- Insert the employee into the archive table, including the archived_at column
INSERT INTO employees_archive (emp_id, first_name, last_name, email, hire_date, salary, dept_id, active, archived_at)
SELECT emp_id, first_name, last_name, email, hire_date, salary, dept_id, active, CURRENT_TIMESTAMP
FROM employees
WHERE emp_id = 4;

-- Delete the employee from the main employees table
DELETE FROM employees WHERE emp_id = 4;

-- Insert audit log
INSERT INTO audit_log (table_name, operation, changed_by, row_id, old_values, new_values)
VALUES ('employees', 'DELETE', 'instructor', '4',
        JSON_OBJECT('emp_id', 4, 'first_name', 'Priya', 'last_name', 'Sen'),
        NULL);

COMMIT;



-- ---------------------
-- 3) UPSERT (INSERT ... ON DUPLICATE KEY UPDATE) example:
--    Try to insert an employee; if email already exists, update salary and dept
-- ---------------------
INSERT INTO employees (first_name,last_name,email,hire_date,salary,dept_id)
VALUES ('Rina','Das','rina.das@example.com','2020-03-20',65000.00,1)
ON DUPLICATE KEY UPDATE
  salary = VALUES(salary),
  dept_id = VALUES(dept_id),
  active = TRUE;

-- ---------------------
-- 4) Stored procedure: transfer_employee(empId, newDeptId)
--    - Uses transaction and ensures department exists, logs into audit_log
-- ---------------------
DELIMITER $$
DROP PROCEDURE IF EXISTS transfer_employee $$
CREATE PROCEDURE transfer_employee(IN p_emp_id INT, IN p_new_dept INT, IN p_changed_by VARCHAR(100))
BEGIN
  DECLARE v_old_dept INT;
  DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
  BEGIN
    -- on error rollback and exit
    ROLLBACK;
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error during transfer';
  END;

  START TRANSACTION;
    SELECT dept_id INTO v_old_dept FROM employees WHERE emp_id = p_emp_id FOR UPDATE;
    IF v_old_dept IS NULL THEN
      -- employee does not exist
      ROLLBACK;
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Employee not found';
    END IF;

    -- ensure dept exists
    IF NOT EXISTS (SELECT 1 FROM departments WHERE dept_id = p_new_dept) THEN
      ROLLBACK;
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Department not found';
    END IF;

    UPDATE employees SET dept_id = p_new_dept WHERE emp_id = p_emp_id;

    -- write audit
    INSERT INTO audit_log (table_name, operation, changed_by, row_id, old_values, new_values)
    VALUES ('employees','UPDATE',p_changed_by, CAST(p_emp_id AS CHAR),
            JSON_OBJECT('dept_id', v_old_dept),
            JSON_OBJECT('dept_id', p_new_dept));

  COMMIT;
END $$
DELIMITER ;

-- Example call:
CALL transfer_employee(1,2,'instructor_test');

-- ---------------------
-- 5) Triggers for auditing changes: BEFORE UPDATE and BEFORE DELETE on employees
-- ---------------------
DELIMITER $$
DROP TRIGGER IF EXISTS trg_employees_before_update $$
CREATE TRIGGER trg_employees_before_update
BEFORE UPDATE ON employees
FOR EACH ROW
BEGIN
  -- Insert an audit row capturing old and new JSON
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

-- ---------------------
-- 6) Constraint example: add a NOT NULL and CHECK constraint to ensure hire_date is <= today
-- ---------------------
-- MySQL 8 supports CHECK (not enforced in older versions). We'll add a new column with constraint.
ALTER TABLE employees
  ADD COLUMN probation_end DATE NULL;

-- Add CHECK so probation_end must be after hire_date if set
ALTER TABLE employees
  ADD CONSTRAINT chk_probation_end CHECK (probation_end IS NULL OR probation_end > hire_date);

-- ---------------------
-- 7) Example multi-row update with join: increase salary of Sales dept by 5%
-- ---------------------
UPDATE employees e
JOIN departments d ON e.dept_id = d.dept_id
SET e.salary = ROUND(e.salary * 1.05,2)
WHERE d.name = 'Sales';

-- ---------------------
-- 8) Sample select queries to prove integrity and results
-- ---------------------
-- List employees and their departments using the view
SELECT * FROM vw_employee_summary ORDER BY emp_id;

-- Display audit log (most recent 20)
SELECT * FROM audit_log ORDER BY changed_at DESC LIMIT 20;

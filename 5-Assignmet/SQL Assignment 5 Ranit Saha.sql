-- ==========================================================
-- Assignment 5: Transactions, Logic & Analysis
-- Database: company_assignment5_db
-- ==========================================================

-- Drop and recreate database
DROP DATABASE IF EXISTS company_assignment5_db;
CREATE DATABASE company_assignment5_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE company_assignment5_db;

-- ==========================================================
-- TABLE CREATION
-- ==========================================================

-- Departments
CREATE TABLE departments (
  dept_id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(100) NOT NULL UNIQUE
);

-- Employees
CREATE TABLE employees (
  emp_id INT AUTO_INCREMENT PRIMARY KEY,
  first_name VARCHAR(100) NOT NULL,
  last_name VARCHAR(100) NOT NULL,
  salary DECIMAL(10,2) NOT NULL CHECK (salary > 0),
  manager_id INT NULL,
  dept_id INT,
  FOREIGN KEY (manager_id) REFERENCES employees(emp_id) ON DELETE SET NULL,
  FOREIGN KEY (dept_id) REFERENCES departments(dept_id) ON DELETE SET NULL
);

-- ==========================================================
-- DATA INSERTION
-- ==========================================================

INSERT INTO departments (name) VALUES
('Sales'),
('HR'),
('Engineering'),
('Finance');

INSERT INTO employees (first_name, last_name, salary, manager_id, dept_id) VALUES
('Alice', 'Johnson', 75000, NULL, 1),   -- Manager of Sales
('Bob', 'Smith', 50000, 1, 1),          -- Reports to Alice
('Carol', 'White', 60000, 1, 1),
('David', 'Brown', 90000, NULL, 3),     -- Manager of Engineering
('Eve', 'Davis', 70000, 4, 3),
('Frank', 'Wilson', 55000, 4, 3),
('Grace', 'Taylor', 80000, NULL, 4),    -- Finance
('Hank', 'Miller', 40000, 2, 2);        -- HR, reports to Bob (cross-dept for testing)

-- ==========================================================
-- TASK 1: Transaction to Transfer Salary
-- Transfer 1000 from Bob (emp_id=2) to Carol (emp_id=3)
-- ==========================================================

START TRANSACTION;

UPDATE employees SET salary = salary - 1000 WHERE emp_id = 2;
UPDATE employees SET salary = salary + 1000 WHERE emp_id = 3;

-- If all good, commit; otherwise ROLLBACK manually
COMMIT;

-- ==========================================================
-- TASK 2: Departments with Employees (EXISTS)
-- ==========================================================

SELECT d.dept_id, d.name
FROM departments d
WHERE EXISTS (
    SELECT 1
    FROM employees e
    WHERE e.dept_id = d.dept_id
);

-- ==========================================================
-- TASK 3: Recursive CTE for Employee-Manager Hierarchy
-- ==========================================================

WITH RECURSIVE emp_hierarchy AS (
    SELECT emp_id, first_name, last_name, manager_id, 1 AS level
    FROM employees
    WHERE manager_id IS NULL
    UNION ALL
    SELECT e.emp_id, e.first_name, e.last_name, e.manager_id, eh.level + 1
    FROM employees e
    INNER JOIN emp_hierarchy eh ON e.manager_id = eh.emp_id
)
SELECT * FROM emp_hierarchy ORDER BY level, manager_id;

-- ==========================================================
-- TASK 4: LEAD and LAG for Salaries
-- ==========================================================

SELECT emp_id, first_name, last_name, salary,
       LAG(salary,1) OVER (ORDER BY salary) AS prev_salary,
       LEAD(salary,1) OVER (ORDER BY salary) AS next_salary
FROM employees;

-- ==========================================================
-- TASK 5: Salary Totals with ROLLUP
-- ==========================================================

SELECT d.name AS department, SUM(e.salary) AS total_salary
FROM employees e
JOIN departments d ON e.dept_id = d.dept_id
GROUP BY d.name WITH ROLLUP;

-- ==========================================================
-- TASK 6: Export Database Structure and Data 
-- (For terminal)
-- ==========================================================
-- mysqldump -u root -p company_assignment5_db > company_assignment5_db.sql

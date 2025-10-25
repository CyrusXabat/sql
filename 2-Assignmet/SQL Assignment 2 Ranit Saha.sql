
-- =============================
-- Step 1: Create Database
-- =============================
CREATE DATABASE IF NOT EXISTS company_assignment2_db;
USE company_assignment_db;

-- =============================
-- Step 2: Create Tables
-- =============================

-- Companies Table
CREATE TABLE IF NOT EXISTS companies (
    company_id INT PRIMARY KEY,
    company_name VARCHAR(255) NOT NULL
);

-- Departments Table
CREATE TABLE IF NOT EXISTS departments (
    department_id INT PRIMARY KEY,
    department_name VARCHAR(255) NOT NULL,
    company_id INT,
    FOREIGN KEY (company_id) REFERENCES companies(company_id)
);

-- Employees Table
CREATE TABLE IF NOT EXISTS employees (
    employee_id INT PRIMARY KEY,
    first_name VARCHAR(255) NOT NULL,
    last_name VARCHAR(255) NOT NULL,
    department_id INT,
    salary DECIMAL(15, 2) NOT NULL,
    hire_date DATE NOT NULL,
    manager_id INT,
    job_title VARCHAR(255) NOT NULL,
    FOREIGN KEY (department_id) REFERENCES departments(department_id)
);

-- =============================
-- Step 3: Insert Sample Data
-- =============================

-- Insert into companies
INSERT INTO companies (company_id, company_name)
VALUES
(1, 'TechCorp'),
(2, 'BizGroup');

-- Insert into departments
INSERT INTO departments (department_id, department_name, company_id)
VALUES
(1, 'Sales', 1),
(2, 'HR', 1),
(3, 'IT', 2),
(4, 'Finance', 2);

-- Insert into employees
INSERT INTO employees (employee_id, first_name, last_name, department_id, salary, hire_date, manager_id, job_title)
VALUES
(1, 'Alice', 'Johnson', 1, 60000, '2020-01-15', NULL, 'Sales Executive'),
(2, 'Bob', 'Smith', 1, 75000, '2019-03-10', 1, 'Sales Manager'),
(3, 'Charlie', 'Brown', 2, 50000, '2021-07-01', NULL, 'HR Specialist'),
(4, 'Diana', 'Prince', 3, 90000, '2018-11-20', NULL, 'IT Analyst'),
(5, 'Ethan', 'Hunt', 3, 120000, '2017-05-30', 4, 'IT Manager'),
(6, 'Fiona', 'Taylor', 4, 80000, '2022-02-10', NULL, 'Accountant'),
(7, 'George', 'Miller', 4, 95000, '2020-09-17', 6, 'Finance Manager');

-- =============================
-- Step 4: Assignment 2 Queries
-- =============================

-- 1. Retrieve all employees from the employees table
SELECT * 
FROM employees;

-- 2. Select employees working in the 'Sales' department
SELECT e.*
FROM employees e
JOIN departments d ON e.department_id = d.department_id
WHERE d.department_name = 'Sales';

-- 3. List unique job titles available
SELECT DISTINCT job_title
FROM employees;

-- 4. Sort employees by salary in descending order
SELECT *
FROM employees
ORDER BY salary DESC;

-- 5. Count the total number of employees
SELECT COUNT(*) AS total_employees
FROM employees;

-- 6. Show the average salary per department
SELECT d.department_name, AVG(e.salary) AS average_salary
FROM employees e
JOIN departments d ON e.department_id = d.department_id
GROUP BY d.department_name;

-- 7. Join employees and departments to show employee name and department
SELECT e.first_name, e.last_name, d.department_name
FROM employees e
JOIN departments d ON e.department_id = d.department_id;

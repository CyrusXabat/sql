-- Create Database
CREATE DATABASE company_assignment3_db;
USE company_assignment3_db;

-------------------------------------------------
-- TABLE CREATION (From Assignment 1 schema)
-------------------------------------------------
CREATE TABLE companies (
    company_id INT PRIMARY KEY,
    company_name VARCHAR(255) NOT NULL
);

CREATE TABLE departments (
    department_id INT PRIMARY KEY,
    department_name VARCHAR(255) NOT NULL,
    company_id INT,
    FOREIGN KEY (company_id) REFERENCES companies(company_id)
);

CREATE TABLE employees (
    employee_id INT PRIMARY KEY,
    first_name VARCHAR(255) NOT NULL,
    last_name VARCHAR(255) NOT NULL,
    department_id INT,
    salary DECIMAL(15,2) NOT NULL,
    hire_date DATE NOT NULL,
    manager_id INT,
    job_title VARCHAR(255) NOT NULL,
    FOREIGN KEY (department_id) REFERENCES departments(department_id),
    FOREIGN KEY (manager_id) REFERENCES employees(employee_id)
);

-------------------------------------------------
-- SAMPLE DATA
-------------------------------------------------
INSERT INTO companies VALUES
(1, 'TechCorp'),
(2, 'BizGroup');

INSERT INTO departments VALUES
(101, 'Engineering', 1),
(102, 'Sales', 1),
(103, 'HR', 2);

INSERT INTO employees VALUES
(1, 'Alice', 'Johnson', 101, 95000, '2018-05-10', NULL, 'CTO'),
(2, 'Bob', 'Smith', 101, 75000, '2019-06-12', 1, 'Software Engineer'),
(3, 'Charlie', 'Brown', 102, 60000, '2020-07-20', 1, 'Sales Manager'),
(4, 'Diana', 'Miller', 102, 55000, '2021-03-15', 3, 'Sales Executive'),
(5, 'Ethan', 'Davis', 103, 50000, '2022-01-25', NULL, 'HR Manager'),
(6, 'Fiona', 'Clark', 101, 72000, '2020-10-10', 1, 'Software Engineer');

-------------------------------------------------
-- TASK 1: LEFT JOIN - Employees with Managers
-------------------------------------------------
SELECT e.first_name AS Employee, e.last_name AS Employee_Last,
       m.first_name AS Manager, m.last_name AS Manager_Last
FROM employees e
LEFT JOIN employees m ON e.manager_id = m.employee_id;

-------------------------------------------------
-- TASK 2: Subquery - Employees above average salary
-------------------------------------------------
SELECT first_name, last_name, salary
FROM employees
WHERE salary > (SELECT AVG(salary) FROM employees);

-------------------------------------------------
-- TASK 3: Nested JOIN - Employee, Department, Company
-------------------------------------------------
SELECT e.first_name, e.last_name, d.department_name, c.company_name
FROM employees e
JOIN departments d ON e.department_id = d.department_id
JOIN companies c ON d.company_id = c.company_id;

-------------------------------------------------
-- TASK 4: CTE - Second Highest Salary
-------------------------------------------------
WITH SalaryRank AS (
    SELECT employee_id, first_name, last_name, salary,
           DENSE_RANK() OVER (ORDER BY salary DESC) AS rnk
    FROM employees
)
SELECT first_name, last_name, salary
FROM SalaryRank
WHERE rnk = 2;

-------------------------------------------------
-- TASK 5: Rank Employees by Salary within Department
-------------------------------------------------
SELECT e.first_name, e.last_name, d.department_name, e.salary,
       RANK() OVER (PARTITION BY e.department_id ORDER BY e.salary DESC) AS dept_rank
FROM employees e
JOIN departments d ON e.department_id = d.department_id;

-------------------------------------------------
-- TASK 6: Categorise Employees by Salary
-------------------------------------------------
SELECT first_name, last_name, salary,
       CASE
           WHEN salary < 60000 THEN 'Low'
           WHEN salary BETWEEN 60000 AND 80000 THEN 'Medium'
           ELSE 'High'
       END AS Salary_Category
FROM employees;

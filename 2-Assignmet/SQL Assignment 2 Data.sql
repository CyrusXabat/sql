-- Sample Data Insertion Script for company_db
-- Run this after creating the database and tables as per Assignment 1

-- Insert into companies
INSERT INTO companies (company_id, company_name)
VALUES
(1, 'TechCorp'),
(2, 'BizGroup');

-- Insert into departments
INSERT INTO departments (department_name, company_id)
VALUES
('Sales', 1),
('HR', 1),
('IT', 2),
('Finance', 2);

-- Insert into employees
INSERT INTO employees (first_name, last_name, department_id, salary, hire_date, manager_id, job_title)
VALUES
('Alice', 'Johnson', 1, 60000, '2020-01-15', NULL, 'Sales Executive'),
('Bob', 'Smith', 1, 75000, '2019-03-10', 1, 'Sales Manager'),
('Charlie', 'Brown', 2, 50000, '2021-07-01', NULL, 'HR Specialist'),
('Diana', 'Prince', 3, 90000, '2018-11-20', NULL, 'IT Analyst'),
('Ethan', 'Hunt', 3, 120000, '2017-05-30', 4, 'IT Manager'),
('Fiona', 'Taylor', 4, 80000, '2022-02-10', NULL, 'Accountant'),
('George', 'Miller', 4, 95000, '2020-09-17', 6, 'Finance Manager');
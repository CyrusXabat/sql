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

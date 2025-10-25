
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
START TRANSACTION;
INSERT INTO employees_archive SELECT * FROM employees WHERE emp_id = 4;
DELETE FROM employees WHERE emp_id = 4;
INSERT INTO audit_log (table_name, operation, changed_by, row_id, old_values, new_values)
VALUES ('employees','DELETE','instructor','4',
        JSON_OBJECT('emp_id',4,'first_name','Priya','last_name','Sen'),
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



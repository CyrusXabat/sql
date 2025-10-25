-- phpMyAdmin SQL Dump
-- version 5.2.1
-- https://www.phpmyadmin.net/
--
-- Host: 127.0.0.1
-- Generation Time: Sep 23, 2025 at 03:35 PM
-- Server version: 10.4.32-MariaDB
-- PHP Version: 8.2.12

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;
SET time_zone = "+00:00";


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;

--
-- Database: `company_assignment4_db`
--

DELIMITER $$
--
-- Procedures
--
CREATE DEFINER=`root`@`localhost` PROCEDURE `transfer_employee` (IN `p_emp_id` INT, IN `p_new_dept` INT, IN `p_changed_by` VARCHAR(100))   BEGIN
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
END$$

DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `audit_log`
--

CREATE TABLE `audit_log` (
  `audit_id` bigint(20) NOT NULL,
  `table_name` varchar(100) NOT NULL,
  `operation` varchar(10) NOT NULL,
  `changed_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `changed_by` varchar(100) DEFAULT 'system',
  `row_id` varchar(100) DEFAULT NULL,
  `old_values` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`old_values`)),
  `new_values` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`new_values`))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `audit_log`
--

INSERT INTO `audit_log` (`audit_id`, `table_name`, `operation`, `changed_at`, `changed_by`, `row_id`, `old_values`, `new_values`) VALUES
(1, 'employees', 'DELETE', '2025-09-23 13:06:35', 'instructor', '4', '{\"emp_id\": 4, \"first_name\": \"Priya\", \"last_name\": \"Sen\"}', NULL),
(2, 'employees', 'UPDATE', '2025-09-23 13:15:47', 'instructor_test', '1', '{\"dept_id\": \"1\"}', '{\"dept_id\": \"2\"}'),
(3, 'employees', 'UPDATE', '2025-09-23 13:30:28', 'trigger', '1', '{\"first_name\": \"Amit\", \"last_name\": \"Roy\", \"salary\": 55000.00, \"dept_id\": 2}', '{\"first_name\": \"Amit\", \"last_name\": \"Roy\", \"salary\": 57750.00, \"dept_id\": 2}'),
(4, 'employees', 'UPDATE', '2025-09-23 13:30:28', 'trigger', '3', '{\"first_name\": \"Samar\", \"last_name\": \"Choudhury\", \"salary\": 52800.00, \"dept_id\": 2}', '{\"first_name\": \"Samar\", \"last_name\": \"Choudhury\", \"salary\": 55440.00, \"dept_id\": 2}');

-- --------------------------------------------------------

--
-- Table structure for table `departments`
--

CREATE TABLE `departments` (
  `dept_id` int(11) NOT NULL,
  `name` varchar(100) NOT NULL,
  `location` varchar(100) DEFAULT 'HQ'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `departments`
--

INSERT INTO `departments` (`dept_id`, `name`, `location`) VALUES
(1, 'Engineering', 'Bengaluru'),
(2, 'Sales', 'Kolkata'),
(3, 'HR', 'Mumbai'),
(4, 'Finance', 'Delhi');

-- --------------------------------------------------------

--
-- Table structure for table `employees`
--

CREATE TABLE `employees` (
  `emp_id` int(11) NOT NULL,
  `first_name` varchar(50) NOT NULL,
  `last_name` varchar(50) NOT NULL,
  `email` varchar(200) NOT NULL,
  `hire_date` date NOT NULL,
  `salary` decimal(12,2) NOT NULL CHECK (`salary` > 0),
  `dept_id` int(11) DEFAULT NULL,
  `active` tinyint(1) NOT NULL DEFAULT 1,
  `probation_end` date DEFAULT NULL
) ;

--
-- Dumping data for table `employees`
--

INSERT INTO `employees` (`emp_id`, `first_name`, `last_name`, `email`, `hire_date`, `salary`, `dept_id`, `active`, `probation_end`) VALUES
(1, 'Amit', 'Roy', 'amit.roy@example.com', '2021-01-04', 57750.00, 2, 1, NULL),
(2, 'Rina', 'Das', 'rina.das@example.com', '2020-03-20', 65000.00, 1, 1, NULL),
(3, 'Samar', 'Choudhury', 'samar.c@example.com', '2019-07-15', 55440.00, 2, 1, NULL),
(5, 'Vikram', 'Khan', 'vikram.k@example.com', '2018-11-11', 75000.00, 4, 1, NULL),
(6, 'Nisha', 'Roy', 'nisha.roy@example.com', '2023-01-02', 35000.00, NULL, 1, NULL),
(7, 'Rajat', 'Bose', 'rajat.b@example.com', '2017-06-01', 82000.00, 1, 1, NULL),
(8, 'Meera', 'Paul', 'meera.p@example.com', '2016-12-12', 90000.00, 4, 1, NULL);

--
-- Triggers `employees`
--
DELIMITER $$
CREATE TRIGGER `trg_employees_before_delete` BEFORE DELETE ON `employees` FOR EACH ROW BEGIN
  INSERT INTO audit_log (table_name, operation, changed_by, row_id, old_values)
  VALUES ('employees','DELETE','trigger',CAST(OLD.emp_id AS CHAR),
          JSON_OBJECT('first_name',OLD.first_name,'last_name',OLD.last_name,'salary',OLD.salary,'dept_id',OLD.dept_id));
END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `trg_employees_before_update` BEFORE UPDATE ON `employees` FOR EACH ROW BEGIN
  -- Insert an audit row capturing old and new JSON
  INSERT INTO audit_log (table_name, operation, changed_by, row_id, old_values, new_values)
  VALUES ('employees','UPDATE','trigger',CAST(OLD.emp_id AS CHAR),
          JSON_OBJECT('first_name',OLD.first_name,'last_name',OLD.last_name,'salary',OLD.salary,'dept_id',OLD.dept_id),
          JSON_OBJECT('first_name',NEW.first_name,'last_name',NEW.last_name,'salary',NEW.salary,'dept_id',NEW.dept_id));
END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `employees_archive`
--

CREATE TABLE `employees_archive` (
  `emp_id` int(11) NOT NULL,
  `first_name` varchar(50) NOT NULL,
  `last_name` varchar(50) NOT NULL,
  `email` varchar(200) NOT NULL,
  `hire_date` date NOT NULL,
  `salary` decimal(12,2) NOT NULL CHECK (`salary` > 0),
  `dept_id` int(11) DEFAULT NULL,
  `active` tinyint(1) NOT NULL DEFAULT 1,
  `archived_at` timestamp NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `employees_archive`
--

INSERT INTO `employees_archive` (`emp_id`, `first_name`, `last_name`, `email`, `hire_date`, `salary`, `dept_id`, `active`, `archived_at`) VALUES
(4, 'Priya', 'Sen', 'priya.sen@example.com', '2022-08-01', 40000.00, 3, 1, '2025-09-23 13:06:35');

-- --------------------------------------------------------

--
-- Table structure for table `emp_project`
--

CREATE TABLE `emp_project` (
  `emp_id` int(11) NOT NULL,
  `project_id` int(11) NOT NULL,
  `assigned_on` date NOT NULL DEFAULT curdate(),
  `role` varchar(100) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `emp_project`
--

INSERT INTO `emp_project` (`emp_id`, `project_id`, `assigned_on`, `role`) VALUES
(1, 1, '2024-01-15', 'Lead Developer'),
(2, 1, '2024-01-20', 'Developer'),
(2, 2, '2024-05-12', 'Developer'),
(3, 3, '2024-09-20', 'Sales Support');

-- --------------------------------------------------------

--
-- Table structure for table `projects`
--

CREATE TABLE `projects` (
  `project_id` int(11) NOT NULL,
  `name` varchar(150) NOT NULL,
  `start_date` date DEFAULT NULL,
  `end_date` date DEFAULT NULL,
  `status` enum('planned','active','completed','on-hold') NOT NULL DEFAULT 'planned'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `projects`
--

INSERT INTO `projects` (`project_id`, `name`, `start_date`, `end_date`, `status`) VALUES
(1, 'Website Revamp', '2024-01-01', NULL, 'active'),
(2, 'Mobile App', '2024-05-10', NULL, 'active'),
(3, 'Annual Audit', '2024-10-01', '2024-10-31', 'planned');

-- --------------------------------------------------------

--
-- Stand-in structure for view `vw_employee_summary`
-- (See below for the actual view)
--
CREATE TABLE `vw_employee_summary` (
`emp_id` int(11)
,`full_name` varchar(101)
,`email` varchar(200)
,`department` varchar(100)
,`salary` decimal(12,2)
,`hire_date` date
);

-- --------------------------------------------------------

--
-- Stand-in structure for view `vw_high_earners`
-- (See below for the actual view)
--
CREATE TABLE `vw_high_earners` (
`emp_id` int(11)
,`first_name` varchar(50)
,`last_name` varchar(50)
,`salary` decimal(12,2)
);

-- --------------------------------------------------------

--
-- Structure for view `vw_employee_summary`
--
DROP TABLE IF EXISTS `vw_employee_summary`;

CREATE ALGORITHM=UNDEFINED DEFINER=`root`@`localhost` SQL SECURITY DEFINER VIEW `vw_employee_summary`  AS SELECT `e`.`emp_id` AS `emp_id`, concat(`e`.`first_name`,' ',`e`.`last_name`) AS `full_name`, `e`.`email` AS `email`, `d`.`name` AS `department`, `e`.`salary` AS `salary`, `e`.`hire_date` AS `hire_date` FROM (`employees` `e` left join `departments` `d` on(`e`.`dept_id` = `d`.`dept_id`)) ;

-- --------------------------------------------------------

--
-- Structure for view `vw_high_earners`
--
DROP TABLE IF EXISTS `vw_high_earners`;

CREATE ALGORITHM=UNDEFINED DEFINER=`root`@`localhost` SQL SECURITY DEFINER VIEW `vw_high_earners`  AS SELECT `employees`.`emp_id` AS `emp_id`, `employees`.`first_name` AS `first_name`, `employees`.`last_name` AS `last_name`, `employees`.`salary` AS `salary` FROM `employees` WHERE `employees`.`salary` > 80000 ;

--
-- Indexes for dumped tables
--

--
-- Indexes for table `audit_log`
--
ALTER TABLE `audit_log`
  ADD PRIMARY KEY (`audit_id`);

--
-- Indexes for table `departments`
--
ALTER TABLE `departments`
  ADD PRIMARY KEY (`dept_id`),
  ADD UNIQUE KEY `name` (`name`);

--
-- Indexes for table `employees`
--
ALTER TABLE `employees`
  ADD PRIMARY KEY (`emp_id`),
  ADD UNIQUE KEY `email` (`email`),
  ADD KEY `idx_employees_dept` (`dept_id`),
  ADD KEY `idx_employees_lastname` (`last_name`);

--
-- Indexes for table `employees_archive`
--
ALTER TABLE `employees_archive`
  ADD PRIMARY KEY (`emp_id`),
  ADD UNIQUE KEY `email` (`email`),
  ADD KEY `fk_emp_dept` (`dept_id`);

--
-- Indexes for table `emp_project`
--
ALTER TABLE `emp_project`
  ADD PRIMARY KEY (`emp_id`,`project_id`),
  ADD KEY `fk_ep_proj` (`project_id`);

--
-- Indexes for table `projects`
--
ALTER TABLE `projects`
  ADD PRIMARY KEY (`project_id`),
  ADD KEY `idx_projects_status` (`status`);

--
-- AUTO_INCREMENT for dumped tables
--

--
-- AUTO_INCREMENT for table `audit_log`
--
ALTER TABLE `audit_log`
  MODIFY `audit_id` bigint(20) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=5;

--
-- AUTO_INCREMENT for table `departments`
--
ALTER TABLE `departments`
  MODIFY `dept_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=5;

--
-- AUTO_INCREMENT for table `employees`
--
ALTER TABLE `employees`
  MODIFY `emp_id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `employees_archive`
--
ALTER TABLE `employees_archive`
  MODIFY `emp_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=5;

--
-- AUTO_INCREMENT for table `projects`
--
ALTER TABLE `projects`
  MODIFY `project_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=4;

--
-- Constraints for dumped tables
--

--
-- Constraints for table `employees`
--
ALTER TABLE `employees`
  ADD CONSTRAINT `fk_emp_dept` FOREIGN KEY (`dept_id`) REFERENCES `departments` (`dept_id`) ON DELETE SET NULL ON UPDATE CASCADE;

--
-- Constraints for table `emp_project`
--
ALTER TABLE `emp_project`
  ADD CONSTRAINT `fk_ep_emp` FOREIGN KEY (`emp_id`) REFERENCES `employees` (`emp_id`) ON DELETE CASCADE ON UPDATE CASCADE,
  ADD CONSTRAINT `fk_ep_proj` FOREIGN KEY (`project_id`) REFERENCES `projects` (`project_id`) ON DELETE CASCADE ON UPDATE CASCADE;
COMMIT;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;

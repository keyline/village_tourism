-- MySQL dump 10.13  Distrib 8.4.3, for Win64 (x86_64)
--
-- Host: localhost    Database: fxcwwmuqyr
-- ------------------------------------------------------
-- Server version	8.4.3

/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!50503 SET NAMES utf8mb4 */;
/*!40103 SET @OLD_TIME_ZONE=@@TIME_ZONE */;
/*!40103 SET TIME_ZONE='+00:00' */;
/*!40014 SET @OLD_UNIQUE_CHECKS=@@UNIQUE_CHECKS, UNIQUE_CHECKS=0 */;
/*!40014 SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0 */;
/*!40101 SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='NO_AUTO_VALUE_ON_ZERO' */;
/*!40111 SET @OLD_SQL_NOTES=@@SQL_NOTES, SQL_NOTES=0 */;

--
-- Table structure for table `prod_accountants`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prod_accountants` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `name` varchar(150) COLLATE utf8mb4_unicode_ci NOT NULL,
  `level` varchar(10) COLLATE utf8mb4_unicode_ci NOT NULL,
  `is_chartered` tinyint(1) NOT NULL DEFAULT '0',
  `is_active` tinyint(1) NOT NULL DEFAULT '1',
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `prod_accountants_level_active_index` (`level`,`is_active`)
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `prod_accounting_access_rules`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prod_accounting_access_rules` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `role_name` varchar(50) COLLATE utf8mb4_unicode_ci NOT NULL,
  `capability` varchar(40) COLLATE utf8mb4_unicode_ci NOT NULL,
  `is_allowed` tinyint(1) NOT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `prod_acct_access_role_cap_unique` (`role_name`,`capability`)
) ENGINE=InnoDB AUTO_INCREMENT=23 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `prod_accounting_follow_ups`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prod_accounting_follow_ups` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `payroll_accounting_record_id` bigint unsigned DEFAULT NULL,
  `request_accounting_record_id` bigint unsigned DEFAULT NULL,
  `follow_up_on` date NOT NULL,
  `contact_person` varchar(150) COLLATE utf8mb4_unicode_ci NOT NULL,
  `purpose` text COLLATE utf8mb4_unicode_ci NOT NULL,
  `recorded_by` bigint unsigned NOT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  `fingerprint` varchar(64) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `prod_follow_up_fingerprint_unique` (`fingerprint`),
  KEY `prod_accounting_follow_ups_recorded_by_foreign` (`recorded_by`),
  KEY `prod_follow_up_payroll_index` (`payroll_accounting_record_id`),
  KEY `prod_follow_up_request_index` (`request_accounting_record_id`),
  KEY `prod_follow_up_date_index` (`follow_up_on`),
  CONSTRAINT `prod_accounting_follow_ups_recorded_by_foreign` FOREIGN KEY (`recorded_by`) REFERENCES `users` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `prod_follow_up_payroll_fk` FOREIGN KEY (`payroll_accounting_record_id`) REFERENCES `prod_payroll_accounting_records` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `prod_follow_up_request_fk` FOREIGN KEY (`request_accounting_record_id`) REFERENCES `prod_request_accounting_records` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB AUTO_INCREMENT=4 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `prod_accounting_handoff_batches`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prod_accounting_handoff_batches` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `batch_key` char(36) COLLATE utf8mb4_unicode_ci NOT NULL,
  `prepared_by` bigint unsigned NOT NULL,
  `record_count` int unsigned NOT NULL,
  `total_amount` decimal(14,2) NOT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  `currency` varchar(3) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'INR',
  PRIMARY KEY (`id`),
  UNIQUE KEY `prod_accounting_handoff_batches_batch_key_unique` (`batch_key`),
  KEY `prod_accounting_handoff_batches_prepared_by_foreign` (`prepared_by`),
  CONSTRAINT `prod_accounting_handoff_batches_prepared_by_foreign` FOREIGN KEY (`prepared_by`) REFERENCES `users` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `prod_accounting_handoff_rows`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prod_accounting_handoff_rows` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `batch_id` bigint unsigned NOT NULL,
  `source_key` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  `record_type` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  `source_id` bigint unsigned NOT NULL,
  `source_status` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  `employee_id` bigint unsigned DEFAULT NULL,
  `employee_code` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `employee_name` varchar(200) COLLATE utf8mb4_unicode_ci NOT NULL,
  `amount` decimal(12,2) NOT NULL,
  `record_date` date NOT NULL,
  `description` text COLLATE utf8mb4_unicode_ci NOT NULL,
  `source_updated_at` timestamp NULL DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  `paid_on` date DEFAULT NULL,
  `payment_reference` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `currency` varchar(3) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'INR',
  `entity_name` varchar(150) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `prod_accounting_handoff_rows_source_key_unique` (`source_key`),
  KEY `prod_accounting_handoff_rows_batch_id_foreign` (`batch_id`),
  KEY `prod_accounting_source_idx` (`record_type`,`source_id`),
  KEY `prod_accounting_handoff_rows_employee_id_foreign` (`employee_id`),
  CONSTRAINT `prod_accounting_handoff_rows_batch_id_foreign` FOREIGN KEY (`batch_id`) REFERENCES `prod_accounting_handoff_batches` (`id`) ON DELETE CASCADE,
  CONSTRAINT `prod_accounting_handoff_rows_employee_id_foreign` FOREIGN KEY (`employee_id`) REFERENCES `users` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `prod_accounting_report_rows`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prod_accounting_report_rows` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `snapshot_id` bigint unsigned NOT NULL,
  `source_type` varchar(30) COLLATE utf8mb4_unicode_ci NOT NULL,
  `source_id` bigint unsigned NOT NULL,
  `record_date` date NOT NULL,
  `entity_name` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `currency` varchar(3) COLLATE utf8mb4_unicode_ci NOT NULL,
  `amount` decimal(12,2) NOT NULL,
  `description` varchar(500) COLLATE utf8mb4_unicode_ci NOT NULL,
  `reference` varchar(150) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `prod_acct_report_rows_source_index` (`snapshot_id`,`source_type`),
  CONSTRAINT `prod_accounting_report_rows_snapshot_id_foreign` FOREIGN KEY (`snapshot_id`) REFERENCES `prod_accounting_report_snapshots` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `prod_accounting_report_snapshots`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prod_accounting_report_snapshots` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `generated_by` bigint unsigned NOT NULL,
  `filters` json NOT NULL,
  `record_count` int unsigned NOT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `prod_accounting_report_snapshots_generated_by_foreign` (`generated_by`),
  CONSTRAINT `prod_accounting_report_snapshots_generated_by_foreign` FOREIGN KEY (`generated_by`) REFERENCES `users` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `prod_accounting_role_assignments`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prod_accounting_role_assignments` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `user_id` bigint unsigned NOT NULL,
  `role_name` varchar(50) COLLATE utf8mb4_unicode_ci NOT NULL,
  `assigned_by` bigint unsigned DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `prod_accounting_role_assignments_user_id_unique` (`user_id`),
  KEY `prod_accounting_role_assignments_assigned_by_foreign` (`assigned_by`),
  CONSTRAINT `prod_accounting_role_assignments_assigned_by_foreign` FOREIGN KEY (`assigned_by`) REFERENCES `users` (`id`) ON DELETE SET NULL,
  CONSTRAINT `prod_accounting_role_assignments_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `prod_advance_requests`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prod_advance_requests` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `employee_id` bigint unsigned NOT NULL,
  `requested_by` bigint unsigned NOT NULL,
  `amount` decimal(12,2) NOT NULL,
  `needed_by` date NOT NULL,
  `purpose` text COLLATE utf8mb4_unicode_ci NOT NULL,
  `status` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'submitted',
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  `expense_category_id` bigint unsigned DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `prod_advance_requests_requested_by_foreign` (`requested_by`),
  KEY `prod_advance_requests_employee_id_created_at_index` (`employee_id`,`created_at`),
  KEY `prod_advance_requests_expense_category_id_foreign` (`expense_category_id`),
  CONSTRAINT `prod_advance_requests_employee_id_foreign` FOREIGN KEY (`employee_id`) REFERENCES `users` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `prod_advance_requests_expense_category_id_foreign` FOREIGN KEY (`expense_category_id`) REFERENCES `prod_expense_categories` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `prod_advance_requests_requested_by_foreign` FOREIGN KEY (`requested_by`) REFERENCES `users` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `prod_bank_accounts`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prod_bank_accounts` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `label` varchar(150) COLLATE utf8mb4_unicode_ci NOT NULL,
  `bank_name` varchar(150) COLLATE utf8mb4_unicode_ci NOT NULL,
  `bank_id` bigint unsigned DEFAULT NULL,
  `account_last_four` varchar(4) COLLATE utf8mb4_unicode_ci NOT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT '1',
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `prod_bank_accounts_label_unique` (`label`),
  KEY `prod_bank_accounts_bank_id_foreign` (`bank_id`),
  CONSTRAINT `prod_bank_accounts_bank_id_foreign` FOREIGN KEY (`bank_id`) REFERENCES `prod_banks` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `prod_banks`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prod_banks` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `name` varchar(180) COLLATE utf8mb4_unicode_ci NOT NULL,
  `category` varchar(40) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `prod_banks_name_unique` (`name`)
) ENGINE=InnoDB AUTO_INCREMENT=121 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `prod_bonus_deduction_applications`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prod_bonus_deduction_applications` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `employee_id` bigint unsigned NOT NULL,
  `salary_month` date NOT NULL,
  `monthly_salary_id` bigint unsigned NOT NULL,
  `bonus` decimal(12,2) NOT NULL,
  `deduction` decimal(12,2) NOT NULL,
  `applied_by` bigint unsigned DEFAULT NULL,
  `applied_at` timestamp NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `prod_bonus_application_employee_month_unique` (`employee_id`,`salary_month`),
  KEY `prod_bonus_deduction_applications_monthly_salary_id_foreign` (`monthly_salary_id`),
  KEY `prod_bonus_deduction_applications_applied_by_foreign` (`applied_by`),
  CONSTRAINT `prod_bonus_deduction_applications_applied_by_foreign` FOREIGN KEY (`applied_by`) REFERENCES `users` (`id`) ON DELETE SET NULL,
  CONSTRAINT `prod_bonus_deduction_applications_employee_id_foreign` FOREIGN KEY (`employee_id`) REFERENCES `users` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `prod_bonus_deduction_applications_monthly_salary_id_foreign` FOREIGN KEY (`monthly_salary_id`) REFERENCES `prod_monthly_salaries` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=5 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `prod_bonus_deductions`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prod_bonus_deductions` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `employee_id` bigint unsigned NOT NULL,
  `salary_month` date NOT NULL,
  `type` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  `description` varchar(150) COLLATE utf8mb4_unicode_ci NOT NULL,
  `amount` decimal(12,2) NOT NULL,
  `notes` text COLLATE utf8mb4_unicode_ci,
  `created_by` bigint unsigned DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  `salary_head_id` bigint unsigned DEFAULT NULL,
  `proof_path` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `prod_bonus_deductions_created_by_foreign` (`created_by`),
  KEY `prod_bonus_deductions_employee_id_salary_month_index` (`employee_id`,`salary_month`),
  KEY `prod_bonus_deductions_salary_head_id_foreign` (`salary_head_id`),
  CONSTRAINT `prod_bonus_deductions_created_by_foreign` FOREIGN KEY (`created_by`) REFERENCES `users` (`id`) ON DELETE SET NULL,
  CONSTRAINT `prod_bonus_deductions_employee_id_foreign` FOREIGN KEY (`employee_id`) REFERENCES `users` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `prod_bonus_deductions_salary_head_id_foreign` FOREIGN KEY (`salary_head_id`) REFERENCES `prod_salary_heads` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB AUTO_INCREMENT=6 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `prod_employee_designations`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prod_employee_designations` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `name` varchar(150) COLLATE utf8mb4_unicode_ci NOT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `prod_employee_designations_name_unique` (`name`)
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `prod_employee_statuses`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prod_employee_statuses` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `name` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `prod_employee_statuses_name_unique` (`name`)
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `prod_entities`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prod_entities` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `code` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  `name` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT '1',
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `prod_entities_code_unique` (`code`),
  UNIQUE KEY `prod_entities_name_unique` (`name`)
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `prod_expense_categories`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prod_expense_categories` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `name` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT '1',
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  `parent_id` bigint unsigned DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `prod_expense_categories_name_unique` (`name`),
  KEY `prod_expense_categories_parent_id_foreign` (`parent_id`),
  CONSTRAINT `prod_expense_categories_parent_id_foreign` FOREIGN KEY (`parent_id`) REFERENCES `prod_expense_categories` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB AUTO_INCREMENT=20 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `prod_expense_records`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prod_expense_records` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `expense_date` date NOT NULL,
  `category` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  `description` varchar(500) COLLATE utf8mb4_unicode_ci NOT NULL,
  `amount` decimal(12,2) NOT NULL,
  `currency` varchar(3) COLLATE utf8mb4_unicode_ci NOT NULL,
  `entity_id` bigint unsigned NOT NULL,
  `bank_account_id` bigint unsigned DEFAULT NULL,
  `payroll_accounting_record_id` bigint unsigned DEFAULT NULL,
  `request_accounting_record_id` bigint unsigned DEFAULT NULL,
  `reference` varchar(150) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `notes` text COLLATE utf8mb4_unicode_ci,
  `recorded_by` bigint unsigned NOT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  `expense_category_id` bigint unsigned DEFAULT NULL,
  `receipt_path` varchar(500) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `receipt_name` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `prod_expense_records_entity_id_foreign` (`entity_id`),
  KEY `prod_expense_records_bank_account_id_foreign` (`bank_account_id`),
  KEY `prod_expense_records_recorded_by_foreign` (`recorded_by`),
  KEY `prod_expense_date_index` (`expense_date`),
  KEY `prod_expense_payroll_index` (`payroll_accounting_record_id`),
  KEY `prod_expense_request_index` (`request_accounting_record_id`),
  KEY `prod_expense_records_expense_category_id_foreign` (`expense_category_id`),
  CONSTRAINT `prod_expense_payroll_fk` FOREIGN KEY (`payroll_accounting_record_id`) REFERENCES `prod_payroll_accounting_records` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `prod_expense_records_bank_account_id_foreign` FOREIGN KEY (`bank_account_id`) REFERENCES `prod_bank_accounts` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `prod_expense_records_entity_id_foreign` FOREIGN KEY (`entity_id`) REFERENCES `prod_entities` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `prod_expense_records_expense_category_id_foreign` FOREIGN KEY (`expense_category_id`) REFERENCES `prod_expense_categories` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `prod_expense_records_recorded_by_foreign` FOREIGN KEY (`recorded_by`) REFERENCES `users` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `prod_expense_request_fk` FOREIGN KEY (`request_accounting_record_id`) REFERENCES `prod_request_accounting_records` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `prod_financial_report_rows`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prod_financial_report_rows` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `snapshot_id` bigint unsigned NOT NULL,
  `record_type` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  `source_id` bigint unsigned NOT NULL,
  `employee_name` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `employee_code` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `status` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  `amount` decimal(12,2) NOT NULL,
  `record_date` date NOT NULL,
  `details` text COLLATE utf8mb4_unicode_ci NOT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `prod_financial_rows_snapshot_idx` (`snapshot_id`,`record_type`),
  CONSTRAINT `prod_financial_report_rows_snapshot_id_foreign` FOREIGN KEY (`snapshot_id`) REFERENCES `prod_financial_report_snapshots` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `prod_financial_report_snapshots`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prod_financial_report_snapshots` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `generated_by` bigint unsigned NOT NULL,
  `filters` json NOT NULL,
  `advance_count` int unsigned NOT NULL,
  `advance_total` decimal(14,2) NOT NULL,
  `reimbursement_count` int unsigned NOT NULL,
  `reimbursement_total` decimal(14,2) NOT NULL,
  `paid_total` decimal(14,2) NOT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `prod_financial_report_snapshots_generated_by_foreign` (`generated_by`),
  CONSTRAINT `prod_financial_report_snapshots_generated_by_foreign` FOREIGN KEY (`generated_by`) REFERENCES `users` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `prod_junior_accountant_reviews`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prod_junior_accountant_reviews` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `payroll_accounting_record_id` bigint unsigned DEFAULT NULL,
  `request_accounting_record_id` bigint unsigned DEFAULT NULL,
  `status` varchar(25) COLLATE utf8mb4_unicode_ci NOT NULL,
  `accountant_name` varchar(150) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `reviewed_on` date DEFAULT NULL,
  `note` text COLLATE utf8mb4_unicode_ci,
  `recorded_by` bigint unsigned NOT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  `accountant_id` bigint unsigned DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `prod_ja_review_payroll_unique` (`payroll_accounting_record_id`),
  UNIQUE KEY `prod_ja_review_request_unique` (`request_accounting_record_id`),
  KEY `prod_junior_accountant_reviews_recorded_by_foreign` (`recorded_by`),
  KEY `prod_junior_accountant_reviews_accountant_id_foreign` (`accountant_id`),
  CONSTRAINT `prod_ja_review_payroll_fk` FOREIGN KEY (`payroll_accounting_record_id`) REFERENCES `prod_payroll_accounting_records` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `prod_ja_review_request_fk` FOREIGN KEY (`request_accounting_record_id`) REFERENCES `prod_request_accounting_records` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `prod_junior_accountant_reviews_accountant_id_foreign` FOREIGN KEY (`accountant_id`) REFERENCES `prod_accountants` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `prod_junior_accountant_reviews_recorded_by_foreign` FOREIGN KEY (`recorded_by`) REFERENCES `users` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `prod_leave_comments`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prod_leave_comments` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `leave_request_id` bigint unsigned NOT NULL,
  `author_user_id` bigint unsigned NOT NULL,
  `comment` text COLLATE utf8mb4_unicode_ci NOT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `prod_leave_comments_author_user_id_foreign` (`author_user_id`),
  KEY `prod_leave_comments_leave_request_id_created_at_index` (`leave_request_id`,`created_at`),
  CONSTRAINT `prod_leave_comments_author_user_id_foreign` FOREIGN KEY (`author_user_id`) REFERENCES `users` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `prod_leave_comments_leave_request_id_foreign` FOREIGN KEY (`leave_request_id`) REFERENCES `prod_leave_requests` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `prod_leave_notice_rules`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prod_leave_notice_rules` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `request_type` varchar(30) COLLATE utf8mb4_unicode_ci NOT NULL,
  `notice_months` tinyint unsigned NOT NULL DEFAULT '0',
  `notice_days` smallint unsigned NOT NULL DEFAULT '0',
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `prod_leave_notice_rules_request_type_unique` (`request_type`)
) ENGINE=InnoDB AUTO_INCREMENT=4 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `prod_leave_policies`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prod_leave_policies` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `working_weekdays` json NOT NULL,
  `exclude_holidays` tinyint(1) NOT NULL DEFAULT '1',
  `is_demo` tinyint(1) NOT NULL DEFAULT '1',
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `prod_leave_requests`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prod_leave_requests` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `employee_id` bigint unsigned NOT NULL,
  `requested_by` bigint unsigned NOT NULL,
  `leave_type` varchar(10) COLLATE utf8mb4_unicode_ci NOT NULL,
  `start_date` date NOT NULL,
  `end_date` date NOT NULL,
  `days` decimal(5,1) NOT NULL,
  `reason` text COLLATE utf8mb4_unicode_ci NOT NULL,
  `status` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'pending',
  `decision_note` text COLLATE utf8mb4_unicode_ci,
  `decided_by` bigint unsigned DEFAULT NULL,
  `decided_at` timestamp NULL DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  `request_type` varchar(30) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'other',
  `charge_dates` json DEFAULT NULL,
  `first_approved_by` bigint unsigned DEFAULT NULL,
  `first_approved_at` timestamp NULL DEFAULT NULL,
  `emergency_type` varchar(30) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `evidence_path` varchar(500) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `evidence_name` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `evidence_requested_by` bigint unsigned DEFAULT NULL,
  `evidence_requested_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `prod_leave_requests_requested_by_foreign` (`requested_by`),
  KEY `prod_leave_requests_decided_by_foreign` (`decided_by`),
  KEY `prod_leave_requests_employee_id_start_date_end_date_index` (`employee_id`,`start_date`,`end_date`),
  KEY `prod_leave_requests_status_index` (`status`),
  KEY `prod_leave_requests_first_approved_by_foreign` (`first_approved_by`),
  KEY `prod_leave_requests_evidence_requested_by_foreign` (`evidence_requested_by`),
  CONSTRAINT `prod_leave_requests_decided_by_foreign` FOREIGN KEY (`decided_by`) REFERENCES `users` (`id`) ON DELETE SET NULL,
  CONSTRAINT `prod_leave_requests_employee_id_foreign` FOREIGN KEY (`employee_id`) REFERENCES `users` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `prod_leave_requests_evidence_requested_by_foreign` FOREIGN KEY (`evidence_requested_by`) REFERENCES `users` (`id`) ON DELETE SET NULL,
  CONSTRAINT `prod_leave_requests_first_approved_by_foreign` FOREIGN KEY (`first_approved_by`) REFERENCES `users` (`id`) ON DELETE SET NULL,
  CONSTRAINT `prod_leave_requests_requested_by_foreign` FOREIGN KEY (`requested_by`) REFERENCES `users` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB AUTO_INCREMENT=5 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `prod_leave_supervisors`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prod_leave_supervisors` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `employee_id` bigint unsigned NOT NULL,
  `supervisor_user_id` bigint unsigned DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  `second_supervisor_user_id` bigint unsigned DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `prod_leave_supervisors_employee_id_unique` (`employee_id`),
  KEY `prod_leave_supervisors_supervisor_user_id_foreign` (`supervisor_user_id`),
  KEY `prod_leave_supervisors_second_supervisor_user_id_foreign` (`second_supervisor_user_id`),
  CONSTRAINT `prod_leave_supervisors_employee_id_foreign` FOREIGN KEY (`employee_id`) REFERENCES `users` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `prod_leave_supervisors_second_supervisor_user_id_foreign` FOREIGN KEY (`second_supervisor_user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL,
  CONSTRAINT `prod_leave_supervisors_supervisor_user_id_foreign` FOREIGN KEY (`supervisor_user_id`) REFERENCES `users` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB AUTO_INCREMENT=5 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `prod_legacy_staff_records`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prod_legacy_staff_records` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `source_table` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  `source_id` bigint unsigned NOT NULL,
  `record_json` longtext COLLATE utf8mb4_unicode_ci NOT NULL,
  `archived_at` timestamp NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `prod_legacy_staff_records_source_table_source_id_unique` (`source_table`,`source_id`)
) ENGINE=InnoDB AUTO_INCREMENT=35 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `prod_monthly_salaries`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prod_monthly_salaries` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `user_id` bigint unsigned DEFAULT NULL,
  `employee_id` bigint unsigned DEFAULT NULL,
  `salary_month` date NOT NULL,
  `basic_salary` decimal(12,2) NOT NULL,
  `performance_adjustment` decimal(12,2) NOT NULL DEFAULT '0.00',
  `bonus` decimal(12,2) NOT NULL DEFAULT '0.00',
  `other_deductions` decimal(12,2) NOT NULL DEFAULT '0.00',
  `unpaid_leave_days` decimal(6,2) NOT NULL DEFAULT '0.00',
  `working_days` tinyint unsigned NOT NULL,
  `unpaid_leave_deduction` decimal(12,2) NOT NULL DEFAULT '0.00',
  `net_salary` decimal(12,2) NOT NULL,
  `notes` text COLLATE utf8mb4_unicode_ci,
  `calculated_by` bigint unsigned DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  `statutory_deductions` decimal(12,2) NOT NULL DEFAULT '0.00',
  `statutory_employer_cost` decimal(12,2) NOT NULL DEFAULT '0.00',
  `statutory_lines` json DEFAULT NULL,
  `advance_recovery` decimal(12,2) NOT NULL DEFAULT '0.00',
  `payroll_reimbursement` decimal(12,2) NOT NULL DEFAULT '0.00',
  `transfer_amount` decimal(12,2) DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `prod_monthly_salaries_user_id_salary_month_unique` (`user_id`,`salary_month`),
  UNIQUE KEY `prod_monthly_salaries_employee_id_salary_month_unique` (`employee_id`,`salary_month`),
  KEY `prod_monthly_salaries_calculated_by_foreign` (`calculated_by`),
  KEY `prod_monthly_salaries_salary_month_index` (`salary_month`),
  CONSTRAINT `prod_monthly_salaries_calculated_by_foreign` FOREIGN KEY (`calculated_by`) REFERENCES `users` (`id`) ON DELETE SET NULL,
  CONSTRAINT `prod_monthly_salaries_employee_id_foreign` FOREIGN KEY (`employee_id`) REFERENCES `users` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `prod_monthly_salaries_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB AUTO_INCREMENT=12 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `prod_payroll_accounting_records`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prod_payroll_accounting_records` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `monthly_salary_id` bigint unsigned NOT NULL,
  `payroll_run_id` bigint unsigned DEFAULT NULL,
  `record_type` varchar(30) COLLATE utf8mb4_unicode_ci NOT NULL,
  `record_date` date NOT NULL,
  `amount` decimal(12,2) NOT NULL,
  `reference` varchar(150) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `notes` text COLLATE utf8mb4_unicode_ci,
  `recorded_by` bigint unsigned NOT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  `currency` varchar(3) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'INR',
  `exchange_rate` decimal(12,4) NOT NULL DEFAULT '1.0000',
  `source_amount_inr` decimal(12,2) DEFAULT NULL,
  `entity_id` bigint unsigned DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `prod_payroll_acct_salary_type_unique` (`monthly_salary_id`,`record_type`),
  KEY `prod_payroll_accounting_records_recorded_by_foreign` (`recorded_by`),
  KEY `prod_payroll_acct_date_index` (`record_date`),
  KEY `prod_payroll_accounting_records_entity_id_foreign` (`entity_id`),
  KEY `prod_payroll_accounting_records_payroll_run_id_foreign` (`payroll_run_id`),
  CONSTRAINT `prod_payroll_accounting_records_entity_id_foreign` FOREIGN KEY (`entity_id`) REFERENCES `prod_entities` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `prod_payroll_accounting_records_monthly_salary_id_foreign` FOREIGN KEY (`monthly_salary_id`) REFERENCES `prod_monthly_salaries` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `prod_payroll_accounting_records_payroll_run_id_foreign` FOREIGN KEY (`payroll_run_id`) REFERENCES `prod_payroll_runs` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `prod_payroll_accounting_records_recorded_by_foreign` FOREIGN KEY (`recorded_by`) REFERENCES `users` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB AUTO_INCREMENT=4 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `prod_payroll_attendance_days`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prod_payroll_attendance_days` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `user_id` bigint unsigned NOT NULL,
  `attendance_date` date NOT NULL,
  `status` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  `worked_time` varchar(5) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `reason` varchar(250) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `source` varchar(10) COLLATE utf8mb4_unicode_ci NOT NULL,
  `recorded_by` bigint unsigned NOT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `prod_payroll_attendance_days_user_id_attendance_date_unique` (`user_id`,`attendance_date`),
  KEY `prod_payroll_attendance_days_recorded_by_foreign` (`recorded_by`),
  CONSTRAINT `prod_payroll_attendance_days_recorded_by_foreign` FOREIGN KEY (`recorded_by`) REFERENCES `users` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `prod_payroll_attendance_days_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB AUTO_INCREMENT=245 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `prod_payroll_attendance_snapshots`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prod_payroll_attendance_snapshots` (
  `monthly_salary_id` bigint unsigned NOT NULL,
  `days` json NOT NULL,
  `source_hash` varchar(64) COLLATE utf8mb4_unicode_ci NOT NULL,
  `denominator_days` tinyint unsigned NOT NULL,
  `unpaid_days` decimal(6,2) NOT NULL,
  `deduction` decimal(12,2) NOT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`monthly_salary_id`),
  CONSTRAINT `prod_payroll_attendance_snapshots_monthly_salary_id_foreign` FOREIGN KEY (`monthly_salary_id`) REFERENCES `prod_monthly_salaries` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `prod_payroll_financial_lines`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prod_payroll_financial_lines` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `payroll_run_id` bigint unsigned NOT NULL,
  `monthly_salary_id` bigint unsigned NOT NULL,
  `employee_id` bigint unsigned NOT NULL,
  `advance_recovery_schedule_id` bigint unsigned DEFAULT NULL,
  `reimbursement_claim_id` bigint unsigned DEFAULT NULL,
  `type` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  `amount` decimal(12,2) NOT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `prod_financial_recovery_unique` (`advance_recovery_schedule_id`),
  UNIQUE KEY `prod_financial_claim_unique` (`reimbursement_claim_id`),
  KEY `prod_payroll_financial_lines_payroll_run_id_foreign` (`payroll_run_id`),
  KEY `prod_payroll_financial_lines_monthly_salary_id_foreign` (`monthly_salary_id`),
  KEY `prod_payroll_financial_lines_employee_id_foreign` (`employee_id`),
  CONSTRAINT `prod_financial_claim_fk` FOREIGN KEY (`reimbursement_claim_id`) REFERENCES `prod_reimbursement_claims` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `prod_financial_schedule_fk` FOREIGN KEY (`advance_recovery_schedule_id`) REFERENCES `prod_advance_recovery_schedules` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `prod_payroll_financial_lines_employee_id_foreign` FOREIGN KEY (`employee_id`) REFERENCES `users` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `prod_payroll_financial_lines_monthly_salary_id_foreign` FOREIGN KEY (`monthly_salary_id`) REFERENCES `prod_monthly_salaries` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `prod_payroll_financial_lines_payroll_run_id_foreign` FOREIGN KEY (`payroll_run_id`) REFERENCES `prod_payroll_runs` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `prod_payroll_leave_snapshots`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prod_payroll_leave_snapshots` (
  `monthly_salary_id` bigint unsigned NOT NULL,
  `sources` json NOT NULL,
  `paid_dates` json NOT NULL,
  `unpaid_dates` json NOT NULL,
  `unpaid_days` decimal(6,2) NOT NULL,
  `working_days` tinyint unsigned NOT NULL,
  `daily_rate` decimal(12,2) NOT NULL,
  `deduction` decimal(12,2) NOT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`monthly_salary_id`),
  CONSTRAINT `prod_payroll_leave_snapshots_monthly_salary_id_foreign` FOREIGN KEY (`monthly_salary_id`) REFERENCES `prod_monthly_salaries` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `prod_payroll_payslip_snapshots`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prod_payroll_payslip_snapshots` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `payroll_run_id` bigint unsigned NOT NULL,
  `monthly_salary_id` bigint unsigned NOT NULL,
  `user_id` bigint unsigned NOT NULL,
  `salary_month` date NOT NULL,
  `staff_name` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `employee_code` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `salary_effective_from` date DEFAULT NULL,
  `monthly_salary` decimal(12,2) NOT NULL,
  `base_salary` decimal(12,2) NOT NULL,
  `available_performance_bonus` decimal(12,2) NOT NULL,
  `performance_bonus_deduction` decimal(12,2) NOT NULL,
  `other_bonus` decimal(12,2) NOT NULL,
  `other_deductions` decimal(12,2) NOT NULL,
  `unpaid_leave_days` decimal(6,2) NOT NULL,
  `working_days` tinyint unsigned NOT NULL,
  `unpaid_leave_deduction` decimal(12,2) NOT NULL,
  `net_salary` decimal(12,2) NOT NULL,
  `adjustment_lines` json NOT NULL,
  `paid_leave_dates` json NOT NULL,
  `unpaid_leave_dates` json NOT NULL,
  `approved_at` timestamp NOT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  `statutory_deductions` decimal(12,2) NOT NULL DEFAULT '0.00',
  `statutory_employer_cost` decimal(12,2) NOT NULL DEFAULT '0.00',
  `statutory_lines` json DEFAULT NULL,
  `advance_recovery` decimal(12,2) NOT NULL DEFAULT '0.00',
  `payroll_reimbursement` decimal(12,2) NOT NULL DEFAULT '0.00',
  `transfer_amount` decimal(12,2) DEFAULT NULL,
  `association_type` varchar(20) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `work_pattern` varchar(20) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `prod_payroll_payslip_snapshots_payroll_run_id_user_id_unique` (`payroll_run_id`,`user_id`),
  UNIQUE KEY `prod_payroll_payslip_snapshots_monthly_salary_id_unique` (`monthly_salary_id`),
  KEY `prod_payroll_payslip_snapshots_user_id_foreign` (`user_id`),
  KEY `prod_payroll_payslip_snapshots_salary_month_index` (`salary_month`),
  CONSTRAINT `prod_payroll_payslip_snapshots_monthly_salary_id_foreign` FOREIGN KEY (`monthly_salary_id`) REFERENCES `prod_monthly_salaries` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `prod_payroll_payslip_snapshots_payroll_run_id_foreign` FOREIGN KEY (`payroll_run_id`) REFERENCES `prod_payroll_runs` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `prod_payroll_payslip_snapshots_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB AUTO_INCREMENT=5 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `prod_payroll_policy_reviews`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prod_payroll_policy_reviews` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `rule_key` varchar(40) COLLATE utf8mb4_unicode_ci NOT NULL,
  `confirmed_rule` text COLLATE utf8mb4_unicode_ci,
  `effective_from` date DEFAULT NULL,
  `status` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'pending',
  `confirmed_by` bigint unsigned DEFAULT NULL,
  `confirmed_at` timestamp NULL DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `prod_payroll_policy_reviews_rule_key_unique` (`rule_key`),
  KEY `prod_payroll_policy_reviews_confirmed_by_foreign` (`confirmed_by`),
  CONSTRAINT `prod_payroll_policy_reviews_confirmed_by_foreign` FOREIGN KEY (`confirmed_by`) REFERENCES `users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB AUTO_INCREMENT=6 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `prod_payroll_run_events`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prod_payroll_run_events` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `payroll_run_id` bigint unsigned NOT NULL,
  `from_status` varchar(20) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `to_status` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  `actor_id` bigint unsigned NOT NULL,
  `occurred_at` timestamp NOT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `prod_payroll_run_events_actor_id_foreign` (`actor_id`),
  KEY `prod_payroll_run_events_payroll_run_id_occurred_at_index` (`payroll_run_id`,`occurred_at`),
  CONSTRAINT `prod_payroll_run_events_actor_id_foreign` FOREIGN KEY (`actor_id`) REFERENCES `users` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `prod_payroll_run_events_payroll_run_id_foreign` FOREIGN KEY (`payroll_run_id`) REFERENCES `prod_payroll_runs` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=11 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `prod_payroll_run_items`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prod_payroll_run_items` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `payroll_run_id` bigint unsigned NOT NULL,
  `user_id` bigint unsigned NOT NULL,
  `monthly_salary_id` bigint unsigned NOT NULL,
  `monthly_salary` decimal(12,2) NOT NULL,
  `performance_adjustment` decimal(12,2) NOT NULL,
  `bonus` decimal(12,2) NOT NULL,
  `other_deductions` decimal(12,2) NOT NULL,
  `unpaid_leave_days` decimal(6,2) NOT NULL,
  `unpaid_leave_deduction` decimal(12,2) NOT NULL,
  `net_salary` decimal(12,2) NOT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  `statutory_deductions` decimal(12,2) NOT NULL DEFAULT '0.00',
  `statutory_employer_cost` decimal(12,2) NOT NULL DEFAULT '0.00',
  `statutory_lines` json DEFAULT NULL,
  `advance_recovery` decimal(12,2) NOT NULL DEFAULT '0.00',
  `payroll_reimbursement` decimal(12,2) NOT NULL DEFAULT '0.00',
  `transfer_amount` decimal(12,2) DEFAULT NULL,
  `association_type` varchar(20) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `work_pattern` varchar(20) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `prod_payroll_run_items_payroll_run_id_user_id_unique` (`payroll_run_id`,`user_id`),
  KEY `prod_payroll_run_items_user_id_foreign` (`user_id`),
  KEY `prod_payroll_run_items_monthly_salary_id_foreign` (`monthly_salary_id`),
  CONSTRAINT `prod_payroll_run_items_monthly_salary_id_foreign` FOREIGN KEY (`monthly_salary_id`) REFERENCES `prod_monthly_salaries` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `prod_payroll_run_items_payroll_run_id_foreign` FOREIGN KEY (`payroll_run_id`) REFERENCES `prod_payroll_runs` (`id`) ON DELETE CASCADE,
  CONSTRAINT `prod_payroll_run_items_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB AUTO_INCREMENT=9 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `prod_payroll_runs`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prod_payroll_runs` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `salary_month` date NOT NULL,
  `status` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'prepared',
  `staff_count` int unsigned NOT NULL,
  `total_net_salary` decimal(14,2) NOT NULL,
  `prepared_by` bigint unsigned NOT NULL,
  `prepared_at` timestamp NOT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  `reviewed_by` bigint unsigned DEFAULT NULL,
  `reviewed_at` timestamp NULL DEFAULT NULL,
  `approved_by` bigint unsigned DEFAULT NULL,
  `approved_at` timestamp NULL DEFAULT NULL,
  `paid_by` bigint unsigned DEFAULT NULL,
  `paid_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `prod_payroll_runs_salary_month_unique` (`salary_month`),
  KEY `prod_payroll_runs_prepared_by_foreign` (`prepared_by`),
  KEY `prod_payroll_runs_reviewed_by_foreign` (`reviewed_by`),
  KEY `prod_payroll_runs_approved_by_foreign` (`approved_by`),
  KEY `prod_payroll_runs_paid_by_foreign` (`paid_by`),
  CONSTRAINT `prod_payroll_runs_approved_by_foreign` FOREIGN KEY (`approved_by`) REFERENCES `users` (`id`) ON DELETE SET NULL,
  CONSTRAINT `prod_payroll_runs_paid_by_foreign` FOREIGN KEY (`paid_by`) REFERENCES `users` (`id`) ON DELETE SET NULL,
  CONSTRAINT `prod_payroll_runs_prepared_by_foreign` FOREIGN KEY (`prepared_by`) REFERENCES `users` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `prod_payroll_runs_reviewed_by_foreign` FOREIGN KEY (`reviewed_by`) REFERENCES `users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `prod_payroll_settings`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prod_payroll_settings` (
  `id` tinyint unsigned NOT NULL,
  `financial_year_start_month` tinyint unsigned NOT NULL DEFAULT '4',
  `lop_denominator` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'calendar_days',
  `professional_tax_state` varchar(2) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'WB',
  `payable_days_source` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'attendance',
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  `pf_enabled` tinyint(1) NOT NULL DEFAULT '1',
  `esi_enabled` tinyint(1) NOT NULL DEFAULT '1',
  `pt_enabled` tinyint(1) NOT NULL DEFAULT '1',
  `lwf_enabled` tinyint(1) NOT NULL DEFAULT '0',
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `prod_performance_evaluations`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prod_performance_evaluations` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `employee_id` bigint unsigned NOT NULL,
  `evaluation_month` date NOT NULL,
  `score_count` int unsigned NOT NULL,
  `average_score` decimal(4,2) DEFAULT NULL,
  `synced_at` timestamp NOT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  `bonus_deduction_percent` tinyint unsigned NOT NULL DEFAULT '0',
  `warning_count` int unsigned NOT NULL DEFAULT '0',
  PRIMARY KEY (`id`),
  UNIQUE KEY `prod_evaluation_employee_month_unique` (`employee_id`,`evaluation_month`),
  CONSTRAINT `prod_performance_evaluations_employee_id_foreign` FOREIGN KEY (`employee_id`) REFERENCES `users` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `prod_pto_accrual_rules`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prod_pto_accrual_rules` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `service_months` int unsigned NOT NULL,
  `days_per_month` decimal(5,2) NOT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `prod_pto_accrual_rules_service_months_unique` (`service_months`)
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `prod_pto_profiles`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prod_pto_profiles` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `employee_id` bigint unsigned NOT NULL,
  `accrual_start_date` date NOT NULL,
  `opening_days` decimal(6,2) NOT NULL DEFAULT '0.00',
  `used_days` decimal(6,2) NOT NULL DEFAULT '0.00',
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `prod_pto_profiles_employee_id_unique` (`employee_id`),
  CONSTRAINT `prod_pto_profiles_employee_id_foreign` FOREIGN KEY (`employee_id`) REFERENCES `users` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB AUTO_INCREMENT=6 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `prod_reimbursement_claims`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prod_reimbursement_claims` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `employee_id` bigint unsigned NOT NULL,
  `submitted_by` bigint unsigned NOT NULL,
  `expense_date` date NOT NULL,
  `expense_type` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  `amount` decimal(12,2) NOT NULL,
  `description` text COLLATE utf8mb4_unicode_ci NOT NULL,
  `receipt_path` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `status` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'submitted',
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  `expense_category_id` bigint unsigned DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `prod_reimbursement_claims_submitted_by_foreign` (`submitted_by`),
  KEY `prod_reimbursement_claims_employee_id_created_at_index` (`employee_id`,`created_at`),
  KEY `prod_reimbursement_claims_expense_category_id_foreign` (`expense_category_id`),
  CONSTRAINT `prod_reimbursement_claims_employee_id_foreign` FOREIGN KEY (`employee_id`) REFERENCES `users` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `prod_reimbursement_claims_expense_category_id_foreign` FOREIGN KEY (`expense_category_id`) REFERENCES `prod_expense_categories` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `prod_reimbursement_claims_submitted_by_foreign` FOREIGN KEY (`submitted_by`) REFERENCES `users` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `prod_reimbursement_payroll_choices`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prod_reimbursement_payroll_choices` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `reimbursement_claim_id` bigint unsigned NOT NULL,
  `salary_month` date DEFAULT NULL,
  `payment_method` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  `created_by` bigint unsigned NOT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `prod_reimbursement_payroll_choices_reimbursement_claim_id_unique` (`reimbursement_claim_id`),
  KEY `prod_reimbursement_payroll_choices_created_by_foreign` (`created_by`),
  CONSTRAINT `prod_reim_choice_claim_fk` FOREIGN KEY (`reimbursement_claim_id`) REFERENCES `prod_reimbursement_claims` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `prod_reimbursement_payroll_choices_created_by_foreign` FOREIGN KEY (`created_by`) REFERENCES `users` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `prod_report_snapshot_rows`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prod_report_snapshot_rows` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `snapshot_id` bigint unsigned NOT NULL,
  `employee_id` bigint unsigned DEFAULT NULL,
  `employee_name` varchar(150) COLLATE utf8mb4_unicode_ci NOT NULL,
  `employee_code` varchar(30) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `net_salary` decimal(12,2) DEFAULT NULL,
  `payment_status` varchar(20) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `paid_amount` decimal(12,2) DEFAULT NULL,
  `pto_earned` decimal(7,2) DEFAULT NULL,
  `pto_available` decimal(6,2) DEFAULT NULL,
  `pto_used` decimal(6,2) DEFAULT NULL,
  `uto_days` decimal(6,1) NOT NULL DEFAULT '0.0',
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `prod_report_snapshot_rows_snapshot_id_employee_id_unique` (`snapshot_id`,`employee_id`),
  KEY `prod_report_snapshot_rows_employee_id_foreign` (`employee_id`),
  CONSTRAINT `prod_report_snapshot_rows_employee_id_foreign` FOREIGN KEY (`employee_id`) REFERENCES `users` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `prod_report_snapshot_rows_snapshot_id_foreign` FOREIGN KEY (`snapshot_id`) REFERENCES `prod_report_snapshots` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `prod_report_snapshots`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prod_report_snapshots` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `report_month` date NOT NULL,
  `generated_by` bigint unsigned DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `prod_report_snapshots_generated_by_foreign` (`generated_by`),
  KEY `prod_report_snapshots_report_month_index` (`report_month`),
  CONSTRAINT `prod_report_snapshots_generated_by_foreign` FOREIGN KEY (`generated_by`) REFERENCES `users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `prod_request_accounting_records`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prod_request_accounting_records` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `advance_request_id` bigint unsigned DEFAULT NULL,
  `reimbursement_claim_id` bigint unsigned DEFAULT NULL,
  `record_type` varchar(30) COLLATE utf8mb4_unicode_ci NOT NULL,
  `record_date` date NOT NULL,
  `amount` decimal(12,2) NOT NULL,
  `reference` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `notes` text COLLATE utf8mb4_unicode_ci,
  `recorded_by` bigint unsigned NOT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  `currency` varchar(3) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'INR',
  `exchange_rate` decimal(12,4) NOT NULL DEFAULT '1.0000',
  `source_amount_inr` decimal(12,2) DEFAULT NULL,
  `entity_id` bigint unsigned DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `prod_req_acct_advance_type_unique` (`advance_request_id`,`record_type`),
  UNIQUE KEY `prod_req_acct_claim_type_unique` (`reimbursement_claim_id`,`record_type`),
  KEY `prod_request_accounting_records_recorded_by_foreign` (`recorded_by`),
  KEY `prod_req_acct_date_index` (`record_date`),
  KEY `prod_request_accounting_records_entity_id_foreign` (`entity_id`),
  CONSTRAINT `prod_request_accounting_records_advance_request_id_foreign` FOREIGN KEY (`advance_request_id`) REFERENCES `prod_advance_requests` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `prod_request_accounting_records_entity_id_foreign` FOREIGN KEY (`entity_id`) REFERENCES `prod_entities` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `prod_request_accounting_records_recorded_by_foreign` FOREIGN KEY (`recorded_by`) REFERENCES `users` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `prod_request_accounting_records_reimbursement_claim_id_foreign` FOREIGN KEY (`reimbursement_claim_id`) REFERENCES `prod_reimbursement_claims` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `prod_request_documents`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prod_request_documents` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `advance_request_id` bigint unsigned DEFAULT NULL,
  `reimbursement_claim_id` bigint unsigned DEFAULT NULL,
  `uploaded_by` bigint unsigned NOT NULL,
  `original_name` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `storage_path` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `mime_type` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  `size_bytes` bigint unsigned NOT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `prod_request_documents_uploaded_by_foreign` (`uploaded_by`),
  KEY `prod_docs_advance_created_idx` (`advance_request_id`,`created_at`),
  KEY `prod_docs_claim_created_idx` (`reimbursement_claim_id`,`created_at`),
  CONSTRAINT `prod_request_documents_advance_request_id_foreign` FOREIGN KEY (`advance_request_id`) REFERENCES `prod_advance_requests` (`id`) ON DELETE CASCADE,
  CONSTRAINT `prod_request_documents_reimbursement_claim_id_foreign` FOREIGN KEY (`reimbursement_claim_id`) REFERENCES `prod_reimbursement_claims` (`id`) ON DELETE CASCADE,
  CONSTRAINT `prod_request_documents_uploaded_by_foreign` FOREIGN KEY (`uploaded_by`) REFERENCES `users` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `prod_request_history_events`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prod_request_history_events` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `advance_request_id` bigint unsigned DEFAULT NULL,
  `reimbursement_claim_id` bigint unsigned DEFAULT NULL,
  `actor_user_id` bigint unsigned NOT NULL,
  `action` varchar(30) COLLATE utf8mb4_unicode_ci NOT NULL,
  `details` text COLLATE utf8mb4_unicode_ci,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `prod_request_history_events_actor_user_id_foreign` (`actor_user_id`),
  KEY `prod_history_advance_created_idx` (`advance_request_id`,`created_at`),
  KEY `prod_history_claim_created_idx` (`reimbursement_claim_id`,`created_at`),
  CONSTRAINT `prod_request_history_events_actor_user_id_foreign` FOREIGN KEY (`actor_user_id`) REFERENCES `users` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `prod_request_history_events_advance_request_id_foreign` FOREIGN KEY (`advance_request_id`) REFERENCES `prod_advance_requests` (`id`) ON DELETE CASCADE,
  CONSTRAINT `prod_request_history_events_reimbursement_claim_id_foreign` FOREIGN KEY (`reimbursement_claim_id`) REFERENCES `prod_reimbursement_claims` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=5 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `prod_request_payment_records`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prod_request_payment_records` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `advance_request_id` bigint unsigned DEFAULT NULL,
  `reimbursement_claim_id` bigint unsigned DEFAULT NULL,
  `amount` decimal(12,2) NOT NULL,
  `paid_on` date NOT NULL,
  `reference` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `recorded_by` bigint unsigned NOT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  `bank_account_id` bigint unsigned DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `prod_request_payment_records_advance_request_id_unique` (`advance_request_id`),
  UNIQUE KEY `prod_request_payment_records_reimbursement_claim_id_unique` (`reimbursement_claim_id`),
  KEY `prod_request_payment_records_recorded_by_foreign` (`recorded_by`),
  KEY `prod_request_payment_records_bank_account_id_foreign` (`bank_account_id`),
  CONSTRAINT `prod_request_payment_records_advance_request_id_foreign` FOREIGN KEY (`advance_request_id`) REFERENCES `prod_advance_requests` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `prod_request_payment_records_bank_account_id_foreign` FOREIGN KEY (`bank_account_id`) REFERENCES `prod_bank_accounts` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `prod_request_payment_records_recorded_by_foreign` FOREIGN KEY (`recorded_by`) REFERENCES `users` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `prod_request_payment_records_reimbursement_claim_id_foreign` FOREIGN KEY (`reimbursement_claim_id`) REFERENCES `prod_reimbursement_claims` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `prod_request_review_assignments`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prod_request_review_assignments` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `advance_request_id` bigint unsigned DEFAULT NULL,
  `reimbursement_claim_id` bigint unsigned DEFAULT NULL,
  `reviewer_user_id` bigint unsigned NOT NULL,
  `assigned_by` bigint unsigned NOT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `prod_request_review_assignments_advance_request_id_unique` (`advance_request_id`),
  UNIQUE KEY `prod_request_review_assignments_reimbursement_claim_id_unique` (`reimbursement_claim_id`),
  KEY `prod_request_review_assignments_assigned_by_foreign` (`assigned_by`),
  KEY `prod_request_review_assignments_reviewer_user_id_index` (`reviewer_user_id`),
  CONSTRAINT `prod_request_review_assignments_advance_request_id_foreign` FOREIGN KEY (`advance_request_id`) REFERENCES `prod_advance_requests` (`id`) ON DELETE CASCADE,
  CONSTRAINT `prod_request_review_assignments_assigned_by_foreign` FOREIGN KEY (`assigned_by`) REFERENCES `users` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `prod_request_review_assignments_reimbursement_claim_id_foreign` FOREIGN KEY (`reimbursement_claim_id`) REFERENCES `prod_reimbursement_claims` (`id`) ON DELETE CASCADE,
  CONSTRAINT `prod_request_review_assignments_reviewer_user_id_foreign` FOREIGN KEY (`reviewer_user_id`) REFERENCES `users` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB AUTO_INCREMENT=4 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `prod_salary_payments`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prod_salary_payments` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `monthly_salary_id` bigint unsigned NOT NULL,
  `bank_account_id` bigint unsigned DEFAULT NULL,
  `status` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'pending',
  `paid_amount` decimal(12,2) DEFAULT NULL,
  `paid_on` date DEFAULT NULL,
  `reference` varchar(150) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `notes` text COLLATE utf8mb4_unicode_ci,
  `updated_by` bigint unsigned DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  `bank_id` bigint unsigned DEFAULT NULL,
  `ifsc_code` varchar(11) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `account_number` text COLLATE utf8mb4_unicode_ci,
  PRIMARY KEY (`id`),
  UNIQUE KEY `prod_salary_payments_monthly_salary_id_unique` (`monthly_salary_id`),
  KEY `prod_salary_payments_bank_account_id_foreign` (`bank_account_id`),
  KEY `prod_salary_payments_updated_by_foreign` (`updated_by`),
  KEY `prod_salary_payments_bank_id_foreign` (`bank_id`),
  CONSTRAINT `prod_salary_payments_bank_account_id_foreign` FOREIGN KEY (`bank_account_id`) REFERENCES `prod_bank_accounts` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `prod_salary_payments_bank_id_foreign` FOREIGN KEY (`bank_id`) REFERENCES `prod_banks` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `prod_salary_payments_monthly_salary_id_foreign` FOREIGN KEY (`monthly_salary_id`) REFERENCES `prod_monthly_salaries` (`id`) ON DELETE CASCADE,
  CONSTRAINT `prod_salary_payments_updated_by_foreign` FOREIGN KEY (`updated_by`) REFERENCES `users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB AUTO_INCREMENT=7 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `prod_staff_financial_snapshots`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prod_staff_financial_snapshots` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `employee_id` bigint unsigned NOT NULL,
  `generated_by` bigint unsigned NOT NULL,
  `advance_count` int unsigned NOT NULL,
  `advance_total` decimal(14,2) NOT NULL,
  `advance_paid` decimal(14,2) NOT NULL,
  `reimbursement_count` int unsigned NOT NULL,
  `reimbursement_total` decimal(14,2) NOT NULL,
  `reimbursement_paid` decimal(14,2) NOT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `prod_staff_financial_snapshots_generated_by_foreign` (`generated_by`),
  KEY `prod_staff_snapshot_employee_idx` (`employee_id`,`created_at`),
  CONSTRAINT `prod_staff_financial_snapshots_employee_id_foreign` FOREIGN KEY (`employee_id`) REFERENCES `users` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `prod_staff_financial_snapshots_generated_by_foreign` FOREIGN KEY (`generated_by`) REFERENCES `users` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `prod_statutory_holidays`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prod_statutory_holidays` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `name` varchar(150) COLLATE utf8mb4_unicode_ci NOT NULL,
  `holiday_date` date NOT NULL,
  `notes` text COLLATE utf8mb4_unicode_ci,
  `created_by` bigint unsigned DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `prod_statutory_holidays_name_holiday_date_unique` (`name`,`holiday_date`),
  KEY `prod_statutory_holidays_created_by_foreign` (`created_by`),
  KEY `prod_statutory_holidays_holiday_date_index` (`holiday_date`),
  CONSTRAINT `prod_statutory_holidays_created_by_foreign` FOREIGN KEY (`created_by`) REFERENCES `users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB AUTO_INCREMENT=4 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `prod_task_evaluation_scores`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prod_task_evaluation_scores` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `task_report_id` bigint unsigned NOT NULL,
  `employee_id` bigint unsigned NOT NULL,
  `quality_key` varchar(50) COLLATE utf8mb4_unicode_ci NOT NULL,
  `score` tinyint unsigned NOT NULL,
  `scored_by` bigint unsigned NOT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `prod_task_evaluation_unique` (`task_report_id`,`employee_id`,`quality_key`),
  KEY `prod_task_evaluation_scores_scored_by_foreign` (`scored_by`),
  KEY `prod_task_evaluation_scores_employee_id_foreign` (`employee_id`),
  CONSTRAINT `prod_task_evaluation_scores_employee_id_foreign` FOREIGN KEY (`employee_id`) REFERENCES `users` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `prod_task_evaluation_scores_scored_by_foreign` FOREIGN KEY (`scored_by`) REFERENCES `users` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `prod_task_evaluation_scores_task_report_id_foreign` FOREIGN KEY (`task_report_id`) REFERENCES `task_reports` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `prod_unpaid_leave_adjustments`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prod_unpaid_leave_adjustments` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `employee_id` bigint unsigned NOT NULL,
  `salary_month` date NOT NULL,
  `unpaid_days` decimal(6,2) NOT NULL,
  `notes` text COLLATE utf8mb4_unicode_ci,
  `applied_deduction` decimal(12,2) DEFAULT NULL,
  `monthly_salary_id` bigint unsigned DEFAULT NULL,
  `created_by` bigint unsigned DEFAULT NULL,
  `applied_by` bigint unsigned DEFAULT NULL,
  `applied_at` timestamp NULL DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `prod_unpaid_leave_employee_month_unique` (`employee_id`,`salary_month`),
  KEY `prod_unpaid_leave_adjustments_monthly_salary_id_foreign` (`monthly_salary_id`),
  KEY `prod_unpaid_leave_adjustments_created_by_foreign` (`created_by`),
  KEY `prod_unpaid_leave_adjustments_applied_by_foreign` (`applied_by`),
  CONSTRAINT `prod_unpaid_leave_adjustments_applied_by_foreign` FOREIGN KEY (`applied_by`) REFERENCES `users` (`id`) ON DELETE SET NULL,
  CONSTRAINT `prod_unpaid_leave_adjustments_created_by_foreign` FOREIGN KEY (`created_by`) REFERENCES `users` (`id`) ON DELETE SET NULL,
  CONSTRAINT `prod_unpaid_leave_adjustments_employee_id_foreign` FOREIGN KEY (`employee_id`) REFERENCES `users` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `prod_unpaid_leave_adjustments_monthly_salary_id_foreign` FOREIGN KEY (`monthly_salary_id`) REFERENCES `prod_monthly_salaries` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `prod_uto_entries`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prod_uto_entries` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `employee_id` bigint unsigned NOT NULL,
  `leave_date` date NOT NULL,
  `days` decimal(3,1) NOT NULL,
  `reason` varchar(150) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `notes` text COLLATE utf8mb4_unicode_ci,
  `recorded_by` bigint unsigned DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `prod_uto_entries_employee_id_leave_date_unique` (`employee_id`,`leave_date`),
  KEY `prod_uto_entries_recorded_by_foreign` (`recorded_by`),
  KEY `prod_uto_entries_leave_date_index` (`leave_date`),
  CONSTRAINT `prod_uto_entries_employee_id_foreign` FOREIGN KEY (`employee_id`) REFERENCES `users` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `prod_uto_entries_recorded_by_foreign` FOREIGN KEY (`recorded_by`) REFERENCES `users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40103 SET TIME_ZONE=@OLD_TIME_ZONE */;

/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40014 SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
/*!40111 SET SQL_NOTES=@OLD_SQL_NOTES */;

-- Dump completed on 2026-12-17 18:51:02

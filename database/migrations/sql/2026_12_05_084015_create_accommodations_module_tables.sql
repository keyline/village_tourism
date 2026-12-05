CREATE TABLE `accommodations` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  `category_id` BIGINT UNSIGNED NOT NULL,
  `accommodation_type_id` BIGINT UNSIGNED NOT NULL,
  `taluka_id` BIGINT UNSIGNED NOT NULL,
  `name` VARCHAR(150) NOT NULL,
  `status` VARCHAR(16) NOT NULL DEFAULT 'pending',
  `version` INT UNSIGNED NOT NULL DEFAULT 1,
  `created_by` BIGINT UNSIGNED NOT NULL,
  `reviewed_by` BIGINT UNSIGNED NULL,
  `reviewed_at` TIMESTAMP NULL,
  `deactivated_by` BIGINT UNSIGNED NULL,
  `deactivated_at` TIMESTAMP NULL,
  `created_at` TIMESTAMP NULL,
  `updated_at` TIMESTAMP NULL,
  INDEX `accommodations_category_id_foreign` (`category_id`),
  INDEX `accommodations_accommodation_type_id_foreign` (`accommodation_type_id`),
  INDEX `accommodations_taluka_id_foreign` (`taluka_id`),
  INDEX `accommodations_created_by_foreign` (`created_by`),
  INDEX `accommodations_reviewed_by_foreign` (`reviewed_by`),
  INDEX `accommodations_deactivated_by_foreign` (`deactivated_by`),
  INDEX `accommodations_status_id_index` (`status`, `id`),
  CONSTRAINT `accommodations_category_id_foreign` FOREIGN KEY (`category_id`) REFERENCES `categories` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `accommodations_accommodation_type_id_foreign` FOREIGN KEY (`accommodation_type_id`) REFERENCES `accommodation_types` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `accommodations_taluka_id_foreign` FOREIGN KEY (`taluka_id`) REFERENCES `talukas` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `accommodations_created_by_foreign` FOREIGN KEY (`created_by`) REFERENCES `users` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `accommodations_reviewed_by_foreign` FOREIGN KEY (`reviewed_by`) REFERENCES `users` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `accommodations_deactivated_by_foreign` FOREIGN KEY (`deactivated_by`) REFERENCES `users` (`id`) ON DELETE RESTRICT
) DEFAULT CHARACTER SET utf8mb4 COLLATE 'utf8mb4_unicode_ci';

CREATE TABLE `accommodation_contacts` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  `accommodation_id` BIGINT UNSIGNED NOT NULL,
  `number` VARCHAR(25) NOT NULL,
  UNIQUE KEY `accommodation_contacts_accommodation_id_number_unique` (`accommodation_id`, `number`),
  CONSTRAINT `accommodation_contacts_accommodation_id_foreign` FOREIGN KEY (`accommodation_id`) REFERENCES `accommodations` (`id`) ON DELETE CASCADE
) DEFAULT CHARACTER SET utf8mb4 COLLATE 'utf8mb4_unicode_ci';

CREATE TABLE `accommodation_reviews` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  `accommodation_id` BIGINT UNSIGNED NOT NULL,
  `version` INT UNSIGNED NOT NULL,
  `decision` VARCHAR(16) NOT NULL,
  `reviewed_by` BIGINT UNSIGNED NOT NULL,
  `created_at` TIMESTAMP NOT NULL,
  UNIQUE KEY `accommodation_reviews_accommodation_id_version_unique` (`accommodation_id`, `version`),
  INDEX `accommodation_reviews_reviewed_by_foreign` (`reviewed_by`),
  CONSTRAINT `accommodation_reviews_accommodation_id_foreign` FOREIGN KEY (`accommodation_id`) REFERENCES `accommodations` (`id`) ON DELETE CASCADE,
  CONSTRAINT `accommodation_reviews_reviewed_by_foreign` FOREIGN KEY (`reviewed_by`) REFERENCES `users` (`id`) ON DELETE RESTRICT
) DEFAULT CHARACTER SET utf8mb4 COLLATE 'utf8mb4_unicode_ci';

CREATE TABLE `accommodation_photos` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  `accommodation_id` BIGINT UNSIGNED NOT NULL,
  `path` VARCHAR(255) NOT NULL,
  `thumbnail_path` VARCHAR(255) NOT NULL,
  `mime_type` VARCHAR(30) NOT NULL,
  `description` VARCHAR(200) NULL,
  `created_at` TIMESTAMP NULL,
  `updated_at` TIMESTAMP NULL,
  INDEX `accommodation_photos_accommodation_id_foreign` (`accommodation_id`),
  CONSTRAINT `accommodation_photos_accommodation_id_foreign` FOREIGN KEY (`accommodation_id`) REFERENCES `accommodations` (`id`) ON DELETE CASCADE
) DEFAULT CHARACTER SET utf8mb4 COLLATE 'utf8mb4_unicode_ci';

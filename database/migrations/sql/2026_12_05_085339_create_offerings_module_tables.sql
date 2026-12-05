CREATE TABLE `offerings` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  `category_id` BIGINT UNSIGNED NOT NULL,
  `offering_type_id` BIGINT UNSIGNED NOT NULL,
  `name` VARCHAR(150) NOT NULL,
  `description` TEXT NOT NULL,
  `location_text` VARCHAR(255) NOT NULL,
  `link` VARCHAR(2048) NULL,
  `status` VARCHAR(16) NOT NULL DEFAULT 'pending',
  `version` INT UNSIGNED NOT NULL DEFAULT 1,
  `created_by` BIGINT UNSIGNED NOT NULL,
  `reviewed_by` BIGINT UNSIGNED NULL,
  `reviewed_at` TIMESTAMP NULL,
  `deactivated_by` BIGINT UNSIGNED NULL,
  `deactivated_at` TIMESTAMP NULL,
  `created_at` TIMESTAMP NULL,
  `updated_at` TIMESTAMP NULL,
  INDEX `offerings_category_id_foreign` (`category_id`),
  INDEX `offerings_offering_type_id_foreign` (`offering_type_id`),
  INDEX `offerings_created_by_foreign` (`created_by`),
  INDEX `offerings_reviewed_by_foreign` (`reviewed_by`),
  INDEX `offerings_deactivated_by_foreign` (`deactivated_by`),
  INDEX `offerings_status_id_index` (`status`, `id`),
  CONSTRAINT `offerings_category_id_foreign` FOREIGN KEY (`category_id`) REFERENCES `categories` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `offerings_offering_type_id_foreign` FOREIGN KEY (`offering_type_id`) REFERENCES `offering_types` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `offerings_created_by_foreign` FOREIGN KEY (`created_by`) REFERENCES `users` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `offerings_reviewed_by_foreign` FOREIGN KEY (`reviewed_by`) REFERENCES `users` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `offerings_deactivated_by_foreign` FOREIGN KEY (`deactivated_by`) REFERENCES `users` (`id`) ON DELETE RESTRICT
) DEFAULT CHARACTER SET utf8mb4 COLLATE 'utf8mb4_unicode_ci';

CREATE TABLE `offering_village` (
  `offering_id` BIGINT UNSIGNED NOT NULL,
  `village_id` BIGINT UNSIGNED NOT NULL,
  PRIMARY KEY (`offering_id`, `village_id`),
  INDEX `offering_village_village_id_foreign` (`village_id`),
  CONSTRAINT `offering_village_offering_id_foreign` FOREIGN KEY (`offering_id`) REFERENCES `offerings` (`id`) ON DELETE CASCADE,
  CONSTRAINT `offering_village_village_id_foreign` FOREIGN KEY (`village_id`) REFERENCES `villages` (`id`) ON DELETE RESTRICT
) DEFAULT CHARACTER SET utf8mb4 COLLATE 'utf8mb4_unicode_ci';

CREATE TABLE `offering_reviews` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  `offering_id` BIGINT UNSIGNED NOT NULL,
  `version` INT UNSIGNED NOT NULL,
  `decision` VARCHAR(16) NOT NULL,
  `reviewed_by` BIGINT UNSIGNED NOT NULL,
  `created_at` TIMESTAMP NOT NULL,
  UNIQUE KEY `offering_reviews_offering_id_version_unique` (`offering_id`, `version`),
  INDEX `offering_reviews_reviewed_by_foreign` (`reviewed_by`),
  CONSTRAINT `offering_reviews_offering_id_foreign` FOREIGN KEY (`offering_id`) REFERENCES `offerings` (`id`) ON DELETE CASCADE,
  CONSTRAINT `offering_reviews_reviewed_by_foreign` FOREIGN KEY (`reviewed_by`) REFERENCES `users` (`id`) ON DELETE RESTRICT
) DEFAULT CHARACTER SET utf8mb4 COLLATE 'utf8mb4_unicode_ci';

CREATE TABLE `offering_photos` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  `offering_id` BIGINT UNSIGNED NOT NULL,
  `path` VARCHAR(255) NOT NULL,
  `thumbnail_path` VARCHAR(255) NOT NULL,
  `mime_type` VARCHAR(30) NOT NULL,
  `description` VARCHAR(200) NULL,
  `created_at` TIMESTAMP NULL,
  `updated_at` TIMESTAMP NULL,
  INDEX `offering_photos_offering_id_foreign` (`offering_id`),
  CONSTRAINT `offering_photos_offering_id_foreign` FOREIGN KEY (`offering_id`) REFERENCES `offerings` (`id`) ON DELETE CASCADE
) DEFAULT CHARACTER SET utf8mb4 COLLATE 'utf8mb4_unicode_ci';

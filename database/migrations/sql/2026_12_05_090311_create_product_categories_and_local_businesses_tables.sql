CREATE TABLE `product_categories` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  `name` VARCHAR(100) NOT NULL,
  `status` VARCHAR(16) NOT NULL DEFAULT 'active',
  `disabled_at` TIMESTAMP NULL,
  `disabled_by` BIGINT UNSIGNED NULL,
  UNIQUE KEY `product_categories_name_unique` (`name`),
  INDEX `product_categories_disabled_by_foreign` (`disabled_by`),
  CONSTRAINT `product_categories_disabled_by_foreign` FOREIGN KEY (`disabled_by`) REFERENCES `users` (`id`) ON DELETE SET NULL
) DEFAULT CHARACTER SET utf8mb4 COLLATE 'utf8mb4_unicode_ci';

INSERT INTO `product_categories` (`name`) VALUES ('Baskets'), ('Trays'), ('Wall plates');
INSERT INTO `offering_types` (`name`) VALUES ('Sabai Craft') ON DUPLICATE KEY UPDATE `name` = VALUES(`name`);

CREATE TABLE `local_businesses` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  `category_id` BIGINT UNSIGNED NOT NULL,
  `offering_type_id` BIGINT UNSIGNED NOT NULL,
  `name` VARCHAR(150) NOT NULL,
  `contact_person` VARCHAR(150) NOT NULL,
  `contact_number` VARCHAR(30) NOT NULL,
  `website` VARCHAR(2048) NULL,
  `description` TEXT NOT NULL,
  `status` VARCHAR(16) NOT NULL DEFAULT 'pending',
  `version` INT UNSIGNED NOT NULL DEFAULT 1,
  `created_by` BIGINT UNSIGNED NOT NULL,
  `reviewed_by` BIGINT UNSIGNED NULL,
  `reviewed_at` TIMESTAMP NULL,
  `deactivated_by` BIGINT UNSIGNED NULL,
  `deactivated_at` TIMESTAMP NULL,
  `created_at` TIMESTAMP NULL,
  `updated_at` TIMESTAMP NULL,
  INDEX `local_businesses_category_id_foreign` (`category_id`),
  INDEX `local_businesses_offering_type_id_foreign` (`offering_type_id`),
  INDEX `local_businesses_created_by_foreign` (`created_by`),
  INDEX `local_businesses_reviewed_by_foreign` (`reviewed_by`),
  INDEX `local_businesses_deactivated_by_foreign` (`deactivated_by`),
  INDEX `local_businesses_status_id_index` (`status`, `id`),
  CONSTRAINT `local_businesses_category_id_foreign` FOREIGN KEY (`category_id`) REFERENCES `categories` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `local_businesses_offering_type_id_foreign` FOREIGN KEY (`offering_type_id`) REFERENCES `offering_types` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `local_businesses_created_by_foreign` FOREIGN KEY (`created_by`) REFERENCES `users` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `local_businesses_reviewed_by_foreign` FOREIGN KEY (`reviewed_by`) REFERENCES `users` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `local_businesses_deactivated_by_foreign` FOREIGN KEY (`deactivated_by`) REFERENCES `users` (`id`) ON DELETE RESTRICT
) DEFAULT CHARACTER SET utf8mb4 COLLATE 'utf8mb4_unicode_ci';

CREATE TABLE `local_business_product_category` (
  `local_business_id` BIGINT UNSIGNED NOT NULL,
  `product_category_id` BIGINT UNSIGNED NOT NULL,
  PRIMARY KEY (`local_business_id`, `product_category_id`),
  INDEX `local_business_product_category_product_category_id_foreign` (`product_category_id`),
  CONSTRAINT `local_business_product_category_local_business_id_foreign` FOREIGN KEY (`local_business_id`) REFERENCES `local_businesses` (`id`) ON DELETE CASCADE,
  CONSTRAINT `local_business_product_category_product_category_id_foreign` FOREIGN KEY (`product_category_id`) REFERENCES `product_categories` (`id`) ON DELETE RESTRICT
) DEFAULT CHARACTER SET utf8mb4 COLLATE 'utf8mb4_unicode_ci';

CREATE TABLE `local_business_village` (
  `local_business_id` BIGINT UNSIGNED NOT NULL,
  `village_id` BIGINT UNSIGNED NOT NULL,
  PRIMARY KEY (`local_business_id`, `village_id`),
  INDEX `local_business_village_village_id_foreign` (`village_id`),
  CONSTRAINT `local_business_village_local_business_id_foreign` FOREIGN KEY (`local_business_id`) REFERENCES `local_businesses` (`id`) ON DELETE CASCADE,
  CONSTRAINT `local_business_village_village_id_foreign` FOREIGN KEY (`village_id`) REFERENCES `villages` (`id`) ON DELETE RESTRICT
) DEFAULT CHARACTER SET utf8mb4 COLLATE 'utf8mb4_unicode_ci';

CREATE TABLE `local_business_reviews` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  `local_business_id` BIGINT UNSIGNED NOT NULL,
  `version` INT UNSIGNED NOT NULL,
  `decision` VARCHAR(16) NOT NULL,
  `reviewed_by` BIGINT UNSIGNED NOT NULL,
  `created_at` TIMESTAMP NOT NULL,
  UNIQUE KEY `local_business_reviews_local_business_id_version_unique` (`local_business_id`, `version`),
  INDEX `local_business_reviews_reviewed_by_foreign` (`reviewed_by`),
  CONSTRAINT `local_business_reviews_local_business_id_foreign` FOREIGN KEY (`local_business_id`) REFERENCES `local_businesses` (`id`) ON DELETE CASCADE,
  CONSTRAINT `local_business_reviews_reviewed_by_foreign` FOREIGN KEY (`reviewed_by`) REFERENCES `users` (`id`) ON DELETE RESTRICT
) DEFAULT CHARACTER SET utf8mb4 COLLATE 'utf8mb4_unicode_ci';

CREATE TABLE `local_business_photos` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  `local_business_id` BIGINT UNSIGNED NOT NULL,
  `path` VARCHAR(255) NOT NULL,
  `thumbnail_path` VARCHAR(255) NOT NULL,
  `mime_type` VARCHAR(30) NOT NULL,
  `description` VARCHAR(200) NULL,
  `created_at` TIMESTAMP NULL,
  `updated_at` TIMESTAMP NULL,
  INDEX `local_business_photos_local_business_id_foreign` (`local_business_id`),
  CONSTRAINT `local_business_photos_local_business_id_foreign` FOREIGN KEY (`local_business_id`) REFERENCES `local_businesses` (`id`) ON DELETE CASCADE
) DEFAULT CHARACTER SET utf8mb4 COLLATE 'utf8mb4_unicode_ci';

CREATE TABLE `tourist_profiles` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  `user_id` BIGINT UNSIGNED NOT NULL,
  `phone` VARCHAR(30) NOT NULL,
  `address` TEXT NOT NULL,
  `status` VARCHAR(16) NOT NULL DEFAULT 'pending',
  `version` INT UNSIGNED NOT NULL DEFAULT 1,
  `created_by` BIGINT UNSIGNED NOT NULL,
  `reviewed_by` BIGINT UNSIGNED NULL,
  `reviewed_at` TIMESTAMP NULL,
  `deactivated_by` BIGINT UNSIGNED NULL,
  `deactivated_at` TIMESTAMP NULL,
  `created_at` TIMESTAMP NULL,
  `updated_at` TIMESTAMP NULL,
  UNIQUE KEY `tourist_profiles_user_id_unique` (`user_id`),
  INDEX `tourist_profiles_created_by_foreign` (`created_by`),
  INDEX `tourist_profiles_reviewed_by_foreign` (`reviewed_by`),
  INDEX `tourist_profiles_deactivated_by_foreign` (`deactivated_by`),
  INDEX `tourist_profiles_status_id_index` (`status`, `id`),
  CONSTRAINT `tourist_profiles_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `tourist_profiles_created_by_foreign` FOREIGN KEY (`created_by`) REFERENCES `users` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `tourist_profiles_reviewed_by_foreign` FOREIGN KEY (`reviewed_by`) REFERENCES `users` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `tourist_profiles_deactivated_by_foreign` FOREIGN KEY (`deactivated_by`) REFERENCES `users` (`id`) ON DELETE RESTRICT
) DEFAULT CHARACTER SET utf8mb4 COLLATE 'utf8mb4_unicode_ci';

CREATE TABLE `tourist_reviews` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  `tourist_profile_id` BIGINT UNSIGNED NOT NULL,
  `version` INT UNSIGNED NOT NULL,
  `decision` VARCHAR(16) NOT NULL,
  `reviewed_by` BIGINT UNSIGNED NOT NULL,
  `created_at` TIMESTAMP NOT NULL,
  UNIQUE KEY `tourist_reviews_tourist_profile_id_version_unique` (`tourist_profile_id`, `version`),
  INDEX `tourist_reviews_reviewed_by_foreign` (`reviewed_by`),
  CONSTRAINT `tourist_reviews_tourist_profile_id_foreign` FOREIGN KEY (`tourist_profile_id`) REFERENCES `tourist_profiles` (`id`) ON DELETE CASCADE,
  CONSTRAINT `tourist_reviews_reviewed_by_foreign` FOREIGN KEY (`reviewed_by`) REFERENCES `users` (`id`) ON DELETE RESTRICT
) DEFAULT CHARACTER SET utf8mb4 COLLATE 'utf8mb4_unicode_ci';

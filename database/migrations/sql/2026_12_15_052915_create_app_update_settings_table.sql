-- Apply after all preceding migrations. Use this SQL OR the matching Laravel migration, never both.
CREATE TABLE `app_update_settings` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  `android_minimum_version` VARCHAR(17) NULL,
  `ios_minimum_version` VARCHAR(17) NULL,
  `android_store_url` VARCHAR(2048) NULL,
  `ios_store_url` VARCHAR(2048) NULL,
  `revision` INT UNSIGNED NOT NULL DEFAULT 0,
  `updated_by` BIGINT UNSIGNED NULL,
  `created_at` TIMESTAMP NULL,
  `updated_at` TIMESTAMP NULL,
  CONSTRAINT `app_update_settings_updated_by_foreign` FOREIGN KEY (`updated_by`) REFERENCES `users` (`id`) ON DELETE SET NULL
) DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

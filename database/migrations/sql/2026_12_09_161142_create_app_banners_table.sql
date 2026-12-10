-- Apply after the users table exists.
-- Use this SQL OR the matching Laravel migration, never both.
-- Optional initial banners: php artisan db:seed --class=AppBannerSeeder
-- The seeder copies the bundled images into private storage and never overwrites existing banners.
CREATE TABLE `app_banners` (
    `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    `eyebrow` VARCHAR(40) NULL,
    `title` VARCHAR(80) NOT NULL,
    `tagline` VARCHAR(140) NULL,
    `button_text` VARCHAR(40) NOT NULL,
    `destination` VARCHAR(32) NOT NULL,
    `image_path` VARCHAR(255) NOT NULL,
    `status` VARCHAR(16) NOT NULL DEFAULT 'active',
    `sort_order` SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    `version` INT UNSIGNED NOT NULL DEFAULT 1,
    `created_by` BIGINT UNSIGNED NULL,
    `updated_by` BIGINT UNSIGNED NULL,
    `created_at` TIMESTAMP NULL,
    `updated_at` TIMESTAMP NULL,
    PRIMARY KEY (`id`),
    KEY `app_banners_status_sort_order_id_index` (`status`, `sort_order`, `id`),
    KEY `app_banners_created_by_foreign` (`created_by`),
    KEY `app_banners_updated_by_foreign` (`updated_by`),
    CONSTRAINT `app_banners_created_by_foreign` FOREIGN KEY (`created_by`) REFERENCES `users` (`id`) ON DELETE SET NULL,
    CONSTRAINT `app_banners_updated_by_foreign` FOREIGN KEY (`updated_by`) REFERENCES `users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

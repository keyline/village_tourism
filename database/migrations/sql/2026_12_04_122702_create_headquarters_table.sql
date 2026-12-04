CREATE TABLE `headquarters` (
    `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    `name` VARCHAR(150) NOT NULL,
    `status` VARCHAR(255) NOT NULL DEFAULT 'active',
    `disabled_at` TIMESTAMP NULL DEFAULT NULL,
    `disabled_by` BIGINT UNSIGNED NULL DEFAULT NULL,
    `created_at` TIMESTAMP NULL DEFAULT NULL,
    `updated_at` TIMESTAMP NULL DEFAULT NULL,
    PRIMARY KEY (`id`),
    UNIQUE KEY `headquarters_name_unique` (`name`),
    KEY `headquarters_status_index` (`status`),
    KEY `headquarters_disabled_by_foreign` (`disabled_by`),
    CONSTRAINT `headquarters_disabled_by_foreign` FOREIGN KEY (`disabled_by`) REFERENCES `users` (`id`) ON DELETE SET NULL
) DEFAULT CHARACTER SET utf8mb4 COLLATE 'utf8mb4_unicode_ci';

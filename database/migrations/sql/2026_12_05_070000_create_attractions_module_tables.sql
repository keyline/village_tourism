CREATE TABLE `attractions` (
    `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `name` VARCHAR(150) NOT NULL,
    `short_description` VARCHAR(500) NOT NULL,
    `description` TEXT NOT NULL,
    `types` JSON NOT NULL,
    `status` VARCHAR(16) NOT NULL DEFAULT 'pending',
    `version` INT UNSIGNED NOT NULL DEFAULT 1,
    `created_by` BIGINT UNSIGNED NOT NULL,
    `reviewed_by` BIGINT UNSIGNED NULL,
    `reviewed_at` TIMESTAMP NULL,
    `deactivated_by` BIGINT UNSIGNED NULL,
    `deactivated_at` TIMESTAMP NULL,
    `created_at` TIMESTAMP NULL,
    `updated_at` TIMESTAMP NULL,
    KEY `attractions_created_by_foreign` (`created_by`),
    KEY `attractions_reviewed_by_foreign` (`reviewed_by`),
    KEY `attractions_deactivated_by_foreign` (`deactivated_by`),
    KEY `attractions_status_id_index` (`status`, `id`),
    CONSTRAINT `attractions_created_by_foreign` FOREIGN KEY (`created_by`) REFERENCES `users` (`id`) ON DELETE RESTRICT,
    CONSTRAINT `attractions_reviewed_by_foreign` FOREIGN KEY (`reviewed_by`) REFERENCES `users` (`id`) ON DELETE RESTRICT,
    CONSTRAINT `attractions_deactivated_by_foreign` FOREIGN KEY (`deactivated_by`) REFERENCES `users` (`id`) ON DELETE RESTRICT
) DEFAULT CHARACTER SET utf8mb4 COLLATE 'utf8mb4_unicode_ci';

CREATE TABLE `attraction_village` (
    `attraction_id` BIGINT UNSIGNED NOT NULL,
    `village_id` BIGINT UNSIGNED NOT NULL,
    PRIMARY KEY (`attraction_id`, `village_id`),
    KEY `attraction_village_village_id_foreign` (`village_id`),
    CONSTRAINT `attraction_village_attraction_id_foreign` FOREIGN KEY (`attraction_id`) REFERENCES `attractions` (`id`) ON DELETE CASCADE,
    CONSTRAINT `attraction_village_village_id_foreign` FOREIGN KEY (`village_id`) REFERENCES `villages` (`id`) ON DELETE RESTRICT
) DEFAULT CHARACTER SET utf8mb4 COLLATE 'utf8mb4_unicode_ci';

CREATE TABLE `attraction_reviews` (
    `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `attraction_id` BIGINT UNSIGNED NOT NULL,
    `version` INT UNSIGNED NOT NULL,
    `decision` VARCHAR(16) NOT NULL,
    `reviewed_by` BIGINT UNSIGNED NOT NULL,
    `created_at` TIMESTAMP NOT NULL,
    UNIQUE KEY `attraction_reviews_attraction_id_version_unique` (`attraction_id`, `version`),
    KEY `attraction_reviews_reviewed_by_foreign` (`reviewed_by`),
    CONSTRAINT `attraction_reviews_attraction_id_foreign` FOREIGN KEY (`attraction_id`) REFERENCES `attractions` (`id`) ON DELETE CASCADE,
    CONSTRAINT `attraction_reviews_reviewed_by_foreign` FOREIGN KEY (`reviewed_by`) REFERENCES `users` (`id`) ON DELETE RESTRICT
) DEFAULT CHARACTER SET utf8mb4 COLLATE 'utf8mb4_unicode_ci';

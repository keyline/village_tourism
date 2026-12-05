CREATE TABLE `tours` (
    `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `category_id` BIGINT UNSIGNED NOT NULL,
    `name` VARCHAR(150) NOT NULL,
    `short_description` VARCHAR(500) NOT NULL,
    `description` TEXT NOT NULL,
    `types` JSON NOT NULL,
    `latitude` DECIMAL(10,7) NULL,
    `longitude` DECIMAL(10,7) NULL,
    `status` VARCHAR(16) NOT NULL DEFAULT 'pending',
    `version` INT UNSIGNED NOT NULL DEFAULT 1,
    `created_by` BIGINT UNSIGNED NOT NULL,
    `reviewed_by` BIGINT UNSIGNED NULL,
    `reviewed_at` TIMESTAMP NULL,
    `deactivated_by` BIGINT UNSIGNED NULL,
    `deactivated_at` TIMESTAMP NULL,
    `created_at` TIMESTAMP NULL,
    `updated_at` TIMESTAMP NULL,
    KEY `tours_category_id_foreign` (`category_id`),
    KEY `tours_created_by_foreign` (`created_by`),
    KEY `tours_reviewed_by_foreign` (`reviewed_by`),
    KEY `tours_deactivated_by_foreign` (`deactivated_by`),
    KEY `tours_status_id_index` (`status`, `id`),
    CONSTRAINT `tours_category_id_foreign` FOREIGN KEY (`category_id`) REFERENCES `categories` (`id`) ON DELETE RESTRICT,
    CONSTRAINT `tours_created_by_foreign` FOREIGN KEY (`created_by`) REFERENCES `users` (`id`) ON DELETE RESTRICT,
    CONSTRAINT `tours_reviewed_by_foreign` FOREIGN KEY (`reviewed_by`) REFERENCES `users` (`id`) ON DELETE RESTRICT,
    CONSTRAINT `tours_deactivated_by_foreign` FOREIGN KEY (`deactivated_by`) REFERENCES `users` (`id`) ON DELETE RESTRICT
) DEFAULT CHARACTER SET utf8mb4 COLLATE 'utf8mb4_unicode_ci';

CREATE TABLE `tour_village` (
    `tour_id` BIGINT UNSIGNED NOT NULL,
    `village_id` BIGINT UNSIGNED NOT NULL,
    PRIMARY KEY (`tour_id`, `village_id`),
    KEY `tour_village_village_id_foreign` (`village_id`),
    CONSTRAINT `tour_village_tour_id_foreign` FOREIGN KEY (`tour_id`) REFERENCES `tours` (`id`) ON DELETE CASCADE,
    CONSTRAINT `tour_village_village_id_foreign` FOREIGN KEY (`village_id`) REFERENCES `villages` (`id`) ON DELETE RESTRICT
) DEFAULT CHARACTER SET utf8mb4 COLLATE 'utf8mb4_unicode_ci';

CREATE TABLE `community_tour` (
    `tour_id` BIGINT UNSIGNED NOT NULL,
    `community_id` BIGINT UNSIGNED NOT NULL,
    PRIMARY KEY (`tour_id`, `community_id`),
    KEY `community_tour_community_id_foreign` (`community_id`),
    CONSTRAINT `community_tour_tour_id_foreign` FOREIGN KEY (`tour_id`) REFERENCES `tours` (`id`) ON DELETE CASCADE,
    CONSTRAINT `community_tour_community_id_foreign` FOREIGN KEY (`community_id`) REFERENCES `communities` (`id`) ON DELETE RESTRICT
) DEFAULT CHARACTER SET utf8mb4 COLLATE 'utf8mb4_unicode_ci';

CREATE TABLE `tour_reviews` (
    `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `tour_id` BIGINT UNSIGNED NOT NULL,
    `version` INT UNSIGNED NOT NULL,
    `decision` VARCHAR(16) NOT NULL,
    `reviewed_by` BIGINT UNSIGNED NOT NULL,
    `created_at` TIMESTAMP NOT NULL,
    UNIQUE KEY `tour_reviews_tour_id_version_unique` (`tour_id`, `version`),
    KEY `tour_reviews_reviewed_by_foreign` (`reviewed_by`),
    CONSTRAINT `tour_reviews_tour_id_foreign` FOREIGN KEY (`tour_id`) REFERENCES `tours` (`id`) ON DELETE CASCADE,
    CONSTRAINT `tour_reviews_reviewed_by_foreign` FOREIGN KEY (`reviewed_by`) REFERENCES `users` (`id`) ON DELETE RESTRICT
) DEFAULT CHARACTER SET utf8mb4 COLLATE 'utf8mb4_unicode_ci';

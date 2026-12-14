-- Apply this file OR the matching Laravel migration, never both.
-- Execution order: enquiries first, then enquiry_villager_profile.
CREATE TABLE `enquiries` (
    `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `tourist_profile_id` BIGINT UNSIGNED NOT NULL,
    `request_key` VARCHAR(32) NOT NULL,
    `module` VARCHAR(32) NOT NULL,
    `content_id` BIGINT UNSIGNED NOT NULL,
    `listing_name` VARCHAR(150) NOT NULL,
    `listing_location` VARCHAR(500) NOT NULL,
    `name` VARCHAR(80) NOT NULL,
    `email` VARCHAR(254) NOT NULL,
    `phone` VARCHAR(30) NULL,
    `message` TEXT NOT NULL,
    `status` VARCHAR(16) NOT NULL DEFAULT 'pending',
    `created_at` TIMESTAMP NULL,
    `updated_at` TIMESTAMP NULL,
    UNIQUE KEY `enquiries_tourist_profile_id_request_key_unique` (`tourist_profile_id`, `request_key`),
    KEY `enquiries_tourist_profile_id_id_index` (`tourist_profile_id`, `id`),
    CONSTRAINT `enquiries_tourist_profile_id_foreign` FOREIGN KEY (`tourist_profile_id`) REFERENCES `tourist_profiles` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `enquiry_villager_profile` (
    `enquiry_id` BIGINT UNSIGNED NOT NULL,
    `villager_profile_id` BIGINT UNSIGNED NOT NULL,
    PRIMARY KEY (`enquiry_id`, `villager_profile_id`),
    KEY `enquiry_villager_profile_villager_profile_id_enquiry_id_index` (`villager_profile_id`, `enquiry_id`),
    CONSTRAINT `enquiry_villager_profile_enquiry_id_foreign` FOREIGN KEY (`enquiry_id`) REFERENCES `enquiries` (`id`) ON DELETE CASCADE,
    CONSTRAINT `enquiry_villager_profile_villager_profile_id_foreign` FOREIGN KEY (`villager_profile_id`) REFERENCES `villager_profiles` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

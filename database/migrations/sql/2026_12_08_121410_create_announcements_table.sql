CREATE TABLE `announcements` (
    `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    `title` VARCHAR(150) NOT NULL,
    `message` TEXT NOT NULL,
    `priority` VARCHAR(16) NOT NULL,
    `target_audience` VARCHAR(32) NOT NULL,
    `sending_type` VARCHAR(16) NOT NULL,
    `state_id` BIGINT UNSIGNED NULL,
    `district_id` BIGINT UNSIGNED NULL,
    `event_id` BIGINT UNSIGNED NULL,
    `starts_at` TIMESTAMP NOT NULL,
    `ends_at` TIMESTAMP NULL,
    `expires_at` TIMESTAMP NOT NULL,
    `created_by` BIGINT UNSIGNED NOT NULL,
    `created_at` TIMESTAMP NULL,
    `updated_at` TIMESTAMP NULL,
    PRIMARY KEY (`id`),
    KEY `announcements_starts_at_expires_at_index` (`starts_at`, `expires_at`),
    KEY `announcements_state_id_foreign` (`state_id`),
    KEY `announcements_district_id_foreign` (`district_id`),
    KEY `announcements_event_id_foreign` (`event_id`),
    KEY `announcements_created_by_foreign` (`created_by`),
    CONSTRAINT `announcements_state_id_foreign` FOREIGN KEY (`state_id`) REFERENCES `states` (`id`) ON DELETE RESTRICT,
    CONSTRAINT `announcements_district_id_foreign` FOREIGN KEY (`district_id`) REFERENCES `districts` (`id`) ON DELETE RESTRICT,
    CONSTRAINT `announcements_event_id_foreign` FOREIGN KEY (`event_id`) REFERENCES `events` (`id`) ON DELETE SET NULL,
    CONSTRAINT `announcements_created_by_foreign` FOREIGN KEY (`created_by`) REFERENCES `users` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `announcement_village` (
    `announcement_id` BIGINT UNSIGNED NOT NULL,
    `village_id` BIGINT UNSIGNED NOT NULL,
    PRIMARY KEY (`announcement_id`, `village_id`),
    KEY `announcement_village_village_id_foreign` (`village_id`),
    CONSTRAINT `announcement_village_announcement_id_foreign` FOREIGN KEY (`announcement_id`) REFERENCES `announcements` (`id`) ON DELETE CASCADE,
    CONSTRAINT `announcement_village_village_id_foreign` FOREIGN KEY (`village_id`) REFERENCES `villages` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `announcement_villager_profile` (
    `announcement_id` BIGINT UNSIGNED NOT NULL,
    `villager_profile_id` BIGINT UNSIGNED NOT NULL,
    PRIMARY KEY (`announcement_id`, `villager_profile_id`),
    KEY `announcement_villager_profile_villager_profile_id_foreign` (`villager_profile_id`),
    CONSTRAINT `announcement_villager_profile_announcement_id_foreign` FOREIGN KEY (`announcement_id`) REFERENCES `announcements` (`id`) ON DELETE CASCADE,
    CONSTRAINT `announcement_villager_profile_villager_profile_id_foreign` FOREIGN KEY (`villager_profile_id`) REFERENCES `villager_profiles` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Requires existing users, tourist_profiles, events and villager_profiles tables.
-- Use this script OR the matching Laravel migration, never both.
-- Execution order: event_registrations first, then event_registration_hosts.
CREATE TABLE `event_registrations` (
    `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    `tourist_profile_id` BIGINT UNSIGNED NOT NULL,
    `event_id` BIGINT UNSIGNED NOT NULL,
    `event_name` VARCHAR(150) NOT NULL,
    `event_location` VARCHAR(500) NOT NULL,
    `event_from_date` DATE NOT NULL,
    `event_to_date` DATE NOT NULL,
    `name` VARCHAR(80) NOT NULL,
    `email` VARCHAR(254) NOT NULL,
    `phone` VARCHAR(30) NULL,
    `created_at` TIMESTAMP NULL,
    `updated_at` TIMESTAMP NULL,
    UNIQUE KEY `event_registrations_tourist_profile_id_event_id_unique` (`tourist_profile_id`, `event_id`),
    KEY `event_registrations_tourist_profile_id_id_index` (`tourist_profile_id`, `id`),
    KEY `event_registrations_event_id_id_index` (`event_id`, `id`),
    CONSTRAINT `event_registrations_tourist_profile_id_foreign` FOREIGN KEY (`tourist_profile_id`) REFERENCES `tourist_profiles` (`id`) ON DELETE RESTRICT,
    CONSTRAINT `event_registrations_event_id_foreign` FOREIGN KEY (`event_id`) REFERENCES `events` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `event_registration_hosts` (
    `event_registration_id` BIGINT UNSIGNED NOT NULL,
    `villager_profile_id` BIGINT UNSIGNED NOT NULL,
    PRIMARY KEY (`event_registration_id`, `villager_profile_id`),
    KEY `event_registration_hosts_lookup` (`villager_profile_id`, `event_registration_id`),
    CONSTRAINT `event_registration_hosts_event_registration_id_foreign` FOREIGN KEY (`event_registration_id`) REFERENCES `event_registrations` (`id`) ON DELETE CASCADE,
    CONSTRAINT `event_registration_hosts_villager_profile_id_foreign` FOREIGN KEY (`villager_profile_id`) REFERENCES `villager_profiles` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

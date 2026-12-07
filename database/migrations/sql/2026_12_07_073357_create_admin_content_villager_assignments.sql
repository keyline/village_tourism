CREATE TABLE `tour_villager_profile` (
    `tour_id` BIGINT UNSIGNED NOT NULL,
    `villager_profile_id` BIGINT UNSIGNED NOT NULL,
    PRIMARY KEY (`tour_id`, `villager_profile_id`),
    KEY `tour_villager_profile_villager_profile_id_foreign` (`villager_profile_id`),
    CONSTRAINT `tour_villager_profile_tour_id_foreign` FOREIGN KEY (`tour_id`) REFERENCES `tours` (`id`) ON DELETE CASCADE,
    CONSTRAINT `tour_villager_profile_villager_profile_id_foreign` FOREIGN KEY (`villager_profile_id`) REFERENCES `villager_profiles` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `attraction_villager_profile` (
    `attraction_id` BIGINT UNSIGNED NOT NULL,
    `villager_profile_id` BIGINT UNSIGNED NOT NULL,
    PRIMARY KEY (`attraction_id`, `villager_profile_id`),
    KEY `attraction_villager_profile_villager_profile_id_foreign` (`villager_profile_id`),
    CONSTRAINT `attraction_villager_profile_attraction_id_foreign` FOREIGN KEY (`attraction_id`) REFERENCES `attractions` (`id`) ON DELETE CASCADE,
    CONSTRAINT `attraction_villager_profile_villager_profile_id_foreign` FOREIGN KEY (`villager_profile_id`) REFERENCES `villager_profiles` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `event_villager_profile` (
    `event_id` BIGINT UNSIGNED NOT NULL,
    `villager_profile_id` BIGINT UNSIGNED NOT NULL,
    PRIMARY KEY (`event_id`, `villager_profile_id`),
    KEY `event_villager_profile_villager_profile_id_foreign` (`villager_profile_id`),
    CONSTRAINT `event_villager_profile_event_id_foreign` FOREIGN KEY (`event_id`) REFERENCES `events` (`id`) ON DELETE CASCADE,
    CONSTRAINT `event_villager_profile_villager_profile_id_foreign` FOREIGN KEY (`villager_profile_id`) REFERENCES `villager_profiles` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `accommodation_villager_profile` (
    `accommodation_id` BIGINT UNSIGNED NOT NULL,
    `villager_profile_id` BIGINT UNSIGNED NOT NULL,
    PRIMARY KEY (`accommodation_id`, `villager_profile_id`),
    KEY `accommodation_villager_profile_villager_profile_id_foreign` (`villager_profile_id`),
    CONSTRAINT `accommodation_villager_profile_accommodation_id_foreign` FOREIGN KEY (`accommodation_id`) REFERENCES `accommodations` (`id`) ON DELETE CASCADE,
    CONSTRAINT `accommodation_villager_profile_villager_profile_id_foreign` FOREIGN KEY (`villager_profile_id`) REFERENCES `villager_profiles` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `offering_villager_profile` (
    `offering_id` BIGINT UNSIGNED NOT NULL,
    `villager_profile_id` BIGINT UNSIGNED NOT NULL,
    PRIMARY KEY (`offering_id`, `villager_profile_id`),
    KEY `offering_villager_profile_villager_profile_id_foreign` (`villager_profile_id`),
    CONSTRAINT `offering_villager_profile_offering_id_foreign` FOREIGN KEY (`offering_id`) REFERENCES `offerings` (`id`) ON DELETE CASCADE,
    CONSTRAINT `offering_villager_profile_villager_profile_id_foreign` FOREIGN KEY (`villager_profile_id`) REFERENCES `villager_profiles` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `local_business_villager_profile` (
    `local_business_id` BIGINT UNSIGNED NOT NULL,
    `villager_profile_id` BIGINT UNSIGNED NOT NULL,
    PRIMARY KEY (`local_business_id`, `villager_profile_id`),
    KEY `local_business_villager_profile_villager_profile_id_foreign` (`villager_profile_id`),
    CONSTRAINT `local_business_villager_profile_local_business_id_foreign` FOREIGN KEY (`local_business_id`) REFERENCES `local_businesses` (`id`) ON DELETE CASCADE,
    CONSTRAINT `local_business_villager_profile_villager_profile_id_foreign` FOREIGN KEY (`villager_profile_id`) REFERENCES `villager_profiles` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `accommodation_village` (
    `accommodation_id` BIGINT UNSIGNED NOT NULL,
    `village_id` BIGINT UNSIGNED NOT NULL,
    PRIMARY KEY (`accommodation_id`, `village_id`),
    KEY `accommodation_village_village_id_foreign` (`village_id`),
    CONSTRAINT `accommodation_village_accommodation_id_foreign` FOREIGN KEY (`accommodation_id`) REFERENCES `accommodations` (`id`) ON DELETE CASCADE,
    CONSTRAINT `accommodation_village_village_id_foreign` FOREIGN KEY (`village_id`) REFERENCES `villages` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

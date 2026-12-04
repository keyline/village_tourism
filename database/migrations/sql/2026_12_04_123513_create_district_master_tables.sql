CREATE TABLE `districts` (
    `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    `state_id` BIGINT UNSIGNED NOT NULL,
    `name` VARCHAR(150) NOT NULL,
    `by_road` TEXT NULL,
    `short_description` VARCHAR(500) NULL,
    `description` TEXT NULL,
    `status` VARCHAR(255) NOT NULL DEFAULT 'active',
    `disabled_at` TIMESTAMP NULL DEFAULT NULL,
    `disabled_by` BIGINT UNSIGNED NULL DEFAULT NULL,
    `created_at` TIMESTAMP NULL DEFAULT NULL,
    `updated_at` TIMESTAMP NULL DEFAULT NULL,
    PRIMARY KEY (`id`),
    UNIQUE KEY `districts_state_id_name_unique` (`state_id`, `name`),
    KEY `districts_status_index` (`status`),
    KEY `districts_disabled_by_foreign` (`disabled_by`),
    CONSTRAINT `districts_state_id_foreign` FOREIGN KEY (`state_id`) REFERENCES `states` (`id`) ON DELETE RESTRICT,
    CONSTRAINT `districts_disabled_by_foreign` FOREIGN KEY (`disabled_by`) REFERENCES `users` (`id`) ON DELETE SET NULL
) DEFAULT CHARACTER SET utf8mb4 COLLATE 'utf8mb4_unicode_ci';

CREATE TABLE `airport_district` (
    `airport_id` BIGINT UNSIGNED NOT NULL,
    `district_id` BIGINT UNSIGNED NOT NULL,
    PRIMARY KEY (`airport_id`, `district_id`),
    KEY `airport_district_district_id_foreign` (`district_id`),
    CONSTRAINT `airport_district_airport_id_foreign` FOREIGN KEY (`airport_id`) REFERENCES `airports` (`id`) ON DELETE CASCADE,
    CONSTRAINT `airport_district_district_id_foreign` FOREIGN KEY (`district_id`) REFERENCES `districts` (`id`) ON DELETE CASCADE
) DEFAULT CHARACTER SET utf8mb4 COLLATE 'utf8mb4_unicode_ci';

CREATE TABLE `district_rail_station` (
    `district_id` BIGINT UNSIGNED NOT NULL,
    `rail_station_id` BIGINT UNSIGNED NOT NULL,
    PRIMARY KEY (`district_id`, `rail_station_id`),
    KEY `district_rail_station_rail_station_id_foreign` (`rail_station_id`),
    CONSTRAINT `district_rail_station_district_id_foreign` FOREIGN KEY (`district_id`) REFERENCES `districts` (`id`) ON DELETE CASCADE,
    CONSTRAINT `district_rail_station_rail_station_id_foreign` FOREIGN KEY (`rail_station_id`) REFERENCES `rail_stations` (`id`) ON DELETE CASCADE
) DEFAULT CHARACTER SET utf8mb4 COLLATE 'utf8mb4_unicode_ci';

CREATE TABLE `district_headquarter` (
    `district_id` BIGINT UNSIGNED NOT NULL,
    `headquarter_id` BIGINT UNSIGNED NOT NULL,
    PRIMARY KEY (`district_id`, `headquarter_id`),
    KEY `district_headquarter_headquarter_id_foreign` (`headquarter_id`),
    CONSTRAINT `district_headquarter_district_id_foreign` FOREIGN KEY (`district_id`) REFERENCES `districts` (`id`) ON DELETE CASCADE,
    CONSTRAINT `district_headquarter_headquarter_id_foreign` FOREIGN KEY (`headquarter_id`) REFERENCES `headquarters` (`id`) ON DELETE CASCADE
) DEFAULT CHARACTER SET utf8mb4 COLLATE 'utf8mb4_unicode_ci';

CREATE TABLE `district_pins` (
    `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    `district_id` BIGINT UNSIGNED NOT NULL,
    `pin` VARCHAR(6) NOT NULL,
    PRIMARY KEY (`id`),
    UNIQUE KEY `district_pins_district_id_pin_unique` (`district_id`, `pin`),
    CONSTRAINT `district_pins_district_id_foreign` FOREIGN KEY (`district_id`) REFERENCES `districts` (`id`) ON DELETE CASCADE
) DEFAULT CHARACTER SET utf8mb4 COLLATE 'utf8mb4_unicode_ci';

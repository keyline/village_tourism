ALTER TABLE `villages`
    ADD COLUMN `state_id` BIGINT UNSIGNED NULL DEFAULT NULL,
    ADD COLUMN `district_id` BIGINT UNSIGNED NULL DEFAULT NULL,
    ADD COLUMN `taluka_id` BIGINT UNSIGNED NULL DEFAULT NULL,
    ADD COLUMN `location_type` VARCHAR(12) NULL DEFAULT NULL,
    ADD COLUMN `headquarter_id` BIGINT UNSIGNED NULL DEFAULT NULL,
    ADD COLUMN `hq_distance_km` DECIMAL(8,2) NULL DEFAULT NULL,
    ADD COLUMN `latitude` DECIMAL(10,7) NULL DEFAULT NULL,
    ADD COLUMN `longitude` DECIMAL(10,7) NULL DEFAULT NULL,
    ADD COLUMN `community` VARCHAR(500) NULL DEFAULT NULL,
    ADD COLUMN `short_description` VARCHAR(500) NULL DEFAULT NULL,
    ADD COLUMN `description` TEXT NULL DEFAULT NULL,
    ADD KEY `villages_state_id_foreign` (`state_id`),
    ADD KEY `villages_district_id_foreign` (`district_id`),
    ADD KEY `villages_taluka_id_foreign` (`taluka_id`),
    ADD KEY `villages_headquarter_id_foreign` (`headquarter_id`),
    ADD CONSTRAINT `villages_state_id_foreign` FOREIGN KEY (`state_id`) REFERENCES `states` (`id`) ON DELETE RESTRICT,
    ADD CONSTRAINT `villages_district_id_foreign` FOREIGN KEY (`district_id`) REFERENCES `districts` (`id`) ON DELETE RESTRICT,
    ADD CONSTRAINT `villages_taluka_id_foreign` FOREIGN KEY (`taluka_id`) REFERENCES `talukas` (`id`) ON DELETE RESTRICT,
    ADD CONSTRAINT `villages_headquarter_id_foreign` FOREIGN KEY (`headquarter_id`) REFERENCES `headquarters` (`id`) ON DELETE SET NULL;

CREATE TABLE `airport_village` (
    `airport_id` BIGINT UNSIGNED NOT NULL,
    `village_id` BIGINT UNSIGNED NOT NULL,
    PRIMARY KEY (`airport_id`, `village_id`),
    KEY `airport_village_village_id_foreign` (`village_id`),
    CONSTRAINT `airport_village_airport_id_foreign` FOREIGN KEY (`airport_id`) REFERENCES `airports` (`id`) ON DELETE CASCADE,
    CONSTRAINT `airport_village_village_id_foreign` FOREIGN KEY (`village_id`) REFERENCES `villages` (`id`) ON DELETE CASCADE
) DEFAULT CHARACTER SET utf8mb4 COLLATE 'utf8mb4_unicode_ci';

CREATE TABLE `rail_station_village` (
    `rail_station_id` BIGINT UNSIGNED NOT NULL,
    `village_id` BIGINT UNSIGNED NOT NULL,
    PRIMARY KEY (`rail_station_id`, `village_id`),
    KEY `rail_station_village_village_id_foreign` (`village_id`),
    CONSTRAINT `rail_station_village_rail_station_id_foreign` FOREIGN KEY (`rail_station_id`) REFERENCES `rail_stations` (`id`) ON DELETE CASCADE,
    CONSTRAINT `rail_station_village_village_id_foreign` FOREIGN KEY (`village_id`) REFERENCES `villages` (`id`) ON DELETE CASCADE
) DEFAULT CHARACTER SET utf8mb4 COLLATE 'utf8mb4_unicode_ci';

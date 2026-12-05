ALTER TABLE `airports`
    ADD COLUMN `status` VARCHAR(255) NOT NULL DEFAULT 'active',
    ADD COLUMN `disabled_at` TIMESTAMP NULL DEFAULT NULL,
    ADD COLUMN `disabled_by` BIGINT UNSIGNED NULL DEFAULT NULL,
    ADD INDEX `airports_status_index` (`status`),
    ADD CONSTRAINT `airports_disabled_by_foreign` FOREIGN KEY (`disabled_by`) REFERENCES `users` (`id`) ON DELETE SET NULL;

ALTER TABLE `rail_stations`
    ADD COLUMN `status` VARCHAR(255) NOT NULL DEFAULT 'active',
    ADD COLUMN `disabled_at` TIMESTAMP NULL DEFAULT NULL,
    ADD COLUMN `disabled_by` BIGINT UNSIGNED NULL DEFAULT NULL,
    ADD INDEX `rail_stations_status_index` (`status`),
    ADD CONSTRAINT `rail_stations_disabled_by_foreign` FOREIGN KEY (`disabled_by`) REFERENCES `users` (`id`) ON DELETE SET NULL;

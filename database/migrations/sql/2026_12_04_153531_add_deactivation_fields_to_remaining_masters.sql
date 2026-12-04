ALTER TABLE `states`
    ADD COLUMN `status` VARCHAR(255) NOT NULL DEFAULT 'active',
    ADD COLUMN `disabled_at` TIMESTAMP NULL DEFAULT NULL,
    ADD COLUMN `disabled_by` BIGINT UNSIGNED NULL DEFAULT NULL,
    ADD INDEX `states_status_index` (`status`),
    ADD CONSTRAINT `states_disabled_by_foreign` FOREIGN KEY (`disabled_by`) REFERENCES `users` (`id`) ON DELETE SET NULL;

ALTER TABLE `talukas`
    ADD COLUMN `status` VARCHAR(255) NOT NULL DEFAULT 'active',
    ADD COLUMN `disabled_at` TIMESTAMP NULL DEFAULT NULL,
    ADD COLUMN `disabled_by` BIGINT UNSIGNED NULL DEFAULT NULL,
    ADD INDEX `talukas_status_index` (`status`),
    ADD CONSTRAINT `talukas_disabled_by_foreign` FOREIGN KEY (`disabled_by`) REFERENCES `users` (`id`) ON DELETE SET NULL;

ALTER TABLE `accommodation_types`
    ADD COLUMN `status` VARCHAR(255) NOT NULL DEFAULT 'active',
    ADD COLUMN `disabled_at` TIMESTAMP NULL DEFAULT NULL,
    ADD COLUMN `disabled_by` BIGINT UNSIGNED NULL DEFAULT NULL,
    ADD INDEX `accommodation_types_status_index` (`status`),
    ADD CONSTRAINT `accommodation_types_disabled_by_foreign` FOREIGN KEY (`disabled_by`) REFERENCES `users` (`id`) ON DELETE SET NULL;

ALTER TABLE `offering_types`
    ADD COLUMN `status` VARCHAR(255) NOT NULL DEFAULT 'active',
    ADD COLUMN `disabled_at` TIMESTAMP NULL DEFAULT NULL,
    ADD COLUMN `disabled_by` BIGINT UNSIGNED NULL DEFAULT NULL,
    ADD INDEX `offering_types_status_index` (`status`),
    ADD CONSTRAINT `offering_types_disabled_by_foreign` FOREIGN KEY (`disabled_by`) REFERENCES `users` (`id`) ON DELETE SET NULL;

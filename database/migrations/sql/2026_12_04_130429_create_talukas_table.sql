ALTER TABLE `districts` ADD UNIQUE KEY `districts_id_state_id_unique` (`id`, `state_id`);

CREATE TABLE `talukas` (
    `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    `state_id` BIGINT UNSIGNED NOT NULL,
    `district_id` BIGINT UNSIGNED NOT NULL,
    `name` VARCHAR(150) NOT NULL,
    `created_at` TIMESTAMP NULL DEFAULT NULL,
    `updated_at` TIMESTAMP NULL DEFAULT NULL,
    PRIMARY KEY (`id`),
    UNIQUE KEY `talukas_district_id_name_unique` (`district_id`, `name`),
    KEY `talukas_state_id_foreign` (`state_id`),
    KEY `talukas_district_id_state_id_foreign` (`district_id`, `state_id`),
    CONSTRAINT `talukas_state_id_foreign` FOREIGN KEY (`state_id`) REFERENCES `states` (`id`) ON DELETE RESTRICT,
    CONSTRAINT `talukas_district_id_state_id_foreign` FOREIGN KEY (`district_id`, `state_id`) REFERENCES `districts` (`id`, `state_id`) ON UPDATE RESTRICT ON DELETE RESTRICT
) DEFAULT CHARACTER SET utf8mb4 COLLATE 'utf8mb4_unicode_ci';

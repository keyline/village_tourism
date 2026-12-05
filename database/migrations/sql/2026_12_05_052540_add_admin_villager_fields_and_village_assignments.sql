ALTER TABLE `villager_profiles`
    MODIFY COLUMN `address` TEXT NULL,
    ADD COLUMN `villager_type` VARCHAR(20) NULL DEFAULT NULL,
    ADD COLUMN `guide_type` VARCHAR(100) NULL DEFAULT NULL,
    ADD COLUMN `other_type` VARCHAR(100) NULL DEFAULT NULL;

CREATE TABLE `village_villager_profile` (
    `villager_profile_id` BIGINT UNSIGNED NOT NULL,
    `village_id` BIGINT UNSIGNED NOT NULL,
    PRIMARY KEY (`villager_profile_id`, `village_id`),
    KEY `village_villager_profile_village_id_foreign` (`village_id`),
    CONSTRAINT `village_villager_profile_villager_profile_id_foreign` FOREIGN KEY (`villager_profile_id`) REFERENCES `villager_profiles` (`id`) ON DELETE CASCADE,
    CONSTRAINT `village_villager_profile_village_id_foreign` FOREIGN KEY (`village_id`) REFERENCES `villages` (`id`) ON DELETE RESTRICT
) DEFAULT CHARACTER SET utf8mb4 COLLATE 'utf8mb4_unicode_ci';

INSERT INTO `village_villager_profile` (`villager_profile_id`, `village_id`)
SELECT `id`, `village_id` FROM `villager_profiles`;

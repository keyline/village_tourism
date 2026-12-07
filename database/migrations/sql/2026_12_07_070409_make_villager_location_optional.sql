ALTER TABLE `villager_profiles`
    ADD COLUMN `state_id` BIGINT UNSIGNED NULL,
    ADD COLUMN `district_id` BIGINT UNSIGNED NULL,
    MODIFY COLUMN `village_id` BIGINT UNSIGNED NULL,
    ADD CONSTRAINT `villager_profiles_state_id_foreign` FOREIGN KEY (`state_id`) REFERENCES `states` (`id`) ON DELETE RESTRICT,
    ADD CONSTRAINT `villager_profiles_district_id_foreign` FOREIGN KEY (`district_id`) REFERENCES `districts` (`id`) ON DELETE RESTRICT;

UPDATE `villager_profiles` AS `profiles`
JOIN `villages` ON `villages`.`id` = `profiles`.`village_id`
SET `profiles`.`state_id` = `villages`.`state_id`, `profiles`.`district_id` = `villages`.`district_id`;

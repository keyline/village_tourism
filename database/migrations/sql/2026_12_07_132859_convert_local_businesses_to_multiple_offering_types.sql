CREATE TABLE `local_business_offering_type` (
    `local_business_id` BIGINT UNSIGNED NOT NULL,
    `offering_type_id` BIGINT UNSIGNED NOT NULL,
    PRIMARY KEY (`local_business_id`, `offering_type_id`),
    CONSTRAINT `local_business_offering_type_local_business_id_foreign` FOREIGN KEY (`local_business_id`) REFERENCES `local_businesses` (`id`) ON DELETE CASCADE,
    CONSTRAINT `local_business_offering_type_offering_type_id_foreign` FOREIGN KEY (`offering_type_id`) REFERENCES `offering_types` (`id`) ON DELETE RESTRICT
);

INSERT INTO `local_business_offering_type` (`local_business_id`, `offering_type_id`)
SELECT `id`, `offering_type_id` FROM `local_businesses`;

ALTER TABLE `local_businesses` DROP FOREIGN KEY `local_businesses_offering_type_id_foreign`;
ALTER TABLE `local_businesses` DROP COLUMN `offering_type_id`;

CREATE TABLE `offering_offering_type` (
    `offering_id` BIGINT UNSIGNED NOT NULL,
    `offering_type_id` BIGINT UNSIGNED NOT NULL,
    PRIMARY KEY (`offering_id`, `offering_type_id`),
    CONSTRAINT `offering_offering_type_offering_id_foreign` FOREIGN KEY (`offering_id`) REFERENCES `offerings` (`id`) ON DELETE CASCADE,
    CONSTRAINT `offering_offering_type_offering_type_id_foreign` FOREIGN KEY (`offering_type_id`) REFERENCES `offering_types` (`id`) ON DELETE RESTRICT
);

INSERT INTO `offering_offering_type` (`offering_id`, `offering_type_id`)
SELECT `id`, `offering_type_id` FROM `offerings`;

ALTER TABLE `offerings` DROP FOREIGN KEY `offerings_offering_type_id_foreign`;
ALTER TABLE `offerings` DROP COLUMN `offering_type_id`;

CREATE TABLE `tour_types` (
    `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    `name` VARCHAR(100) NOT NULL,
    `status` VARCHAR(16) NOT NULL DEFAULT 'active',
    `disabled_at` TIMESTAMP NULL,
    `disabled_by` BIGINT UNSIGNED NULL,
    PRIMARY KEY (`id`),
    UNIQUE KEY `tour_types_name_unique` (`name`),
    KEY `tour_types_status_index` (`status`),
    KEY `tour_types_disabled_by_foreign` (`disabled_by`),
    CONSTRAINT `tour_types_disabled_by_foreign` FOREIGN KEY (`disabled_by`) REFERENCES `users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT IGNORE INTO `tour_types` (`name`) VALUES ('Cultural'), ('Natural'), ('Craft');

INSERT IGNORE INTO `tour_types` (`name`)
SELECT DISTINCT `existing_types`.`name`
FROM `tours`
JOIN JSON_TABLE(`tours`.`types`, '$[*]' COLUMNS (`name` VARCHAR(100) PATH '$')) AS `existing_types`
WHERE `existing_types`.`name` IS NOT NULL AND `existing_types`.`name` <> '';

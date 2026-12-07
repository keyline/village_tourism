CREATE TABLE `attraction_types` (
    `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    `name` VARCHAR(100) NOT NULL,
    `status` VARCHAR(16) NOT NULL DEFAULT 'active',
    `disabled_at` TIMESTAMP NULL,
    `disabled_by` BIGINT UNSIGNED NULL,
    PRIMARY KEY (`id`),
    UNIQUE KEY `attraction_types_name_unique` (`name`),
    KEY `attraction_types_status_index` (`status`),
    KEY `attraction_types_disabled_by_foreign` (`disabled_by`),
    CONSTRAINT `attraction_types_disabled_by_foreign` FOREIGN KEY (`disabled_by`) REFERENCES `users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT IGNORE INTO `attraction_types` (`name`) VALUES
('Natural Heritage'), ('Cultural Heritage'), ('Museum'), ('Cultural Heritage Area'),
('Historical Heritage'), ('Religious Heritage'), ('Built Heritage'),
('Intangible Cultural Heritage'), ('Living Craft Heritage');

INSERT IGNORE INTO `attraction_types` (`name`)
SELECT DISTINCT `existing_types`.`name`
FROM `attractions`
JOIN JSON_TABLE(`attractions`.`types`, '$[*]' COLUMNS (`name` VARCHAR(100) PATH '$')) AS `existing_types`
WHERE `existing_types`.`name` IS NOT NULL AND `existing_types`.`name` <> '';

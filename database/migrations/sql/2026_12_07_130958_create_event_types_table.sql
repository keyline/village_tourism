CREATE TABLE `event_types` (
    `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    `name` VARCHAR(100) NOT NULL,
    `status` VARCHAR(16) NOT NULL DEFAULT 'active',
    `disabled_at` TIMESTAMP NULL,
    `disabled_by` BIGINT UNSIGNED NULL,
    PRIMARY KEY (`id`),
    UNIQUE KEY `event_types_name_unique` (`name`),
    KEY `event_types_status_index` (`status`),
    KEY `event_types_disabled_by_foreign` (`disabled_by`),
    CONSTRAINT `event_types_disabled_by_foreign` FOREIGN KEY (`disabled_by`) REFERENCES `users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT IGNORE INTO `event_types` (`name`) VALUES
('Festival'), ('Exibit'), ('Fair'), ('Cultural Event'), ('Other');

INSERT IGNORE INTO `event_types` (`name`)
SELECT DISTINCT `existing_types`.`name`
FROM `events`
JOIN JSON_TABLE(`events`.`types`, '$[*]' COLUMNS (`name` VARCHAR(100) PATH '$')) AS `existing_types`
WHERE `existing_types`.`name` IS NOT NULL AND `existing_types`.`name` <> '';

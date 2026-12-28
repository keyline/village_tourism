-- Apply after all earlier migrations, with application writes paused and a verified backup.
-- Use this SQL OR the matching Laravel migration, never both.
-- The original JSON columns remain for compatibility and rollback; ID links are authoritative.
-- Requires CREATE ROUTINE permission. The helper routine is removed after success.
DELIMITER $$
DROP PROCEDURE IF EXISTS setu_migrate_master_types$$
CREATE PROCEDURE setu_migrate_master_types()
BEGIN
    DECLARE n INT DEFAULT 0;
    DECLARE maximum_types INT DEFAULT 0;
    IF EXISTS (SELECT 1 FROM `tours` WHERE CASE WHEN JSON_VALID(COALESCE(types, '[]')) THEN JSON_TYPE(COALESCE(types, '[]')) ELSE 'INVALID' END <> 'ARRAY') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid listing type list. Correct it before migrating.';
    END IF;
    SELECT COALESCE(MAX(JSON_LENGTH(COALESCE(types, '[]'))), 0) INTO maximum_types FROM `tours`;
    SET n = 0;
    WHILE n < maximum_types DO
        IF EXISTS (SELECT 1 FROM `tours` WHERE n < JSON_LENGTH(COALESCE(types, '[]')) AND (JSON_TYPE(JSON_EXTRACT(types, CONCAT('$[', n, ']'))) <> 'STRING' OR CHAR_LENGTH(JSON_UNQUOTE(JSON_EXTRACT(types, CONCAT('$[', n, ']')))) > 100 OR TRIM(JSON_UNQUOTE(JSON_EXTRACT(types, CONCAT('$[', n, ']')))) = '')) THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid listing type name. Correct it before migrating.';
        END IF;
        SET n = n + 1;
    END WHILE;
    IF EXISTS (SELECT 1 FROM `attractions` WHERE CASE WHEN JSON_VALID(COALESCE(types, '[]')) THEN JSON_TYPE(COALESCE(types, '[]')) ELSE 'INVALID' END <> 'ARRAY') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid listing type list. Correct it before migrating.';
    END IF;
    SELECT COALESCE(MAX(JSON_LENGTH(COALESCE(types, '[]'))), 0) INTO maximum_types FROM `attractions`;
    SET n = 0;
    WHILE n < maximum_types DO
        IF EXISTS (SELECT 1 FROM `attractions` WHERE n < JSON_LENGTH(COALESCE(types, '[]')) AND (JSON_TYPE(JSON_EXTRACT(types, CONCAT('$[', n, ']'))) <> 'STRING' OR CHAR_LENGTH(JSON_UNQUOTE(JSON_EXTRACT(types, CONCAT('$[', n, ']')))) > 100 OR TRIM(JSON_UNQUOTE(JSON_EXTRACT(types, CONCAT('$[', n, ']')))) = '')) THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid listing type name. Correct it before migrating.';
        END IF;
        SET n = n + 1;
    END WHILE;
    IF EXISTS (SELECT 1 FROM `events` WHERE CASE WHEN JSON_VALID(COALESCE(types, '[]')) THEN JSON_TYPE(COALESCE(types, '[]')) ELSE 'INVALID' END <> 'ARRAY') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid listing type list. Correct it before migrating.';
    END IF;
    SELECT COALESCE(MAX(JSON_LENGTH(COALESCE(types, '[]'))), 0) INTO maximum_types FROM `events`;
    SET n = 0;
    WHILE n < maximum_types DO
        IF EXISTS (SELECT 1 FROM `events` WHERE n < JSON_LENGTH(COALESCE(types, '[]')) AND (JSON_TYPE(JSON_EXTRACT(types, CONCAT('$[', n, ']'))) <> 'STRING' OR CHAR_LENGTH(JSON_UNQUOTE(JSON_EXTRACT(types, CONCAT('$[', n, ']')))) > 100 OR TRIM(JSON_UNQUOTE(JSON_EXTRACT(types, CONCAT('$[', n, ']')))) = '')) THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid listing type name. Correct it before migrating.';
        END IF;
        SET n = n + 1;
    END WHILE;
    ALTER TABLE `villages` ADD COLUMN `version` INT UNSIGNED NOT NULL DEFAULT 1;
    ALTER TABLE `states` ADD COLUMN `version` INT UNSIGNED NOT NULL DEFAULT 1;
    ALTER TABLE `districts` ADD COLUMN `version` INT UNSIGNED NOT NULL DEFAULT 1;
    ALTER TABLE `talukas` ADD COLUMN `version` INT UNSIGNED NOT NULL DEFAULT 1;
    ALTER TABLE `airports` ADD COLUMN `version` INT UNSIGNED NOT NULL DEFAULT 1;
    ALTER TABLE `rail_stations` ADD COLUMN `version` INT UNSIGNED NOT NULL DEFAULT 1;
    ALTER TABLE `headquarters` ADD COLUMN `version` INT UNSIGNED NOT NULL DEFAULT 1;
    ALTER TABLE `communities` ADD COLUMN `version` INT UNSIGNED NOT NULL DEFAULT 1;
    ALTER TABLE `accommodation_types` ADD COLUMN `version` INT UNSIGNED NOT NULL DEFAULT 1;
    ALTER TABLE `offering_types` ADD COLUMN `version` INT UNSIGNED NOT NULL DEFAULT 1;
    ALTER TABLE `product_categories` ADD COLUMN `version` INT UNSIGNED NOT NULL DEFAULT 1;
    ALTER TABLE `tour_types` ADD COLUMN `version` INT UNSIGNED NOT NULL DEFAULT 1;
    ALTER TABLE `attraction_types` ADD COLUMN `version` INT UNSIGNED NOT NULL DEFAULT 1;
    ALTER TABLE `event_types` ADD COLUMN `version` INT UNSIGNED NOT NULL DEFAULT 1;
    CREATE TABLE `tour_tour_type` (
        `tour_id` BIGINT UNSIGNED NOT NULL,
        `tour_type_id` BIGINT UNSIGNED NOT NULL,
        `position` INT UNSIGNED NOT NULL DEFAULT 0,
        PRIMARY KEY (`tour_id`, `tour_type_id`),
        KEY `tour_tour_type_tour_type_id_foreign` (`tour_type_id`),
        CONSTRAINT `tour_tour_type_tour_id_foreign` FOREIGN KEY (`tour_id`) REFERENCES `tours` (`id`) ON DELETE CASCADE,
        CONSTRAINT `tour_tour_type_tour_type_id_foreign` FOREIGN KEY (`tour_type_id`) REFERENCES `tour_types` (`id`) ON DELETE RESTRICT
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
    SELECT COALESCE(MAX(JSON_LENGTH(COALESCE(types, '[]'))), 0) INTO maximum_types FROM `tours`;
    SET n = 0;
    WHILE n < maximum_types DO
        INSERT IGNORE INTO `tour_types` (`name`) SELECT DISTINCT JSON_UNQUOTE(JSON_EXTRACT(types, CONCAT('$[', n, ']'))) FROM `tours` WHERE n < JSON_LENGTH(COALESCE(types, '[]'));
        INSERT IGNORE INTO `tour_tour_type` (`tour_id`, `tour_type_id`, `position`) SELECT listing.id, master.id, n FROM `tours` listing JOIN `tour_types` master ON master.name = JSON_UNQUOTE(JSON_EXTRACT(listing.types, CONCAT('$[', n, ']'))) WHERE n < JSON_LENGTH(COALESCE(listing.types, '[]'));
        SET n = n + 1;
    END WHILE;
    CREATE TABLE `attraction_attraction_type` (
        `attraction_id` BIGINT UNSIGNED NOT NULL,
        `attraction_type_id` BIGINT UNSIGNED NOT NULL,
        `position` INT UNSIGNED NOT NULL DEFAULT 0,
        PRIMARY KEY (`attraction_id`, `attraction_type_id`),
        KEY `attraction_attraction_type_attraction_type_id_foreign` (`attraction_type_id`),
        CONSTRAINT `attraction_attraction_type_attraction_id_foreign` FOREIGN KEY (`attraction_id`) REFERENCES `attractions` (`id`) ON DELETE CASCADE,
        CONSTRAINT `attraction_attraction_type_attraction_type_id_foreign` FOREIGN KEY (`attraction_type_id`) REFERENCES `attraction_types` (`id`) ON DELETE RESTRICT
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
    SELECT COALESCE(MAX(JSON_LENGTH(COALESCE(types, '[]'))), 0) INTO maximum_types FROM `attractions`;
    SET n = 0;
    WHILE n < maximum_types DO
        INSERT IGNORE INTO `attraction_types` (`name`) SELECT DISTINCT JSON_UNQUOTE(JSON_EXTRACT(types, CONCAT('$[', n, ']'))) FROM `attractions` WHERE n < JSON_LENGTH(COALESCE(types, '[]'));
        INSERT IGNORE INTO `attraction_attraction_type` (`attraction_id`, `attraction_type_id`, `position`) SELECT listing.id, master.id, n FROM `attractions` listing JOIN `attraction_types` master ON master.name = JSON_UNQUOTE(JSON_EXTRACT(listing.types, CONCAT('$[', n, ']'))) WHERE n < JSON_LENGTH(COALESCE(listing.types, '[]'));
        SET n = n + 1;
    END WHILE;
    CREATE TABLE `event_event_type` (
        `event_id` BIGINT UNSIGNED NOT NULL,
        `event_type_id` BIGINT UNSIGNED NOT NULL,
        `position` INT UNSIGNED NOT NULL DEFAULT 0,
        PRIMARY KEY (`event_id`, `event_type_id`),
        KEY `event_event_type_event_type_id_foreign` (`event_type_id`),
        CONSTRAINT `event_event_type_event_id_foreign` FOREIGN KEY (`event_id`) REFERENCES `events` (`id`) ON DELETE CASCADE,
        CONSTRAINT `event_event_type_event_type_id_foreign` FOREIGN KEY (`event_type_id`) REFERENCES `event_types` (`id`) ON DELETE RESTRICT
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
    SELECT COALESCE(MAX(JSON_LENGTH(COALESCE(types, '[]'))), 0) INTO maximum_types FROM `events`;
    SET n = 0;
    WHILE n < maximum_types DO
        INSERT IGNORE INTO `event_types` (`name`) SELECT DISTINCT JSON_UNQUOTE(JSON_EXTRACT(types, CONCAT('$[', n, ']'))) FROM `events` WHERE n < JSON_LENGTH(COALESCE(types, '[]'));
        INSERT IGNORE INTO `event_event_type` (`event_id`, `event_type_id`, `position`) SELECT listing.id, master.id, n FROM `events` listing JOIN `event_types` master ON master.name = JSON_UNQUOTE(JSON_EXTRACT(listing.types, CONCAT('$[', n, ']'))) WHERE n < JSON_LENGTH(COALESCE(listing.types, '[]'));
        SET n = n + 1;
    END WHILE;
    INSERT INTO migrations (migration, batch) SELECT '2026_12_28_065747_add_stable_listing_types_and_master_versions', COALESCE(MAX(batch), 0) + 1 FROM migrations;
END$$
CALL setu_migrate_master_types()$$
DROP PROCEDURE setu_migrate_master_types$$
DELIMITER ;

-- Apply after 2026_12_11_111413_remove_event_registration_feature.
-- Use this SQL script OR the matching Laravel migration, never both.
-- Adds nullable columns only. Existing values, statuses and timestamps are preserved.
-- Requires ALTER permission. Apply once on the application database.
ALTER TABLE `events` ADD COLUMN `short_description` VARCHAR(500) NULL;
ALTER TABLE `accommodations` ADD COLUMN `short_description` VARCHAR(500) NULL;
ALTER TABLE `offerings` ADD COLUMN `short_description` VARCHAR(500) NULL;
ALTER TABLE `local_businesses` ADD COLUMN `short_description` VARCHAR(500) NULL;
ALTER TABLE `accommodations` ADD COLUMN `description` TEXT NULL;

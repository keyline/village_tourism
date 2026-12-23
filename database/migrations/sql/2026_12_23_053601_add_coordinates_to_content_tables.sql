-- Run after existing migrations, before deploying listing-location code.
-- Use this SQL OR the matching Laravel migration, never both.
-- Existing listings remain NULL; no village coordinates are copied.

ALTER TABLE `tours` ADD COLUMN `latitude` DECIMAL(10,7) NULL, ADD COLUMN `longitude` DECIMAL(10,7) NULL;
ALTER TABLE `attractions` ADD COLUMN `latitude` DECIMAL(10,7) NULL, ADD COLUMN `longitude` DECIMAL(10,7) NULL;
ALTER TABLE `events` ADD COLUMN `latitude` DECIMAL(10,7) NULL, ADD COLUMN `longitude` DECIMAL(10,7) NULL;
ALTER TABLE `accommodations` ADD COLUMN `latitude` DECIMAL(10,7) NULL, ADD COLUMN `longitude` DECIMAL(10,7) NULL;
ALTER TABLE `offerings` ADD COLUMN `latitude` DECIMAL(10,7) NULL, ADD COLUMN `longitude` DECIMAL(10,7) NULL;
ALTER TABLE `local_businesses` ADD COLUMN `latitude` DECIMAL(10,7) NULL, ADD COLUMN `longitude` DECIMAL(10,7) NULL;

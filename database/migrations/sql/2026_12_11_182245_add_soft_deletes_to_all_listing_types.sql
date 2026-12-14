-- Apply after 2026_12_11_140536_add_descriptions_to_all_listing_types.
-- Use this SQL script OR the matching Laravel migration, never both.
-- Adds nullable deletion timestamps only. Existing listing data and photos are preserved.
-- Requires ALTER permission. Apply once on the application database.
ALTER TABLE `tours` ADD COLUMN `deleted_at` TIMESTAMP NULL DEFAULT NULL;
ALTER TABLE `attractions` ADD COLUMN `deleted_at` TIMESTAMP NULL DEFAULT NULL;
ALTER TABLE `events` ADD COLUMN `deleted_at` TIMESTAMP NULL DEFAULT NULL;
ALTER TABLE `accommodations` ADD COLUMN `deleted_at` TIMESTAMP NULL DEFAULT NULL;
ALTER TABLE `offerings` ADD COLUMN `deleted_at` TIMESTAMP NULL DEFAULT NULL;
ALTER TABLE `local_businesses` ADD COLUMN `deleted_at` TIMESTAMP NULL DEFAULT NULL;

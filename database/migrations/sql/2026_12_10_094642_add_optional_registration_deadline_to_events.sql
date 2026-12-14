-- Apply after 2026_12_10_085236_create_event_registrations_table.
-- Use this SQL OR the matching Laravel migration, never both.
-- Execute events first, then event_registrations. Existing values are preserved.
ALTER TABLE `events` ADD COLUMN `registration_closes_at` DATETIME NULL;
ALTER TABLE `event_registrations`
    MODIFY COLUMN `event_from_date` DATE NULL,
    MODIFY COLUMN `event_to_date` DATE NULL,
    ADD COLUMN `event_schedule` VARCHAR(255) NULL;

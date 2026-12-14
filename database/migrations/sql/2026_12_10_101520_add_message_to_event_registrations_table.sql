-- Apply after 2026_12_10_094642_add_optional_registration_deadline_to_events.
-- Use this SQL OR the matching Laravel migration, never both.
-- Existing registrations are preserved with no message.
ALTER TABLE `event_registrations` ADD COLUMN `message` VARCHAR(500) NULL;

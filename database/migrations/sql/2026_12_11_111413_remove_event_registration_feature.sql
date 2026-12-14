-- Apply after 2026_12_10_101520_add_message_to_event_registrations_table.
-- Use this SQL OR the matching Laravel migration, never both.
-- Run with a database migration/admin account with DROP and ALTER permissions.
-- Permanent removal: back up registration data first if it is needed.
-- Order: dependent hosts table, registrations table, obsolete event column, notifications.
DROP TABLE IF EXISTS `event_registration_hosts`;
DROP TABLE IF EXISTS `event_registrations`;
ALTER TABLE `events` DROP COLUMN `registration_closes_at`;
DELETE FROM `notifications`
WHERE `type` = 'App\\Notifications\\ActivityNotification'
  AND JSON_UNQUOTE(JSON_EXTRACT(`data`, '$.kind')) IN ('registration-confirmed', 'registration-received');

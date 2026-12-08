ALTER TABLE `announcements` ADD COLUMN `target_audiences` JSON NULL;

UPDATE `announcements` SET `target_audiences` = JSON_ARRAY(`target_audience`);

ALTER TABLE `announcements` DROP COLUMN `target_audience`;

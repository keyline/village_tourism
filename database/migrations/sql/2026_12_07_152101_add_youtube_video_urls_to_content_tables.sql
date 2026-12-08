-- Apply after 2026_12_07_080417_add_youtube_video_url_to_admin_content_tables.
-- Use this SQL OR the matching Laravel migration, never both. Back up first.
-- Existing single links are copied; the original column remains untouched.
-- MySQL/MariaDB DDL auto-commits. Stop on any error.
ALTER TABLE `tours` ADD COLUMN `youtube_video_urls` JSON NULL;
UPDATE `tours` SET `youtube_video_urls` = JSON_ARRAY(`youtube_video_url`) WHERE `youtube_video_url` IS NOT NULL AND `youtube_video_url` <> '';

ALTER TABLE `attractions` ADD COLUMN `youtube_video_urls` JSON NULL;
UPDATE `attractions` SET `youtube_video_urls` = JSON_ARRAY(`youtube_video_url`) WHERE `youtube_video_url` IS NOT NULL AND `youtube_video_url` <> '';

ALTER TABLE `events` ADD COLUMN `youtube_video_urls` JSON NULL;
UPDATE `events` SET `youtube_video_urls` = JSON_ARRAY(`youtube_video_url`) WHERE `youtube_video_url` IS NOT NULL AND `youtube_video_url` <> '';

ALTER TABLE `accommodations` ADD COLUMN `youtube_video_urls` JSON NULL;
UPDATE `accommodations` SET `youtube_video_urls` = JSON_ARRAY(`youtube_video_url`) WHERE `youtube_video_url` IS NOT NULL AND `youtube_video_url` <> '';

ALTER TABLE `offerings` ADD COLUMN `youtube_video_urls` JSON NULL;
UPDATE `offerings` SET `youtube_video_urls` = JSON_ARRAY(`youtube_video_url`) WHERE `youtube_video_url` IS NOT NULL AND `youtube_video_url` <> '';

ALTER TABLE `local_businesses` ADD COLUMN `youtube_video_urls` JSON NULL;
UPDATE `local_businesses` SET `youtube_video_urls` = JSON_ARRAY(`youtube_video_url`) WHERE `youtube_video_url` IS NOT NULL AND `youtube_video_url` <> '';

INSERT INTO `migrations` (`migration`, `batch`) SELECT '2026_12_07_152101_add_youtube_video_urls_to_content_tables', COALESCE(MAX(`batch`), 0) + 1 FROM `migrations`;

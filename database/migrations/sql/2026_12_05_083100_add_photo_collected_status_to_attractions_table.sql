ALTER TABLE `attractions`
  ADD COLUMN `photo_collected_status` TINYINT UNSIGNED NOT NULL DEFAULT 0;

UPDATE `attractions` AS `a`
SET `photo_collected_status` = 1
WHERE EXISTS (
  SELECT 1 FROM `attraction_photos` AS `p` WHERE `p`.`attraction_id` = `a`.`id`
);

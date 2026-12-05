UPDATE `users` SET `is_active` = 1
WHERE `role` = 'tourist'
  AND `id` IN (SELECT `user_id` FROM `tourist_profiles` WHERE `status` <> 'deactivated');

UPDATE `tourist_profiles` SET `status` = 'active' WHERE `status` <> 'deactivated';

ALTER TABLE `tourist_profiles` MODIFY `status` VARCHAR(16) NOT NULL DEFAULT 'active';

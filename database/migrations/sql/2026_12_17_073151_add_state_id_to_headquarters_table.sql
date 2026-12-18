ALTER TABLE `headquarters`
    ADD COLUMN `state_id` BIGINT UNSIGNED NULL DEFAULT NULL AFTER `id`,
    ADD KEY `headquarters_state_id_foreign` (`state_id`),
    ADD CONSTRAINT `headquarters_state_id_foreign` FOREIGN KEY (`state_id`) REFERENCES `states` (`id`) ON DELETE RESTRICT;

UPDATE `headquarters` h
JOIN (
    SELECT dh.`headquarter_id`, MIN(d.`state_id`) AS `state_id`
    FROM `district_headquarter` dh
    JOIN `districts` d ON d.`id` = dh.`district_id`
    GROUP BY dh.`headquarter_id`
    HAVING COUNT(DISTINCT d.`state_id`) = 1
) linked ON linked.`headquarter_id` = h.`id`
SET h.`state_id` = linked.`state_id`;

ALTER TABLE `headquarters`
    DROP INDEX `headquarters_name_unique`,
    ADD UNIQUE KEY `headquarters_state_id_name_unique` (`state_id`, `name`);

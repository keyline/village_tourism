-- Apply after 2026_12_09_161142_create_app_banners_table and the states table migrations.
-- Use this SQL OR the matching Laravel migration, never both.
-- Existing banners receive NULL and remain visible in both states.
ALTER TABLE `app_banners`
    ADD COLUMN `state_id` BIGINT UNSIGNED NULL AFTER `destination`,
    ADD KEY `app_banners_state_id_foreign` (`state_id`),
    ADD CONSTRAINT `app_banners_state_id_foreign`
        FOREIGN KEY (`state_id`) REFERENCES `states` (`id`) ON DELETE RESTRICT;

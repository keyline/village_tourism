ALTER TABLE `villages`
    ADD COLUMN `community_id` BIGINT UNSIGNED NULL DEFAULT NULL,
    ADD KEY `villages_community_id_foreign` (`community_id`),
    ADD CONSTRAINT `villages_community_id_foreign` FOREIGN KEY (`community_id`) REFERENCES `communities` (`id`) ON DELETE SET NULL;

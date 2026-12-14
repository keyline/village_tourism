-- Apply AFTER 2026_12_10_060905_create_enquiries_tables.
-- Use this script OR the matching Laravel migration, never both.
-- Existing enquiries are preserved; their reply fields start as NULL.
ALTER TABLE `enquiries`
    ADD COLUMN `reply_message` TEXT NULL,
    ADD COLUMN `replied_by` BIGINT UNSIGNED NULL,
    ADD COLUMN `replied_name` VARCHAR(80) NULL,
    ADD COLUMN `replied_at` TIMESTAMP NULL,
    ADD CONSTRAINT `enquiries_replied_by_foreign`
        FOREIGN KEY (`replied_by`) REFERENCES `users` (`id`) ON DELETE RESTRICT;

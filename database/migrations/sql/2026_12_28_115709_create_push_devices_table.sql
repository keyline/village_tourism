-- Apply after all earlier migrations, particularly create_notifications_table.
-- Use this SQL script OR Laravel migrations, never both. Existing data is preserved.
CREATE TABLE `push_devices` (
    `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    `user_id` BIGINT UNSIGNED NOT NULL,
    `installation_hash` VARCHAR(64) NOT NULL,
    `fid` VARCHAR(22) COLLATE utf8mb4_bin NOT NULL,
    `platform` VARCHAR(10) NOT NULL,
    `session_hash` VARCHAR(64) NOT NULL,
    `binding_id` CHAR(36) NOT NULL,
    `last_seen_at` TIMESTAMP NOT NULL,
    `created_at` TIMESTAMP NULL,
    `updated_at` TIMESTAMP NULL,
    PRIMARY KEY (`id`),
    UNIQUE KEY `push_devices_installation_hash_unique` (`installation_hash`),
    UNIQUE KEY `push_devices_fid_unique` (`fid`),
    KEY `push_devices_session_hash_index` (`session_hash`),
    CONSTRAINT `push_devices_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `push_deliveries` (
    `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    `notification_id` CHAR(36) NOT NULL,
    `push_device_id` BIGINT UNSIGNED NOT NULL,
    `binding_id` CHAR(36) NOT NULL,
    `sent_at` TIMESTAMP NULL,
    `failed_at` TIMESTAMP NULL,
    `created_at` TIMESTAMP NULL,
    `updated_at` TIMESTAMP NULL,
    PRIMARY KEY (`id`),
    UNIQUE KEY `push_deliveries_notification_id_push_device_id_unique` (`notification_id`, `push_device_id`),
    KEY `push_deliveries_pending_index` (`sent_at`, `failed_at`, `created_at`),
    KEY `push_deliveries_push_device_id_foreign` (`push_device_id`),
    CONSTRAINT `push_deliveries_notification_id_foreign` FOREIGN KEY (`notification_id`) REFERENCES `notifications` (`id`) ON DELETE CASCADE,
    CONSTRAINT `push_deliveries_push_device_id_foreign` FOREIGN KEY (`push_device_id`) REFERENCES `push_devices` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Record this update so future Laravel migrations do not try to recreate the tables.
INSERT INTO `migrations` (`migration`, `batch`)
SELECT '2026_12_28_115709_create_push_devices_table', (SELECT COALESCE(MAX(`batch`), 0) + 1 FROM `migrations`)
WHERE NOT EXISTS (SELECT 1 FROM `migrations` WHERE `migration` = '2026_12_28_115709_create_push_devices_table');

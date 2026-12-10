CREATE TABLE `tourist_otp_challenges` (
    `email` VARCHAR(254) NOT NULL PRIMARY KEY,
    `id` CHAR(36) NOT NULL,
    `code_hash` VARCHAR(64) NOT NULL,
    `attempts` TINYINT UNSIGNED NOT NULL DEFAULT 0,
    `expires_at` DATETIME NOT NULL,
    `last_sent_at` DATETIME NULL,
    `consumed_at` DATETIME NULL,
    `created_at` TIMESTAMP NULL,
    `updated_at` TIMESTAMP NULL,
    UNIQUE KEY `tourist_otp_challenges_id_unique` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE `tourist_sessions` (
    `token_hash` VARCHAR(64) NOT NULL PRIMARY KEY,
    `user_id` BIGINT UNSIGNED NOT NULL,
    `email` VARCHAR(254) NOT NULL,
    `expires_at` DATETIME NOT NULL,
    `created_at` TIMESTAMP NULL,
    `updated_at` TIMESTAMP NULL,
    KEY `tourist_sessions_expires_at_index` (`expires_at`),
    CONSTRAINT `tourist_sessions_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

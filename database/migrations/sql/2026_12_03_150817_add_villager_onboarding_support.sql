-- SETU villager onboarding. MySQL / MariaDB.
-- Prerequisite: existing migrations through 2026_12_03_112734 have run.
-- Apply ONCE. Use this script OR php artisan migrate, never both for this change.
-- Back up the server database first. Resolve duplicate phone values before running.
-- The final statement records this migration so later artisan migrate skips it.
-- MySQL DDL auto-commits; stop on the first error and resolve it before continuing.

ALTER TABLE users MODIFY email VARCHAR(255) NULL;
ALTER TABLE villager_profiles
  ADD CONSTRAINT villager_profiles_phone_unique UNIQUE (phone),
  ADD submission_version INT UNSIGNED NOT NULL DEFAULT 1;

CREATE TABLE villager_otp_challenges (
  phone VARCHAR(10) NOT NULL PRIMARY KEY,
  id CHAR(36) NOT NULL,
  code_hash VARCHAR(64) NOT NULL,
  attempts TINYINT UNSIGNED NOT NULL DEFAULT 0,
  expires_at TIMESTAMP NOT NULL,
  last_sent_at TIMESTAMP NULL,
  consumed_at TIMESTAMP NULL,
  created_at TIMESTAMP NULL,
  updated_at TIMESTAMP NULL,
  UNIQUE KEY villager_otp_challenges_id_unique (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE villager_sessions (
  token_hash VARCHAR(64) NOT NULL PRIMARY KEY,
  phone VARCHAR(10) NOT NULL,
  expires_at TIMESTAMP NOT NULL,
  created_at TIMESTAMP NULL,
  updated_at TIMESTAMP NULL,
  KEY villager_sessions_phone_index (phone),
  KEY villager_sessions_expires_at_index (expires_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE villager_application_reviews (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  villager_profile_id BIGINT UNSIGNED NOT NULL,
  submission_version INT UNSIGNED NOT NULL,
  decision VARCHAR(20) NOT NULL,
  reason TEXT NULL,
  reviewed_by BIGINT UNSIGNED NOT NULL,
  submitted_details JSON NOT NULL,
  created_at TIMESTAMP NOT NULL,
  UNIQUE KEY villager_review_version_unique (villager_profile_id, submission_version),
  CONSTRAINT villager_application_reviews_villager_profile_id_foreign
    FOREIGN KEY (villager_profile_id) REFERENCES villager_profiles(id) ON DELETE RESTRICT,
  CONSTRAINT villager_application_reviews_reviewed_by_foreign
    FOREIGN KEY (reviewed_by) REFERENCES users(id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO migrations (migration, batch)
SELECT '2026_12_03_150817_add_villager_onboarding_support', COALESCE(MAX(batch), 0) + 1 FROM migrations;

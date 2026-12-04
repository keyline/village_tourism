-- Apply AFTER 2026_12_03_154601_add_removal_fields_to_villager_profiles_table.sql.
-- Apply ONCE using this script OR Laravel migrations, not both.
-- Back up first. MySQL DDL auto-commits; stop on any error.
-- Rolling back drops listings and their data; prefer a forward fix on a live server.
CREATE TABLE listings (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  villager_profile_id BIGINT UNSIGNED NOT NULL,
  village_id BIGINT UNSIGNED NOT NULL,
  category_id BIGINT UNSIGNED NOT NULL,
  type VARCHAR(20) NOT NULL,
  title VARCHAR(80) NOT NULL,
  description TEXT NOT NULL,
  price INT UNSIGNED NOT NULL,
  price_unit VARCHAR(16) NOT NULL,
  photos JSON NOT NULL,
  event_date DATETIME NULL,
  event_end_date DATETIME NULL,
  event_venue VARCHAR(160) NULL,
  status VARCHAR(16) NOT NULL DEFAULT 'pending',
  submission_version INT UNSIGNED NOT NULL DEFAULT 1,
  rejection_reason TEXT NULL,
  reviewed_by BIGINT UNSIGNED NULL,
  reviewed_at TIMESTAMP NULL,
  submitted_at TIMESTAMP NULL,
  created_at TIMESTAMP NULL,
  updated_at TIMESTAMP NULL,
  INDEX listings_status_index (status),
  INDEX listings_villager_profile_id_updated_at_id_index (villager_profile_id, updated_at, id),
  CONSTRAINT listings_villager_profile_id_foreign FOREIGN KEY (villager_profile_id) REFERENCES villager_profiles(id) ON DELETE RESTRICT,
  CONSTRAINT listings_village_id_foreign FOREIGN KEY (village_id) REFERENCES villages(id) ON DELETE RESTRICT,
  CONSTRAINT listings_category_id_foreign FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE RESTRICT,
  CONSTRAINT listings_reviewed_by_foreign FOREIGN KEY (reviewed_by) REFERENCES users(id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO migrations (migration, batch)
SELECT '2026_12_04_045400_create_listings_table', COALESCE(MAX(batch), 0) + 1 FROM migrations;

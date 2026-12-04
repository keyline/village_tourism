-- Apply AFTER 2026_12_03_152308_add_submitted_at_to_villager_profiles_table.sql.
-- Apply ONCE using this script OR Laravel migrations, not both.
-- Back up first. MySQL DDL auto-commits; stop on any error.
ALTER TABLE villager_profiles
  ADD deleted_at TIMESTAMP NULL,
  ADD removed_by BIGINT UNSIGNED NULL,
  ADD CONSTRAINT villager_profiles_removed_by_foreign
    FOREIGN KEY (removed_by) REFERENCES users(id) ON DELETE RESTRICT;

INSERT INTO migrations (migration, batch)
SELECT '2026_12_03_154601_add_removal_fields_to_villager_profiles_table', COALESCE(MAX(batch), 0) + 1 FROM migrations;

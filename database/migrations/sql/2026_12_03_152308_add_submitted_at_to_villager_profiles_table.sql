-- Run AFTER 2026_12_03_150817_add_villager_onboarding_support.sql.
-- Apply ONCE using this SQL OR Laravel migrations, not both.
-- MySQL DDL auto-commits. Back up first and stop on any error.
ALTER TABLE villager_profiles ADD submitted_at TIMESTAMP NULL;
UPDATE villager_profiles SET submitted_at = created_at;
INSERT INTO migrations (migration, batch)
SELECT '2026_12_03_152308_add_submitted_at_to_villager_profiles_table', COALESCE(MAX(batch), 0) + 1 FROM migrations;

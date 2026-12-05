-- SETU category soft removal. MySQL / MariaDB.
-- Run AFTER 2026_12_04_074206_add_listing_types_to_categories_table.
-- Apply ONCE using this script OR Laravel migrations, never both.
-- Back up first. MySQL DDL auto-commits; stop on any error.
-- Existing categories, statuses and listing references are preserved.
ALTER TABLE categories
  ADD deleted_at TIMESTAMP NULL,
  ADD removed_by BIGINT UNSIGNED NULL,
  ADD CONSTRAINT categories_removed_by_foreign
    FOREIGN KEY (removed_by) REFERENCES users(id) ON DELETE RESTRICT;

INSERT INTO migrations (migration, batch)
SELECT '2026_12_04_080029_add_removal_fields_to_categories_table', COALESCE(MAX(batch), 0) + 1 FROM migrations;

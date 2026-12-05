-- SETU admin OTP preview fields. MySQL / MariaDB.
-- Run after 2026_12_04_080029_add_removal_fields_to_categories_table,
-- before 2026_12_04_115441_create_states_table.
-- Apply ONCE using SQL scripts OR Laravel migrations, never both.
-- Back up the database first. MySQL DDL auto-commits; stop on any error.
ALTER TABLE users
    ADD admin_otp_code VARCHAR(6) NULL,
    ADD admin_otp_expires_at TIMESTAMP NULL;

INSERT INTO migrations (migration, batch)
SELECT '2026_12_04_085412_add_admin_otp_preview_to_users_table', COALESCE(MAX(batch), 0) + 1 FROM migrations;

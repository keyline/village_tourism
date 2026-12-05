-- SETU category-to-listing-type mapping. MySQL / MariaDB.
-- Run AFTER 2026_12_04_045400_create_listings_table.
-- Back up first. Use this script OR Laravel migrations, never both.
-- Apply once; MySQL DDL auto-commits. Stop on any SQL error.
-- Known categories get defaults; custom categories keep all four types.
-- Types already used by existing listings are preserved. Listings are unchanged.

ALTER TABLE categories ADD listing_types JSON NULL;
UPDATE categories SET listing_types = CASE LOWER(TRIM(name))
  WHEN 'dance' THEN JSON_ARRAY('event', 'service')
  WHEN 'music' THEN JSON_ARRAY('event', 'service')
  WHEN 'handicrafts' THEN JSON_ARRAY('event', 'product')
  WHEN 'food' THEN JSON_ARRAY('event', 'product', 'service')
  WHEN 'homestay' THEN JSON_ARRAY('accommodation')
  WHEN 'guiding' THEN JSON_ARRAY('service')
  ELSE JSON_ARRAY('event', 'product', 'service', 'accommodation')
END;

UPDATE categories AS c
SET listing_types = JSON_ARRAY_APPEND(listing_types, '$', 'event')
WHERE NOT JSON_CONTAINS(listing_types, JSON_QUOTE('event'))
  AND EXISTS (SELECT 1 FROM listings AS l WHERE l.category_id = c.id AND l.type = 'event');

UPDATE categories AS c
SET listing_types = JSON_ARRAY_APPEND(listing_types, '$', 'product')
WHERE NOT JSON_CONTAINS(listing_types, JSON_QUOTE('product'))
  AND EXISTS (SELECT 1 FROM listings AS l WHERE l.category_id = c.id AND l.type = 'product');

UPDATE categories AS c
SET listing_types = JSON_ARRAY_APPEND(listing_types, '$', 'service')
WHERE NOT JSON_CONTAINS(listing_types, JSON_QUOTE('service'))
  AND EXISTS (SELECT 1 FROM listings AS l WHERE l.category_id = c.id AND l.type = 'service');

UPDATE categories AS c
SET listing_types = JSON_ARRAY_APPEND(listing_types, '$', 'accommodation')
WHERE NOT JSON_CONTAINS(listing_types, JSON_QUOTE('accommodation'))
  AND EXISTS (SELECT 1 FROM listings AS l WHERE l.category_id = c.id AND l.type = 'accommodation');

INSERT INTO migrations (migration, batch)
SELECT '2026_12_04_074206_add_listing_types_to_categories_table', COALESCE(MAX(batch), 0) + 1 FROM migrations;

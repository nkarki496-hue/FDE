-- =====================================================================
-- 01  Explore: find your way around a database you've never seen
-- =====================================================================

SHOW DATABASES;                       -- every database on this server
USE meridian_practice;                  -- work inside one of them
SELECT DATABASE();                    -- which one am I in?

SHOW TABLES;                          -- the tables in it

DESCRIBE support_cases;               -- columns, types, NULL allowed?, keys
DESCRIBE human_reviews;

SHOW CREATE TABLE support_cases;      -- the full definition: PK, FK, CHECK constraints, indexes

-- What does one row look like? (one row = the grain)
SELECT * FROM support_cases LIMIT 5;
SELECT * FROM orders        LIMIT 5;
SELECT * FROM issue_records LIMIT 5;
SELECT * FROM human_reviews LIMIT 5;
SELECT * FROM validation_rules;       -- the data contract the pipeline enforced

-- How big is each table?
SELECT COUNT(*) FROM support_cases;
SELECT COUNT(*) FROM human_reviews;

-- Ask MySQL itself about every table (row estimates + size)
SELECT table_name, table_rows, ROUND(data_length / 1024) AS data_kb
FROM information_schema.tables
WHERE table_schema = 'meridian_practice';

-- Every key and constraint in the database
SELECT table_name, constraint_name, constraint_type
FROM information_schema.table_constraints
WHERE table_schema = 'meridian_practice'
ORDER BY table_name, constraint_type;

-- ---------------------------------------------------------------------
-- Your turn
--   1. DESCRIBE orders. Which column can be NULL, and why might that be?
--   2. SHOW CREATE TABLE human_reviews. Find the FOREIGN KEY. What does it point to?
--   3. How many rows does validation_rules have? What is the failure_route of VR-006?
-- ---------------------------------------------------------------------

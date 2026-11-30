-- =====================================================================
-- 07  Build things: CREATE / ALTER TABLE, indexes, EXPLAIN, views
-- =====================================================================
USE meridian_practice;

-- ---------- CREATE + ALTER ----------
DROP TABLE IF EXISTS reviewer_targets;
CREATE TABLE reviewer_targets (
    reviewer_role   VARCHAR(30) PRIMARY KEY,
    target_minutes  INT NOT NULL CHECK (target_minutes > 0)
);
INSERT INTO reviewer_targets VALUES
  ('SUPPORT_AGENT', 10), ('RETURNS_SPECIALIST', 20), ('QUALITY_ANALYST', 30), ('TEAM_LEAD', 15);

ALTER TABLE reviewer_targets ADD COLUMN team VARCHAR(30) NULL;      -- add a column
UPDATE reviewer_targets SET team = 'Operations' WHERE reviewer_role IN ('SUPPORT_AGENT', 'TEAM_LEAD');
UPDATE reviewer_targets SET team = 'Quality'    WHERE team IS NULL;
ALTER TABLE reviewer_targets MODIFY team VARCHAR(30) NOT NULL;     -- tighten it once filled
DESCRIBE reviewer_targets;

-- Use it: who beats their target?
SELECT r.reviewer_role, ROUND(AVG(r.handling_minutes), 1) AS avg_minutes, t.target_minutes
FROM human_reviews r JOIN reviewer_targets t ON t.reviewer_role = r.reviewer_role
GROUP BY r.reviewer_role, t.target_minutes;

-- ---------- Indexes + EXPLAIN ----------
SHOW INDEX FROM support_cases;

-- Without a useful index MySQL reads every row (type = ALL)
EXPLAIN SELECT * FROM support_cases WHERE customer_question = 'Kettle leaks';

-- With an index it jumps straight to the rows (type = ref)
EXPLAIN SELECT * FROM support_cases WHERE review_status = 'PENDING' ORDER BY received_at DESC LIMIT 10;

-- EXPLAIN ANALYZE actually runs the query and shows real timings (MySQL 8.0.18+)
EXPLAIN ANALYZE
SELECT i.issue_type, COUNT(*) FROM issue_records i GROUP BY i.issue_type;

-- Add an index, compare the plan
CREATE INDEX idx_orders_product ON orders (product);
EXPLAIN SELECT COUNT(*) FROM orders WHERE product = 'Air Fryer';
DROP INDEX idx_orders_product ON orders;

-- ---------- Views: save a query under a name ----------
CREATE OR REPLACE VIEW v_case_overview AS
SELECT c.case_id, c.case_type, c.review_status, c.received_at,
       i.issue_type, o.product, o.order_value_inr
FROM support_cases c
JOIN issue_records i ON i.case_id = c.case_id
LEFT JOIN orders  o ON o.order_id = c.order_id;

SELECT * FROM v_case_overview WHERE issue_type = 'DAMAGED_ITEM' LIMIT 10;
SELECT product, COUNT(*) FROM v_case_overview WHERE product IS NOT NULL GROUP BY product ORDER BY 2 DESC LIMIT 5;

-- ---------- Clean up ----------
DROP VIEW IF EXISTS v_case_overview;
DROP TABLE IF EXISTS reviewer_targets;

-- ---------------------------------------------------------------------
-- Your turn
--   1. Create a view v_review_load: reviewer_role, review_events, avg_minutes.
--   2. EXPLAIN a query on human_reviews filtered by triggered_rule_id. Is an index used? Which one?
--   3. Add a column `priority` (HIGH/NORMAL) to my_notes with a CHECK constraint.
-- ---------------------------------------------------------------------

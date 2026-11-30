-- =====================================================================
-- 03  Aggregate and group: COUNT, COUNT(DISTINCT), SUM, AVG, MIN, MAX,
--     GROUP BY, HAVING
-- =====================================================================
USE meridian_practice;

-- One number for the whole table
SELECT COUNT(*)              AS orders,
       SUM(order_value_inr)  AS total_value,
       ROUND(AVG(order_value_inr)) AS avg_value,
       MIN(order_date)       AS first_order,
       MAX(order_date)       AS last_order
FROM orders;

-- COUNT(*) counts rows; COUNT(column) skips NULLs
SELECT COUNT(*) AS all_cases, COUNT(order_id) AS cases_with_an_order
FROM support_cases;

-- GROUP BY: one result row per group
SELECT payment_status, COUNT(*) AS orders
FROM orders
GROUP BY payment_status
ORDER BY orders DESC;

SELECT case_type, review_status, COUNT(*) AS cases
FROM support_cases
GROUP BY case_type, review_status
ORDER BY case_type, cases DESC;

-- HAVING filters GROUPS (after counting). WHERE filters ROWS (before counting).
SELECT issue_type, COUNT(*) AS cases
FROM issue_records
GROUP BY issue_type
HAVING COUNT(*) > 2000
ORDER BY cases DESC;

-- Rows vs distinct things: one case can have several reviews
SELECT reviewer_role,
       COUNT(*)                AS review_events,
       COUNT(DISTINCT case_id) AS distinct_cases,
       ROUND(AVG(handling_minutes), 1) AS avg_minutes
FROM human_reviews
GROUP BY reviewer_role
ORDER BY review_events DESC;

-- WHERE and HAVING together
SELECT product, COUNT(*) AS refunded_orders
FROM orders
WHERE payment_status = 'REFUNDED'          -- rows first
GROUP BY product
HAVING COUNT(*) >= 70                      -- then groups
ORDER BY refunded_orders DESC;

-- ---------------------------------------------------------------------
-- Your turn
--   1. Count orders by payment_status, largest group first.
--   2. Issue types that appear more than 2500 times in issue_records.
--   3. For each triggered_rule_id: review events, distinct cases, average minutes.
--   4. Which product has the highest average order value?
--   5. Why can review_events and distinct_cases differ for the same role?
-- ---------------------------------------------------------------------

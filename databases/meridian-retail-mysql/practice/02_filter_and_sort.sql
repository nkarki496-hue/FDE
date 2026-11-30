-- =====================================================================
-- 02  Filter and sort: WHERE, AND/OR, IN, BETWEEN, LIKE, IS NULL,
--     DISTINCT, ORDER BY, LIMIT
-- =====================================================================
USE meridian_practice;

-- WHERE with one condition
SELECT case_id, received_at, case_type
FROM support_cases
WHERE case_type = 'DAMAGE'
LIMIT 10;

-- AND / OR (use brackets so the meaning is clear)
SELECT case_id, case_type, review_status
FROM support_cases
WHERE review_status = 'PENDING'
  AND (case_type = 'RETURN' OR case_type = 'DAMAGE')
LIMIT 10;

-- IN: same as several ORs
SELECT order_id, payment_status
FROM orders
WHERE payment_status IN ('REFUNDED', 'PARTIALLY_REFUNDED')
LIMIT 10;

-- BETWEEN: inclusive range (works for numbers and dates)
SELECT order_id, product, order_value_inr
FROM orders
WHERE order_value_inr BETWEEN 10000 AND 12000;

SELECT case_id, received_at
FROM support_cases
WHERE received_at BETWEEN '2026-09-01' AND '2026-09-01 23:59:59';

-- LIKE: pattern match ( % = anything, _ = one character )
SELECT case_id, customer_question
FROM support_cases
WHERE customer_question LIKE '%refund%'
LIMIT 10;

-- IS NULL: "= NULL" never works, because NULL means "unknown"
SELECT COUNT(*) FROM support_cases WHERE order_id IS NULL;
SELECT COUNT(*) FROM support_cases WHERE order_id = NULL;      -- always 0. Try it!
SELECT COUNT(*) FROM orders        WHERE delivery_date IS NULL;

-- DISTINCT: which values exist?
SELECT DISTINCT case_type FROM support_cases;
SELECT DISTINCT reviewer_role, decision FROM human_reviews ORDER BY reviewer_role;

-- ORDER BY + LIMIT: top-N
SELECT order_id, product, order_value_inr
FROM orders
ORDER BY order_value_inr DESC, order_id
LIMIT 10;

-- ---------------------------------------------------------------------
-- Your turn
--   1. The ten most recently received PENDING support cases.
--   2. All DAMAGE cases where the customer_question mentions "broken".
--   3. Orders placed in August 2026 that were never delivered.
--   4. Every distinct product, alphabetically.
-- ---------------------------------------------------------------------

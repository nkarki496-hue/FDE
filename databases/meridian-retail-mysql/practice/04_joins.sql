-- =====================================================================
-- 04  Joins: combine tables through their keys
-- =====================================================================
USE meridian_practice;

-- INNER JOIN: only rows that match on both sides
SELECT c.case_id, c.case_type, i.issue_type, i.evidence_status
FROM support_cases AS c
JOIN issue_records AS i ON i.case_id = c.case_id
LIMIT 10;

-- Three tables: case -> its order, plus its issue
SELECT c.case_id, o.product, o.order_value_inr, i.issue_type
FROM support_cases AS c
JOIN orders        AS o ON o.order_id = c.order_id
JOIN issue_records AS i ON i.case_id  = c.case_id
WHERE c.case_type = 'DAMAGE'
LIMIT 10;

-- Compare: INNER JOIN drops GENERAL cases that have no order...
SELECT COUNT(*) FROM support_cases c JOIN orders o ON o.order_id = c.order_id;
-- ...LEFT JOIN keeps every case, with NULLs where there is no order
SELECT COUNT(*) FROM support_cases c LEFT JOIN orders o ON o.order_id = c.order_id;

-- Join + group: which issue types are most often sent to a human?
SELECT i.issue_type, COUNT(DISTINCT r.case_id) AS cases_reviewed
FROM human_reviews AS r
JOIN issue_records AS i ON i.case_id = r.case_id
GROUP BY i.issue_type
ORDER BY cases_reviewed DESC;

-- Anti-join: cases that were NEVER reviewed (LEFT JOIN + IS NULL)
SELECT COUNT(*) AS never_reviewed
FROM support_cases AS c
LEFT JOIN human_reviews AS r ON r.case_id = c.case_id
WHERE r.case_id IS NULL;

-- Same question with NOT EXISTS (often clearer)
SELECT COUNT(*) AS never_reviewed
FROM support_cases AS c
WHERE NOT EXISTS (SELECT 1 FROM human_reviews r WHERE r.case_id = c.case_id);

-- The VR-006 story: the two delivery dates that disagreed, side by side
SELECT r.review_id, c.case_id, o.delivery_date AS orders_says,
       i.reported_delivery_date AS customer_says, r.decision
FROM human_reviews AS r
JOIN support_cases AS c ON c.case_id = r.case_id
JOIN orders        AS o ON o.order_id = c.order_id
JOIN issue_records AS i ON i.case_id  = c.case_id
WHERE r.triggered_rule_id = 'VR-006'
LIMIT 10;

-- Join fan-out trap: joining one-to-many multiplies rows
SELECT COUNT(*) AS cases FROM support_cases;
SELECT COUNT(*) AS rows_after_join
FROM support_cases c LEFT JOIN human_reviews r ON r.case_id = c.case_id;   -- more rows than cases!

-- ---------------------------------------------------------------------
-- Your turn
--   1. Review events where triggered_rule_id = 'VR-006': review_id, case_id, decision, reviewed_at.
--   2. Add the issue_type to that list. Which table did you need, and why?
--   3. Total order value of all cases whose final decision was REJECTED.
--   4. Products that have DAMAGE cases but no RETURN cases.
-- ---------------------------------------------------------------------

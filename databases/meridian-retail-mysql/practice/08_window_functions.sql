-- =====================================================================
-- 08  Window functions: rankings, running totals, "previous row"
--     (they keep every row, unlike GROUP BY)
-- =====================================================================
USE meridian_practice;

-- ROW_NUMBER: number the reviews of each case in time order
SELECT case_id, review_id, reviewer_role, decision, reviewed_at,
       ROW_NUMBER() OVER (PARTITION BY case_id ORDER BY reviewed_at) AS review_no
FROM human_reviews
WHERE case_id IN (SELECT case_id FROM human_reviews GROUP BY case_id HAVING COUNT(*) = 3)
ORDER BY case_id, review_no
LIMIT 15;

-- The FINAL decision per case = the last review (a very common pattern)
WITH ranked AS (
  SELECT case_id, decision, reviewed_at,
         ROW_NUMBER() OVER (PARTITION BY case_id ORDER BY reviewed_at DESC) AS rn
  FROM human_reviews
)
SELECT decision, COUNT(*) AS cases
FROM ranked
WHERE rn = 1
GROUP BY decision;

-- RANK: most expensive order per product
WITH ranked AS (
  SELECT product, order_id, order_value_inr,
         RANK() OVER (PARTITION BY product ORDER BY order_value_inr DESC) AS rnk
  FROM orders
)
SELECT * FROM ranked WHERE rnk = 1 ORDER BY order_value_inr DESC;

-- Running total: cases received per day, and cumulative
WITH daily AS (
  SELECT DATE(received_at) AS day, COUNT(*) AS cases
  FROM support_cases
  GROUP BY DATE(received_at)
)
SELECT day, cases,
       SUM(cases) OVER (ORDER BY day) AS cumulative_cases
FROM daily
ORDER BY day
LIMIT 20;

-- LAG: time between one review and the previous one on the same case
SELECT case_id, review_id, reviewed_at,
       TIMESTAMPDIFF(MINUTE,
         LAG(reviewed_at) OVER (PARTITION BY case_id ORDER BY reviewed_at),
         reviewed_at) AS minutes_since_previous_review
FROM human_reviews
ORDER BY case_id, reviewed_at
LIMIT 15;

-- ---------------------------------------------------------------------
-- Your turn
--   1. For each reviewer_role, rank issue types by how many cases they reviewed.
--   2. The first review of every case: which role usually does it?
--   3. A 7-day moving average of cases received per day.
-- ---------------------------------------------------------------------

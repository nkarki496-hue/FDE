-- =====================================================================
-- From business questions to SQL evidence
-- Write your query under each task, run it, and note the answer.
-- Commands you need: SELECT, WHERE, ORDER BY, LIMIT, COUNT, DISTINCT,
--                    AVG, GROUP BY, HAVING
-- =====================================================================
USE annapurna;


-- Task 1
-- Return the ten most recently received PENDING support tickets.
-- (columns: ticket_id, received_at, ticket_type, customer_message)



-- Task 2
-- Count orders by payment_status and sort the largest group first.



-- Task 3
-- Return issue types that appear more than 2500 times in issue_records.
-- Hint: a condition on a COUNT needs HAVING, not WHERE.



-- Task 4
-- For each reviewer_role, show:
--   * the number of review events
--   * the number of DISTINCT tickets reviewed
--   * the average handling_minutes (rounded to 1 decimal)
-- Why can the first two numbers differ?



-- Task 5
-- Return review_id, ticket_id, decision and reviewed_at for every review
-- event where triggered_rule_id = 'H1' (delivery dates disagreed).



-- Task 6 (one sentence, no SQL)
-- Why can't Task 5 tell you the issue_type of those tickets without
-- touching a second table?
--
-- Answer:
--

-- =====================================================================
-- Warm-up: get to know the database before answering questions.
-- Run one statement at a time (in Adminer: paste into "SQL command").
-- =====================================================================
USE annapurna;

SHOW TABLES;

-- What columns does each table have? (attributes)
DESCRIBE support_tickets;
DESCRIBE orders;
DESCRIBE issue_records;
DESCRIBE human_reviews;

-- Look at a few rows (one row = one record = the grain)
SELECT * FROM support_tickets LIMIT 10;
SELECT * FROM human_reviews   LIMIT 10;

-- How big is each table?
SELECT COUNT(*) FROM support_tickets;
SELECT COUNT(*) FROM human_reviews;

-- WHERE: only REFUND tickets
SELECT ticket_id, received_at, customer_message
FROM support_tickets
WHERE ticket_type = 'REFUND'
LIMIT 10;

-- DISTINCT: which values exist in a column?
SELECT DISTINCT ticket_status FROM support_tickets;
SELECT DISTINCT reviewer_role FROM human_reviews;

-- LIKE: messages that mention "cold"
SELECT ticket_id, customer_message
FROM support_tickets
WHERE customer_message LIKE '%cold%'
LIMIT 10;

-- ORDER BY: most expensive orders first
SELECT order_id, restaurant, order_value_inr
FROM orders
ORDER BY order_value_inr DESC
LIMIT 10;

-- Primary key in action: this returns exactly ONE row
SELECT * FROM support_tickets WHERE ticket_id = 'TK-000042';

-- ...but order_id is NOT unique in support_tickets (one order, many tickets)
SELECT order_id, COUNT(*) AS tickets
FROM support_tickets
WHERE order_id IS NOT NULL
GROUP BY order_id
HAVING COUNT(*) > 1
ORDER BY tickets DESC
LIMIT 5;

-- =====================================================================
-- Load the CSV files from /seed into the tables.
-- Parents first (orders), then children, so every FOREIGN KEY finds its row.
-- Empty CSV values become NULL via NULLIF.
-- =====================================================================
USE annapurna;

LOAD DATA INFILE '/seed/annapurna/orders.csv'
INTO TABLE orders
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(order_id, restaurant, city, order_placed_at, @delivered_date, order_status, payment_status, order_value_inr)
SET delivered_date = NULLIF(@delivered_date, '');

LOAD DATA INFILE '/seed/annapurna/support_tickets.csv'
INTO TABLE support_tickets
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(ticket_id, @order_id, received_at, ticket_type, ticket_status, customer_message)
SET order_id = NULLIF(@order_id, '');

LOAD DATA INFILE '/seed/annapurna/issue_records.csv'
INTO TABLE issue_records
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(ticket_id, issue_type, @reported)
SET customer_reported_delivery_date = NULLIF(@reported, '');

LOAD DATA INFILE '/seed/annapurna/human_reviews.csv'
INTO TABLE human_reviews
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(review_id, ticket_id, reviewer, reviewer_role, triggered_rule_id, decision, handling_minutes, reviewed_at);

-- Quick proof the load worked (shows in the container log on first start)
SELECT 'orders' AS table_name, COUNT(*) AS row_count FROM orders
UNION ALL SELECT 'support_tickets', COUNT(*) FROM support_tickets
UNION ALL SELECT 'issue_records',   COUNT(*) FROM issue_records
UNION ALL SELECT 'human_reviews',   COUNT(*) FROM human_reviews;

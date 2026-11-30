-- =====================================================================
-- Load the trusted CSVs. Parents before children so every FOREIGN KEY
-- finds its row. Empty values become NULL via NULLIF.
-- =====================================================================
USE meridian_practice;

LOAD DATA INFILE '/seed/meridian/validation_rules.csv' INTO TABLE validation_rules
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES
(rule_id, applies_to_file, field_name, rule_type, condition_text, failure_route, reason, enabled);

LOAD DATA INFILE '/seed/meridian/orders.csv' INTO TABLE orders
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES
(order_id, product, order_date, @delivery_date, payment_status, order_value_inr, extract_generated_at)
SET delivery_date = NULLIF(@delivery_date, '');

LOAD DATA INFILE '/seed/meridian/support_cases.csv' INTO TABLE support_cases
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES
(case_id, @order_id, received_at, customer_question, case_type, review_status, extract_generated_at)
SET order_id = NULLIF(@order_id, '');

LOAD DATA INFILE '/seed/meridian/issue_records.csv' INTO TABLE issue_records
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES
(case_id, issue_type, issue_details, @reported, evidence_status, extract_generated_at)
SET reported_delivery_date = NULLIF(@reported, '');

LOAD DATA INFILE '/seed/meridian/human_reviews.csv' INTO TABLE human_reviews
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES
(review_id, case_id, reviewer_role, decision, decision_reason, triggered_rule_id, handling_minutes, reviewed_at, extract_generated_at);

SELECT 'orders' AS table_name, COUNT(*) AS row_count FROM orders
UNION ALL SELECT 'support_cases',    COUNT(*) FROM support_cases
UNION ALL SELECT 'issue_records',    COUNT(*) FROM issue_records
UNION ALL SELECT 'human_reviews',    COUNT(*) FROM human_reviews
UNION ALL SELECT 'validation_rules', COUNT(*) FROM validation_rules;

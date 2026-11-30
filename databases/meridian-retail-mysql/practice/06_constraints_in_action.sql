-- =====================================================================
-- 06  Constraints in action: watch the database REFUSE bad data
-- ---------------------------------------------------------------------
-- Every statement below is SUPPOSED to fail. Run them one at a time
-- and read the error. These are the pipeline's rules, enforced by MySQL.
-- =====================================================================
USE meridian_practice;

-- PRIMARY KEY: duplicate case_id                           -> Error 1062 Duplicate entry
INSERT INTO support_cases (case_id, order_id, received_at, customer_question, case_type, review_status, extract_generated_at)
VALUES ('MCS-10001', NULL, NOW(), 'duplicate test', 'GENERAL', 'PENDING', NOW());

-- NOT NULL: a case without an ID                           -> Error 1048 cannot be null
INSERT INTO support_cases (case_id, order_id, received_at, customer_question, case_type, review_status, extract_generated_at)
VALUES (NULL, NULL, NOW(), 'no id', 'GENERAL', 'PENDING', NOW());

-- FOREIGN KEY: case pointing at an order that doesn't exist -> Error 1452
INSERT INTO support_cases (case_id, order_id, received_at, customer_question, case_type, review_status, extract_generated_at)
VALUES ('MCS-88888', 'MO-00000', NOW(), 'orphan test', 'RETURN', 'PENDING', NOW());

-- CHECK (VR-004): review_status outside the agreed list   -> Error 3819 chk_review_status
INSERT INTO support_cases (case_id, order_id, received_at, customer_question, case_type, review_status, extract_generated_at)
VALUES ('MCS-88889', NULL, NOW(), 'status test', 'GENERAL', 'ESCALATED', NOW());

-- CHECK (VR-003): a RETURN case without an order           -> Error 3819 chk_order_needed
INSERT INTO support_cases (case_id, order_id, received_at, customer_question, case_type, review_status, extract_generated_at)
VALUES ('MCS-88890', NULL, NOW(), 'no order', 'RETURN', 'PENDING', NOW());

-- CHECK: delivered before it was ordered                   -> Error 3819 chk_delivery_after_order
UPDATE orders SET delivery_date = '2026-01-01' WHERE order_id = 'MO-20001';

-- Invalid date (VR-005): MySQL won't store 30 February     -> Error 1292 Incorrect date value
UPDATE orders SET delivery_date = '2026-02-30' WHERE order_id = 'MO-20001';

-- FOREIGN KEY again: deleting a parent that has children   -> Error 1451
DELETE FROM orders WHERE order_id = (SELECT order_id FROM (SELECT order_id FROM support_cases WHERE order_id IS NOT NULL LIMIT 1) AS x);

-- Prove nothing slipped in
SELECT COUNT(*) AS should_be_0 FROM support_cases WHERE case_id LIKE 'MCS-8888%';

-- ---------------------------------------------------------------------
-- Your turn
--   1. Try to insert a human_reviews row with handling_minutes = 0. Which constraint stops it?
--   2. Try a decision of 'MAYBE'. What's the error number?
--   3. Which pipeline rule (VR-00x) would NOT be possible to enforce with a CHECK constraint? Why?
-- ---------------------------------------------------------------------

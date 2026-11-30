-- =====================================================================
-- STEP 4: TRUSTED (PUBLISHED) TABLES
-- ---------------------------------------------------------------------
-- Only rows that passed every rule AND are not waiting for a human.
-- We keep separate tables per entity (tickets, orders, reviews) instead of
-- one big joined table: each table keeps ONE clear grain, so counts stay
-- honest and queries stay fast.
-- =====================================================================

DROP TABLE IF EXISTS trusted_tickets;
CREATE TABLE trusted_tickets AS
SELECT t.run_id, t.ticket_id, t.order_id, t.created_at, t.customer_message,
       t.ticket_type, t.ticket_status,
       i.issue_type                       -- issue_type drives the final analysis
FROM stg_support_tickets t
LEFT JOIN stg_issues i ON i.ticket_id = t.ticket_id
WHERE NOT EXISTS (SELECT 1 FROM rejected_records r
                  WHERE r.entity = 'ticket' AND r.source_row = t.source_row)
  AND NOT EXISTS (SELECT 1 FROM human_review_queue h
                  WHERE h.ticket_source_row = t.source_row);

DROP TABLE IF EXISTS trusted_orders;
CREATE TABLE trusted_orders AS
SELECT o.run_id, o.order_id, o.restaurant, o.order_status, o.delivered_date
FROM stg_orders o
WHERE NOT EXISTS (SELECT 1 FROM rejected_records r
                  WHERE r.entity = 'order' AND r.source_row = o.source_row);

-- One ticket can have MANY reviews (review_id gives accountability:
-- who reviewed, when, with what decision).
DROP TABLE IF EXISTS trusted_human_reviews;
CREATE TABLE trusted_human_reviews AS
SELECT v.run_id, v.review_id, v.ticket_id, v.reviewer, v.review_status, v.reviewed_at
FROM stg_human_reviews v
WHERE NOT EXISTS (SELECT 1 FROM rejected_records r
                  WHERE r.entity = 'review' AND r.source_row = v.source_row)
  AND v.ticket_id IN (SELECT ticket_id FROM trusted_tickets);

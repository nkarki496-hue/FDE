-- =====================================================================
-- STEP 2: STAGING  ("same rows, tidied up — nothing removed")
-- ---------------------------------------------------------------------
-- * Trim spaces, turn empty strings into NULL, upper-case the codes.
-- * Only the CURRENT run is read (join to run_context).
-- * Still no rows are dropped. Dropping is the rule book's job, and every
--   drop must be written down with a reason.
-- =====================================================================

DROP VIEW IF EXISTS stg_support_tickets;
CREATE VIEW stg_support_tickets AS
SELECT r.run_id, r.source_file, r.source_row,
       NULLIF(TRIM(r.ticket_id), '')                AS ticket_id,
       NULLIF(TRIM(r.order_id), '')                 AS order_id,
       NULLIF(TRIM(r.created_at), '')               AS created_at,
       NULLIF(TRIM(r.customer_message), '')         AS customer_message,
       UPPER(NULLIF(TRIM(r.ticket_type), ''))       AS ticket_type,
       UPPER(NULLIF(TRIM(r.ticket_status), ''))     AS ticket_status
FROM raw_support_tickets r
JOIN run_context c ON c.run_id = r.run_id;

DROP VIEW IF EXISTS stg_orders;
CREATE VIEW stg_orders AS
SELECT r.run_id, r.source_file, r.source_row,
       NULLIF(TRIM(r.order_id), '')                 AS order_id,
       NULLIF(TRIM(r.restaurant), '')               AS restaurant,
       UPPER(NULLIF(TRIM(r.order_status), ''))      AS order_status,
       NULLIF(TRIM(r.delivered_date), '')           AS delivered_date
FROM raw_orders r
JOIN run_context c ON c.run_id = r.run_id;

DROP VIEW IF EXISTS stg_issues;
CREATE VIEW stg_issues AS
SELECT r.run_id, r.source_file, r.source_row,
       NULLIF(TRIM(r.ticket_id), '')                          AS ticket_id,
       UPPER(NULLIF(TRIM(r.issue_type), ''))                  AS issue_type,
       NULLIF(TRIM(r.customer_reported_delivery_date), '')    AS customer_reported_delivery_date
FROM raw_issues r
JOIN run_context c ON c.run_id = r.run_id;

DROP VIEW IF EXISTS stg_human_reviews;
CREATE VIEW stg_human_reviews AS
SELECT r.run_id, r.source_file, r.source_row,
       NULLIF(TRIM(r.review_id), '')                AS review_id,
       NULLIF(TRIM(r.ticket_id), '')                AS ticket_id,
       NULLIF(TRIM(r.reviewer), '')                 AS reviewer,
       UPPER(NULLIF(TRIM(r.review_status), ''))     AS review_status,
       NULLIF(TRIM(r.reviewed_at), '')              AS reviewed_at
FROM raw_human_reviews r
JOIN run_context c ON c.run_id = r.run_id;

DROP VIEW IF EXISTS stg_file_manifest;
CREATE VIEW stg_file_manifest AS
SELECT r.run_id,
       TRIM(r.file_name)                 AS file_name,
       TRIM(r.exported_at)               AS exported_at,
       CAST(TRIM(r.row_count) AS INTEGER) AS expected_rows
FROM raw_file_manifest r
JOIN run_context c ON c.run_id = r.run_id;

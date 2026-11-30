-- =====================================================================
-- STEP 1: RAW LANDING  ("land everything exactly as received")
-- ---------------------------------------------------------------------
-- * Every column is TEXT. We do NOT fix, cast or drop anything here.
-- * Each row remembers where it came from: source_file + source_row.
--   That is how a rejected row can later be shown "with its row number".
-- * run_id tags every load. The runner deletes this run_id's rows before
--   inserting again, so running the same files twice gives the SAME
--   result (idempotency) instead of doubling the counts.
-- =====================================================================

CREATE TABLE IF NOT EXISTS run_context (
    run_id  TEXT PRIMARY KEY,
    run_at  TEXT NOT NULL            -- pipeline start time, used for freshness
);

CREATE TABLE IF NOT EXISTS raw_file_manifest (
    run_id TEXT, source_file TEXT, source_row INTEGER,
    file_name TEXT, exported_at TEXT, row_count TEXT
);

CREATE TABLE IF NOT EXISTS raw_support_tickets (
    run_id TEXT, source_file TEXT, source_row INTEGER,
    ticket_id TEXT, order_id TEXT, created_at TEXT,
    customer_message TEXT, ticket_type TEXT, ticket_status TEXT
);

CREATE TABLE IF NOT EXISTS raw_orders (
    run_id TEXT, source_file TEXT, source_row INTEGER,
    order_id TEXT, restaurant TEXT, order_status TEXT, delivered_date TEXT
);

CREATE TABLE IF NOT EXISTS raw_issues (
    run_id TEXT, source_file TEXT, source_row INTEGER,
    ticket_id TEXT, issue_type TEXT, customer_reported_delivery_date TEXT
);

CREATE TABLE IF NOT EXISTS raw_human_reviews (
    run_id TEXT, source_file TEXT, source_row INTEGER,
    review_id TEXT, ticket_id TEXT, reviewer TEXT,
    review_status TEXT, reviewed_at TEXT
);

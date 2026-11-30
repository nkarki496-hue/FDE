-- =====================================================================
-- STEP 3: THE RULE BOOK  ("which rows can we trust?")
-- ---------------------------------------------------------------------
-- Grain: ONE ROW in support_tickets = ONE SUPPORT TICKET.
-- Keys : ticket_id names one ticket; order_id links the ticket to its order.
--
-- A GOOD ticket:
--   R1  has a ticket_id                          (never invent one)
--   R2  ...and that ticket_id appears only once  (else reject ALL copies)
--   R3  is linked to an order if it is about a purchase
--       (REFUND / MISSING_ITEM / LATE_DELIVERY need order_id; GENERAL doesn't)
--   R4  uses a ticket_type we recognise
--   R5  uses a ticket_status we recognise
--   R6  has a real created_at timestamp
--   R7  points to an order that actually exists in orders.csv
--   R8  its order has a real delivered_date (YYYY-MM-DD)
--       -> bad date rejects the ORDER row AND every ticket linked to it
--   R9  review_status must be PENDING / APPROVED / REJECTED
--       -> outside the list = REJECT the review row + ask the client
--          "should the CONTRACT change?"
--
-- REJECT        = a value is outside the rule book.
-- HUMAN_REVIEW  = values are inside the rule book but the sources DISAGREE
--   H1  orders.delivered_date <> issues.customer_reported_delivery_date
--       -> nobody has said which system owns delivery date, so keep BOTH
--          values with their sources and let a person decide.
--
-- Nothing is deleted. Every rejected row stays visible in rejected_records
-- with its file, row number, rule and reason.
-- =====================================================================

DROP TABLE IF EXISTS rejected_records;
CREATE TABLE rejected_records (
    run_id      TEXT,
    entity      TEXT,      -- ticket / order / review
    record_key  TEXT,      -- ticket_id / order_id / review_id (may be NULL)
    source_file TEXT,
    source_row  INTEGER,
    rule_id     TEXT,
    reason      TEXT,
    bad_value   TEXT
);

-- R1: ticket_id must be PRESENT -------------------------------------------
INSERT INTO rejected_records
SELECT run_id, 'ticket', NULL, source_file, source_row,
       'R1_TICKET_ID_PRESENT',
       'ticket_id is missing - row kept with its row number, no ID invented',
       NULL
FROM stg_support_tickets
WHERE ticket_id IS NULL;

-- R2: ticket_id must be UNIQUE in this delivery -> reject ALL copies ------
INSERT INTO rejected_records
SELECT t.run_id, 'ticket', t.ticket_id, t.source_file, t.source_row,
       'R2_TICKET_ID_UNIQUE',
       'ticket_id appears ' || d.copies || ' times in this delivery - all copies rejected',
       t.ticket_id
FROM stg_support_tickets t
JOIN (SELECT ticket_id, COUNT(*) AS copies
      FROM stg_support_tickets
      WHERE ticket_id IS NOT NULL
      GROUP BY ticket_id
      HAVING COUNT(*) > 1) d
  ON d.ticket_id = t.ticket_id;

-- R3: purchase tickets need an order_id -----------------------------------
INSERT INTO rejected_records
SELECT run_id, 'ticket', ticket_id, source_file, source_row,
       'R3_ORDER_ID_REQUIRED',
       ticket_type || ' ticket has no order_id (only GENERAL tickets may skip it)',
       NULL
FROM stg_support_tickets
WHERE ticket_type IN ('REFUND', 'MISSING_ITEM', 'LATE_DELIVERY')
  AND order_id IS NULL;

-- R4: recognised ticket_type ----------------------------------------------
INSERT INTO rejected_records
SELECT run_id, 'ticket', ticket_id, source_file, source_row,
       'R4_TICKET_TYPE_KNOWN',
       'ticket_type is outside the rule book',
       ticket_type
FROM stg_support_tickets
WHERE ticket_type IS NULL
   OR ticket_type NOT IN ('REFUND', 'MISSING_ITEM', 'LATE_DELIVERY', 'GENERAL');

-- R5: recognised ticket_status --------------------------------------------
INSERT INTO rejected_records
SELECT run_id, 'ticket', ticket_id, source_file, source_row,
       'R5_TICKET_STATUS_KNOWN',
       'ticket_status is outside the rule book - ask client if the CONTRACT should change',
       ticket_status
FROM stg_support_tickets
WHERE ticket_status IS NULL
   OR ticket_status NOT IN ('OPEN', 'PENDING', 'CLOSED');

-- R6: created_at must be a real timestamp (YYYY-MM-DDTHH:MM:SSZ) ----------
INSERT INTO rejected_records
SELECT run_id, 'ticket', ticket_id, source_file, source_row,
       'R6_CREATED_AT_VALID',
       'created_at is not a real date/time',
       created_at
FROM stg_support_tickets
WHERE created_at IS NULL
   OR created_at NOT GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z'
   OR date(substr(created_at, 1, 10)) IS NOT substr(created_at, 1, 10);  -- catches 2026-11-31

-- R7: the linked order must exist -----------------------------------------
INSERT INTO rejected_records
SELECT t.run_id, 'ticket', t.ticket_id, t.source_file, t.source_row,
       'R7_ORDER_EXISTS',
       'order_id not found in orders.csv',
       t.order_id
FROM stg_support_tickets t
WHERE t.order_id IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM stg_orders o WHERE o.order_id = t.order_id);

-- R8a: delivered_date must be a real YYYY-MM-DD date -> reject ORDER row ---
INSERT INTO rejected_records
SELECT run_id, 'order', order_id, source_file, source_row,
       'R8_DELIVERED_DATE_VALID',
       'delivered_date is not a real date in YYYY-MM-DD format',
       delivered_date
FROM stg_orders
WHERE delivered_date IS NULL
   OR delivered_date NOT GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'
   OR date(delivered_date) IS NOT delivered_date;

-- R8b: ...and reject every ticket linked to that bad order ----------------
INSERT INTO rejected_records
SELECT t.run_id, 'ticket', t.ticket_id, t.source_file, t.source_row,
       'R8_DELIVERED_DATE_VALID',
       'linked order ' || t.order_id || ' was rejected for an invalid delivered_date',
       r.bad_value
FROM stg_support_tickets t
JOIN rejected_records r
  ON r.entity = 'order' AND r.rule_id = 'R8_DELIVERED_DATE_VALID'
 AND r.record_key = t.order_id;

-- R9: review_status must be in the rule book -> reject the REVIEW row -----
INSERT INTO rejected_records
SELECT run_id, 'review', review_id, source_file, source_row,
       'R9_REVIEW_STATUS_KNOWN',
       'review_status outside PENDING/APPROVED/REJECTED - ask client: should the CONTRACT change?',
       review_status
FROM stg_human_reviews
WHERE review_status IS NULL
   OR review_status NOT IN ('PENDING', 'APPROVED', 'REJECTED');

-- ---------------------------------------------------------------------
-- HUMAN_REVIEW queue: sources disagree, both values are valid
-- ---------------------------------------------------------------------
DROP TABLE IF EXISTS human_review_queue;
CREATE TABLE human_review_queue AS
SELECT t.run_id,
       t.ticket_id,
       t.order_id,
       t.source_row                         AS ticket_source_row,
       'H1_DELIVERY_DATE_CONFLICT'          AS check_id,
       o.delivered_date                     AS value_from_orders_csv,
       i.customer_reported_delivery_date    AS value_from_issues_csv,
       'orders.csv and issues.csv disagree on delivery date; no agreed source of truth - a person must decide'
                                            AS reason
FROM stg_support_tickets t
JOIN stg_orders o ON o.order_id  = t.order_id
JOIN stg_issues i ON i.ticket_id = t.ticket_id
WHERE i.customer_reported_delivery_date IS NOT NULL
  AND o.delivered_date <> i.customer_reported_delivery_date
  -- only tickets that passed every REJECT rule land here
  AND NOT EXISTS (SELECT 1 FROM rejected_records r
                  WHERE r.entity = 'ticket' AND r.source_row = t.source_row);

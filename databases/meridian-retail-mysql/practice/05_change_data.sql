-- =====================================================================
-- 05  Change data safely: INSERT, UPDATE, DELETE inside transactions
-- ---------------------------------------------------------------------
-- START TRANSACTION ... ROLLBACK  = try it, then undo it
-- START TRANSACTION ... COMMIT    = make it permanent
-- (Messed up anyway? bash databases/meridian-retail-mysql/reset.sh)
-- =====================================================================
USE meridian_practice;

-- ---------- INSERT, then undo it ----------
START TRANSACTION;

INSERT INTO orders (order_id, product, order_date, delivery_date, payment_status, order_value_inr, extract_generated_at)
VALUES ('MO-99999', 'Test Kettle', '2026-09-10', '2026-09-12', 'PAID', 1499, NOW());

INSERT INTO support_cases (case_id, order_id, received_at, customer_question, case_type, review_status, extract_generated_at)
VALUES ('MCS-99999', 'MO-99999', '2026-09-13 10:00:00', 'Kettle leaks', 'DAMAGE', 'PENDING', NOW());

SELECT * FROM support_cases WHERE case_id = 'MCS-99999';   -- visible inside the transaction

ROLLBACK;

SELECT * FROM support_cases WHERE case_id = 'MCS-99999';   -- gone: nothing was saved

-- ---------- UPDATE: always SELECT first, to see what you'll change ----------
START TRANSACTION;

SELECT case_id, review_status FROM support_cases
WHERE case_type = 'GENERAL' AND review_status = 'PENDING';

UPDATE support_cases
SET review_status = 'APPROVED'
WHERE case_type = 'GENERAL' AND review_status = 'PENDING';

SELECT ROW_COUNT() AS rows_changed;                       -- how many rows did that touch?

ROLLBACK;

-- ---------- DELETE: children before parents (foreign keys!) ----------
START TRANSACTION;

DELETE FROM human_reviews WHERE case_id = 'MCS-10001';
DELETE FROM issue_records WHERE case_id = 'MCS-10001';
DELETE FROM support_cases WHERE case_id = 'MCS-10001';
SELECT COUNT(*) FROM support_cases WHERE case_id = 'MCS-10001';   -- 0

ROLLBACK;
SELECT COUNT(*) FROM support_cases WHERE case_id = 'MCS-10001';   -- back to 1

-- ---------- COMMIT for real, on your own scratch table ----------
CREATE TABLE IF NOT EXISTS my_notes (
    note_id    INT AUTO_INCREMENT PRIMARY KEY,
    case_id    VARCHAR(12) NOT NULL,
    note       VARCHAR(255) NOT NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_note_case FOREIGN KEY (case_id) REFERENCES support_cases (case_id)
);

START TRANSACTION;
INSERT INTO my_notes (case_id, note) VALUES ('MCS-10002', 'Customer called twice');
INSERT INTO my_notes (case_id, note) VALUES ('MCS-10003', 'Photo looks genuine');
COMMIT;

SELECT * FROM my_notes;

-- ---------------------------------------------------------------------
-- Your turn
--   1. In a transaction, mark every PENDING case received before 2026-07-01 as REJECTED.
--      How many rows changed? Then ROLLBACK.
--   2. Add a note to my_notes for case MCS-10010 and COMMIT it.
--   3. What happens if you DELETE a support case that still has reviews? Try it (in a transaction).
-- ---------------------------------------------------------------------

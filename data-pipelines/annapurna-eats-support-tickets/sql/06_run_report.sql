-- =====================================================================
-- STEP 6: RUN REPORT  ("proof of what happened in between")
-- ---------------------------------------------------------------------
-- What was received, what was published, what was held back, and
-- whether the result is safe for the stated question.
-- =====================================================================

-- 6a. Reconciliation: every received ticket row must end up in exactly
--     one bucket. received = published + rejected + held_for_review
DROP TABLE IF EXISTS report_reconciliation;
CREATE TABLE report_reconciliation AS
WITH buckets AS (
    SELECT
      (SELECT COUNT(*) FROM stg_support_tickets)                                   AS received,
      (SELECT COUNT(*) FROM trusted_tickets)                                       AS published,
      (SELECT COUNT(DISTINCT source_row) FROM rejected_records WHERE entity='ticket') AS rejected,
      (SELECT COUNT(*) FROM human_review_queue)                                    AS held_for_review
)
SELECT received, published, rejected, held_for_review,
       CASE WHEN received = published + rejected + held_for_review
            THEN 'OK - every row accounted for'
            ELSE 'MISMATCH - investigate before publishing' END AS reconciliation
FROM buckets;

-- 6b. Freshness + completeness per file
DROP TABLE IF EXISTS report_file_health;
CREATE TABLE report_file_health AS
WITH loaded AS (
    SELECT 'support_tickets.csv' AS file_name, COUNT(*) AS loaded_rows FROM stg_support_tickets
    UNION ALL SELECT 'orders.csv',        COUNT(*) FROM stg_orders
    UNION ALL SELECT 'issues.csv',        COUNT(*) FROM stg_issues
    UNION ALL SELECT 'human_reviews.csv', COUNT(*) FROM stg_human_reviews
)
SELECT m.file_name,
       m.exported_at,
       ROUND((julianday(c.run_at) - julianday(m.exported_at)) * 24, 1) AS age_hours,
       CASE WHEN (julianday(c.run_at) - julianday(m.exported_at)) * 24 > 24
            THEN 'STALE' ELSE 'FRESH' END                              AS freshness,
       m.expected_rows,
       l.loaded_rows,
       CASE WHEN m.expected_rows = l.loaded_rows
            THEN 'COMPLETE' ELSE 'ROW COUNT MISMATCH' END              AS completeness
FROM stg_file_manifest m
CROSS JOIN run_context c
LEFT JOIN loaded l ON l.file_name = m.file_name;

-- 6c. Rejections summarised by rule
DROP TABLE IF EXISTS report_rejections_by_rule;
CREATE TABLE report_rejections_by_rule AS
SELECT entity, rule_id, COUNT(*) AS rows_rejected
FROM rejected_records
GROUP BY entity, rule_id
ORDER BY entity, rule_id;

-- 6d. The one-line answer for the manager: "Can I use this data?"
DROP TABLE IF EXISTS report_verdict;
CREATE TABLE report_verdict AS
SELECT CASE
  WHEN (SELECT reconciliation FROM report_reconciliation) NOT LIKE 'OK%'
    THEN 'NO - row counts do not reconcile. Do not publish.'
  WHEN EXISTS (SELECT 1 FROM report_file_health WHERE completeness <> 'COMPLETE')
    THEN 'NO - a file arrived incomplete. Ask for a re-export.'
  WHEN EXISTS (SELECT 1 FROM report_file_health WHERE freshness = 'STALE')
    THEN 'YES, WITH A CAVEAT - usable for questions stated as of the stale file''s export time ('
         || (SELECT group_concat(file_name || ' exported ' || exported_at, '; ')
             FROM report_file_health WHERE freshness = 'STALE')
         || '). Not for claims about today''s reviews until a fresh file arrives.'
  ELSE 'YES - all files fresh and complete, every row accounted for.'
END AS can_i_use_this_data;

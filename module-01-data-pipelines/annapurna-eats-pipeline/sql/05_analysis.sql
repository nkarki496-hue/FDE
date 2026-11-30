-- =====================================================================
-- STEP 5: THE BUSINESS QUESTION
-- "Which issue types are most often sent for human review?"
-- ---------------------------------------------------------------------
-- A ticket counts as "sent for human review" if it has at least one
-- trusted review row. Counted with COUNT(DISTINCT ticket_id) because one
-- ticket can have several reviews - otherwise AE-101 would count twice.
-- =====================================================================

DROP TABLE IF EXISTS analysis_issue_types_sent_to_review;
CREATE TABLE analysis_issue_types_sent_to_review AS
SELECT t.issue_type,
       COUNT(DISTINCT t.ticket_id)                                   AS trusted_tickets,
       COUNT(DISTINCT v.ticket_id)                                   AS sent_to_human_review,
       ROUND(100.0 * COUNT(DISTINCT v.ticket_id)
                   / COUNT(DISTINCT t.ticket_id), 1)                 AS pct_sent_to_review
FROM trusted_tickets t
LEFT JOIN trusted_human_reviews v ON v.ticket_id = t.ticket_id
GROUP BY t.issue_type
ORDER BY sent_to_human_review DESC, trusted_tickets DESC, t.issue_type;

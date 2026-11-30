-- =====================================================================
-- Annapurna Eats - practice database schema (MySQL 8)
-- ---------------------------------------------------------------------
-- Runs automatically the FIRST time the MySQL container starts.
-- Safe to re-run: tables are dropped and recreated (see ../reset.sh).
--
-- Keys
--   PRIMARY KEY  = unique + NOT NULL, identifies exactly one row
--   FOREIGN KEY  = links a row to a row in another table
--
--   orders            PK order_id
--   support_tickets   PK ticket_id   FK order_id  -> orders   (NULL allowed: GENERAL questions)
--   issue_records     PK ticket_id   FK ticket_id -> support_tickets (one issue per ticket)
--   human_reviews     PK review_id   FK ticket_id -> support_tickets (one ticket, MANY reviews)
--
-- Why isn't order_id the key of support_tickets?
--   One order can have several tickets (cold food AND a missing item),
--   so order_id repeats. Only ticket_id is guaranteed unique.
-- =====================================================================

CREATE DATABASE IF NOT EXISTS annapurna CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE annapurna;

SET FOREIGN_KEY_CHECKS = 0;
DROP TABLE IF EXISTS human_reviews, issue_records, support_tickets, orders;
SET FOREIGN_KEY_CHECKS = 1;

CREATE TABLE orders (
    order_id         VARCHAR(12)   NOT NULL,
    restaurant       VARCHAR(60)   NOT NULL,
    city             VARCHAR(30)   NOT NULL,
    order_placed_at  DATETIME      NOT NULL,
    delivered_date   DATE          NULL,            -- NULL when the order was cancelled
    order_status     VARCHAR(20)   NOT NULL,        -- DELIVERED / CANCELLED
    payment_status   VARCHAR(20)   NOT NULL,        -- PAID / REFUNDED / PARTIALLY_REFUNDED / COD_PENDING / FAILED
    order_value_inr  DECIMAL(8,2)  NOT NULL,
    PRIMARY KEY (order_id)
);

CREATE TABLE support_tickets (
    ticket_id         VARCHAR(12)   NOT NULL,
    order_id          VARCHAR(12)   NULL,
    received_at       DATETIME      NOT NULL,
    ticket_type       VARCHAR(20)   NOT NULL,       -- REFUND / MISSING_ITEM / LATE_DELIVERY / GENERAL
    ticket_status     VARCHAR(20)   NOT NULL,       -- OPEN / PENDING / CLOSED
    customer_message  VARCHAR(255)  NOT NULL,
    PRIMARY KEY (ticket_id),
    CONSTRAINT fk_ticket_order FOREIGN KEY (order_id) REFERENCES orders (order_id),
    INDEX idx_ticket_status_received (ticket_status, received_at)
);

CREATE TABLE issue_records (
    ticket_id                        VARCHAR(12)  NOT NULL,
    issue_type                       VARCHAR(20)  NOT NULL,  -- COLD_FOOD / WRONG_ITEM / SPILLAGE / PAYMENT / MISSING_ITEM / LATE / OTHER
    customer_reported_delivery_date  DATE         NULL,
    PRIMARY KEY (ticket_id),
    CONSTRAINT fk_issue_ticket FOREIGN KEY (ticket_id) REFERENCES support_tickets (ticket_id),
    INDEX idx_issue_type (issue_type)
);

CREATE TABLE human_reviews (
    review_id          VARCHAR(12)  NOT NULL,
    ticket_id          VARCHAR(12)  NOT NULL,
    reviewer           VARCHAR(30)  NOT NULL,
    reviewer_role      VARCHAR(30)  NOT NULL,  -- SUPPORT_AGENT / REFUND_SPECIALIST / QUALITY_ANALYST / TEAM_LEAD
    triggered_rule_id  VARCHAR(30)  NOT NULL,  -- why the ticket went to a human: H1 / HIGH_VALUE_REFUND / AI_LOW_CONFIDENCE
    decision           VARCHAR(20)  NOT NULL,  -- APPROVED / REJECTED / PENDING / ESCALATED
    handling_minutes   INT          NOT NULL,
    reviewed_at        DATETIME     NOT NULL,
    PRIMARY KEY (review_id),
    CONSTRAINT fk_review_ticket FOREIGN KEY (ticket_id) REFERENCES support_tickets (ticket_id),
    INDEX idx_review_rule (triggered_rule_id)
);

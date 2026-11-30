-- =====================================================================
-- Meridian Retail - practice database schema (MySQL 8.0.18+)
-- ---------------------------------------------------------------------
-- Five trusted files -> five connected tables.
--
--   orders            PK order_id
--   support_cases     PK case_id     FK order_id -> orders         (NULL allowed for GENERAL)
--   issue_records     PK case_id     FK case_id  -> support_cases  (one issue per case)
--   human_reviews     PK review_id   FK case_id  -> support_cases  (one case, MANY reviews)
--   validation_rules  PK rule_id     (the agreed data contract)
--
-- CHECK constraints make the database itself refuse bad data,
-- the same rules the pipeline applied before loading.
-- =====================================================================

-- Start from a clean slate: also removes tables/views you created while practising
DROP DATABASE IF EXISTS meridian_practice;
CREATE DATABASE meridian_practice CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE meridian_practice;

CREATE TABLE orders (
    order_id              VARCHAR(12)  NOT NULL,
    product               VARCHAR(60)  NOT NULL,
    order_date            DATE         NOT NULL,
    delivery_date         DATE         NULL,                 -- NULL = not delivered yet
    payment_status        VARCHAR(20)  NOT NULL,
    order_value_inr       INT          NOT NULL,
    extract_generated_at  DATETIME     NOT NULL,
    PRIMARY KEY (order_id),
    CONSTRAINT chk_payment_status CHECK (payment_status IN ('PAID','REFUNDED','PARTIALLY_REFUNDED','PENDING','FAILED')),
    CONSTRAINT chk_order_value    CHECK (order_value_inr > 0),
    CONSTRAINT chk_delivery_after_order CHECK (delivery_date IS NULL OR delivery_date >= order_date)
) ENGINE = InnoDB;

CREATE TABLE support_cases (
    case_id               VARCHAR(12)   NOT NULL,
    order_id              VARCHAR(12)   NULL,
    received_at           DATETIME      NOT NULL,
    customer_question     VARCHAR(255)  NOT NULL,
    case_type             VARCHAR(20)   NOT NULL,
    review_status         VARCHAR(20)   NOT NULL,
    extract_generated_at  DATETIME      NOT NULL,
    PRIMARY KEY (case_id),
    CONSTRAINT fk_case_order FOREIGN KEY (order_id) REFERENCES orders (order_id),
    CONSTRAINT chk_case_type     CHECK (case_type IN ('RETURN','DAMAGE','DELIVERY','GENERAL')),
    CONSTRAINT chk_review_status CHECK (review_status IN ('PENDING','APPROVED','REJECTED')),          -- VR-004
    CONSTRAINT chk_order_needed  CHECK (case_type NOT IN ('RETURN','DAMAGE') OR order_id IS NOT NULL), -- VR-003
    INDEX idx_case_status_received (review_status, received_at)
) ENGINE = InnoDB;

CREATE TABLE issue_records (
    case_id                 VARCHAR(12)   NOT NULL,
    issue_type              VARCHAR(30)   NOT NULL,
    issue_details           VARCHAR(255)  NOT NULL,
    reported_delivery_date  DATE          NULL,
    evidence_status         VARCHAR(20)   NOT NULL,
    extract_generated_at    DATETIME      NOT NULL,
    PRIMARY KEY (case_id),
    CONSTRAINT fk_issue_case FOREIGN KEY (case_id) REFERENCES support_cases (case_id),
    CONSTRAINT chk_evidence CHECK (evidence_status IN ('PHOTO_PROVIDED','REQUESTED','NONE')),
    INDEX idx_issue_type (issue_type)
) ENGINE = InnoDB;

CREATE TABLE human_reviews (
    review_id             VARCHAR(12)   NOT NULL,
    case_id               VARCHAR(12)   NOT NULL,
    reviewer_role         VARCHAR(30)   NOT NULL,
    decision              VARCHAR(20)   NOT NULL,
    decision_reason       VARCHAR(255)  NOT NULL,
    triggered_rule_id     VARCHAR(30)   NOT NULL,   -- why the case went to a human (VR-006 = delivery dates disagree)
    handling_minutes      INT           NOT NULL,
    reviewed_at           DATETIME      NOT NULL,
    extract_generated_at  DATETIME      NOT NULL,
    PRIMARY KEY (review_id),
    CONSTRAINT fk_review_case FOREIGN KEY (case_id) REFERENCES support_cases (case_id),
    CONSTRAINT chk_reviewer_role CHECK (reviewer_role IN ('SUPPORT_AGENT','RETURNS_SPECIALIST','QUALITY_ANALYST','TEAM_LEAD')),
    CONSTRAINT chk_decision      CHECK (decision IN ('APPROVED','REJECTED','ESCALATED')),
    CONSTRAINT chk_minutes       CHECK (handling_minutes BETWEEN 1 AND 480),
    INDEX idx_review_rule (triggered_rule_id)
) ENGINE = InnoDB;

CREATE TABLE validation_rules (
    rule_id          VARCHAR(10)   NOT NULL,
    applies_to_file  VARCHAR(60)   NOT NULL,
    field_name       VARCHAR(60)   NOT NULL,
    rule_type        VARCHAR(30)   NOT NULL,
    condition_text   VARCHAR(255)  NOT NULL,   -- "condition" is a reserved word in MySQL
    failure_route    VARCHAR(20)   NOT NULL,
    reason           VARCHAR(255)  NOT NULL,
    enabled          TINYINT       NOT NULL DEFAULT 1,
    PRIMARY KEY (rule_id),
    CONSTRAINT chk_route   CHECK (failure_route IN ('REJECT','HUMAN_REVIEW','LOAD_WARNING','PAUSE_LOAD')),
    CONSTRAINT chk_enabled CHECK (enabled IN (0, 1))
) ENGINE = InnoDB;

-- the everyday login gets full rights on this database too
GRANT ALL PRIVILEGES ON meridian_practice.* TO 'practice'@'%';

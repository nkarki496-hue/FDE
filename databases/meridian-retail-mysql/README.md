# Meridian Retail: MySQL Hands-On

**Meridian Retail** is a fictional online retailer. Customers raise support cases about returns, damaged
items and late deliveries, and some cases are sent to a human reviewer. The five trusted files from its
support pipeline are loaded here as **five connected MySQL tables**, for hands-on practice with real
database commands: querying, joining, changing data safely, constraints, indexes, query plans and window functions.

It starts automatically in the **MySQL workspace** with the data already loaded (database `meridian_practice`): [open it in Codespaces](https://codespaces.new/nkarki496-hue/FDE?devcontainer_path=.devcontainer/mysql/devcontainer.json).

## Connect

| Tool | How |
|---|---|
| **Terminal** | type `mysql`, which opens `meridian_practice` as user `practice` |
| **Adminer** (browser) | **Ports** tab → **8080** → 🌐 · Server `mysql` · User `practice` / `practice` |
| **VS Code SQLTools** | Database icon in the left bar → *Meridian practice* |
| **MySQL Workbench** on your computer | `gh codespace ports forward 3306:3306`, then connect to `127.0.0.1:3306` |

## The tables

```mermaid
erDiagram
    orders ||--o{ support_cases : "has"
    support_cases ||--|| issue_records : "classified as"
    support_cases ||--o{ human_reviews : "reviewed in"
    orders {
        varchar order_id PK
        varchar product
        date order_date
        date delivery_date
        varchar payment_status
        int order_value_inr
    }
    support_cases {
        varchar case_id PK
        varchar order_id FK
        datetime received_at
        varchar case_type
        varchar review_status
    }
    issue_records {
        varchar case_id PK,FK
        varchar issue_type
        date reported_delivery_date
        varchar evidence_status
    }
    human_reviews {
        varchar review_id PK
        varchar case_id FK
        varchar reviewer_role
        varchar decision
        varchar triggered_rule_id
        int handling_minutes
    }
    validation_rules {
        varchar rule_id PK
        varchar condition_text
        varchar failure_route
    }
```

| Table | Rows | One row = |
|---|---:|---|
| `orders` | 10,000 | one order |
| `support_cases` | 12,000 | one support case |
| `issue_records` | 12,000 | the issue recorded for a case |
| `human_reviews` | 4,327 | one review event (a case can have several) |
| `validation_rules` | 9 | one agreed data-quality rule (VR-001 to VR-009) |

The pipeline's rules are also **enforced by the database**: CHECK constraints refuse unknown statuses
(VR-004), a RETURN or DAMAGE case without an order (VR-003), and a delivery date before the order date.
Foreign keys refuse orphans. `human_reviews.csv` was exported two days before the others, the same stale
file as in the pipeline.

## Hands-on files (run top to bottom)

| File | You practise |
|---|---|
| [01_explore](practice/01_explore.sql) | SHOW, DESCRIBE, SHOW CREATE TABLE, information_schema |
| [02_filter_and_sort](practice/02_filter_and_sort.sql) | WHERE, AND/OR, IN, BETWEEN, LIKE, IS NULL, DISTINCT, ORDER BY, LIMIT |
| [03_aggregate_and_group](practice/03_aggregate_and_group.sql) | COUNT, COUNT(DISTINCT), SUM, AVG, GROUP BY, HAVING |
| [04_joins](practice/04_joins.sql) | INNER/LEFT JOIN, anti-joins, NOT EXISTS, join fan-out |
| [05_change_data](practice/05_change_data.sql) | INSERT, UPDATE, DELETE, transactions, ROLLBACK vs COMMIT |
| [06_constraints_in_action](practice/06_constraints_in_action.sql) | watch PK, FK, NOT NULL and CHECK refuse bad data (every statement fails on purpose) |
| [07_tables_indexes_views](practice/07_tables_indexes_views.sql) | CREATE/ALTER TABLE, indexes, EXPLAIN, EXPLAIN ANALYZE, views |
| [08_window_functions](practice/08_window_functions.sql) | ROW_NUMBER, RANK, running totals, LAG |

Each file ends with **Your turn** tasks. Run a whole file in the terminal with `mysql < databases/meridian-retail-mysql/practice/02_filter_and_sort.sql`,
or paste statements one at a time into Adminer or SQLTools.

**Broke something?** `bash databases/meridian-retail-mysql/reset.sh` rebuilds `meridian_practice` from scratch.

## Running the full Meridian Retail dataset pack

If you have the official dataset pack (`00_…sql` to `08_…sql`), the codespace can run it in its required order:

1. Drag the `.sql` files into [`pack/`](pack/). That folder is git-ignored, so the files never leave your codespace.
2. Run one stage at a time, waiting for each to finish:

```bash
bash databases/meridian-retail-mysql/run_pack.sh base          # 00, 01, 02
bash databases/meridian-retail-mysql/run_pack.sh model         # 03
bash databases/meridian-retail-mysql/run_pack.sh acid          # 04
bash databases/meridian-retail-mysql/run_pack.sh performance   # 06
bash databases/meridian-retail-mysql/run_pack.sh security      # 07
bash databases/meridian-retail-mysql/run_pack.sh verify        # 08
```

`05` is interactive: open it and run its exercises by hand. For the locking exercises, open **two terminals**
and run `mysql -uroot -prootpass` in each, so one session can block the other.

The runner connects as `root`, because the security stage needs `CREATE ROLE` and `GRANT`. MySQL here is 8.4, which
covers the pack's requirements: 8.0.18+, InnoDB, utf8mb4, enforced CHECK constraints, window functions,
`EXPLAIN ANALYZE`, stored procedures, triggers and roles. The pack creates its own database, separate from `meridian_practice`.

## Files

```
init/01_schema.sql      tables, PK/FK, CHECK constraints, indexes
init/02_load_data.sql   LOAD DATA from seed/*.csv, parents before children
seed/*.csv              the data (synthetic, generate_data.py, fixed seed)
practice/               hands-on files 01–08
reset.sh                rebuild meridian_practice
run_pack.sh + pack/     run the official dataset pack in order (pack files stay local)
```

Passwords here are for local practice only. GitHub Actions loads this database and runs every practice file on each push.

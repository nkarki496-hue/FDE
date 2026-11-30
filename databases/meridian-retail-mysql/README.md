# Meridian Retail: MySQL Hands-On

**Meridian Retail** is a fictional online retailer. Its trusted support data (orders, support cases,
issue records, human reviews and validation rules) becomes a connected MySQL 8 database. The database
is then evolved in stages: a normalised model, transactions, performance, and security.

The SQL files that build it (`00_…sql` to `08_…sql`) live in this folder. Each one is added as the work reaches that stage.

## 1. Open the MySQL workspace

[![Open in Codespaces](https://github.com/codespaces/badge.svg)](https://codespaces.new/nkarki496-hue/FDE?devcontainer_path=.devcontainer/mysql/devcontainer.json)

MySQL 8.4 starts automatically with nothing to install. Check it:

```bash
mysql -e "SELECT VERSION();"
```

| Tool | How |
|---|---|
| Terminal | `mysql meridian_retail` |
| Adminer (browser) | **Ports** tab → **8080** → 🌐 · Server `mysql` · User `root` · Password `rootpass` |
| VS Code SQLTools | Database icon in the left bar → *Meridian Retail (MySQL)* |
| MySQL Workbench on your computer | `gh codespace ports forward 3306:3306`, then connect to `127.0.0.1:3306` |

## 2. Build the database, stage by stage

Run each stage after adding its file(s) to this folder, and wait for it to finish before the next:

| Stage | Command | Files | Result |
|---|---|---|---|
| Base | `bash databases/meridian-retail-mysql/run_pack.sh base` | `00`, `01`, `02` | Five connected tables, verified |
| Model | `bash databases/meridian-retail-mysql/run_pack.sh model` | `03` | Normalised customer/product/routing model, one-to-many issues, view and snapshot |
| ACID | `bash databases/meridian-retail-mysql/run_pack.sh acid` | `04` | Inventory, payments, status history, atomic stored procedure |
| Labs | *open the file, run by hand* | `05` | Rollback, pessimistic and optimistic locking |
| Performance | `bash databases/meridian-retail-mysql/run_pack.sh performance` | `06` | 250,000 case events, before/after query plans, indexes |
| Security | `bash databases/meridian-retail-mysql/run_pack.sh security` | `07` | Classification, masked views, audit triggers, roles |
| Final check | `bash databases/meridian-retail-mysql/run_pack.sh verify` | `08` | Counts, orphans, reconciliations |

The runner sends each file as one complete script over a single connection, like running a whole file
in one Workbench tab, so `DELIMITER` blocks work. It connects as `root`, because the security stage needs `CREATE ROLE` and `GRANT`.

**Locking labs (`05`):** open two terminals (**+** in the terminal panel), run `mysql meridian_retail` in each,
and paste each session's lines into its own terminal. One session will wait for the other's `COMMIT`.

## 3. Check the milestones

After **base**:

```bash
mysql meridian_retail -e "
SELECT 'orders', COUNT(*) FROM orders UNION ALL
SELECT 'support_cases', COUNT(*) FROM support_cases UNION ALL
SELECT 'issue_records', COUNT(*) FROM issue_records UNION ALL
SELECT 'human_reviews', COUNT(*) FROM human_reviews UNION ALL
SELECT 'validation_rules', COUNT(*) FROM validation_rules;"
```

Expected: 20,000 · 25,000 · 25,000 · 10,000 · 12.

After **every stage**: 20,001 orders · 26,470 issue rows · 15,000 customers · 16 products ·
3,564 route events · 22,000 payment attempts · 250,000 case-activity events.

## Start over

The stages from `03` onwards are migrations, so you can't safely rerun just one of them. To start clean:

```bash
bash databases/meridian-retail-mysql/run_pack.sh base
```

This drops and rebuilds `meridian_retail`. Then rerun the later stages in order.

## Requirements (all met by the workspace)

MySQL 8.0.18+ (here 8.4) · InnoDB · utf8mb4 · enforced `CHECK` constraints · window functions ·
`EXPLAIN ANALYZE` · stored procedures and triggers · `CREATE ROLE` / `GRANT`.
GitHub Actions starts this same MySQL on every push and checks that the runner handles all of these.

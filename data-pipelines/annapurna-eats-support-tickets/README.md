# Annapurna Eats: Support-Ticket Data Pipeline

**Annapurna Eats** is a fictional food-delivery app in Delhi NCR. When a customer complains, a support
ticket is created. An AI assistant drafts the reply, but some tickets are sent to a **human reviewer**
before any refund or reply goes out.

**Business question (Head of Support):** *"Which complaint types are most often sent to human review?
If it's mostly one type, we'll fix it at its source instead of hiring more reviewers."*

**Brief:** prepare a dependable dataset from the nightly support exports. Don't hide unusable records;
show them with the reason. At the end, show what was received, what was published, what was held back,
and whether the result is safe to use.

## How to run (no installs needed, Python 3 only)

```bash
python pipeline.py                         # results printed + written to output/
python -m unittest discover -s tests -v    # 12 tests
```
Run the pipeline twice and the counts stay the same (idempotency). The tests prove this, along with every rule
and the wrong-data cases. They run automatically on every push through GitHub Actions.

## The five files received

| File | Grain (one row = …) | Keys |
|---|---|---|
| `support_tickets.csv` | one support ticket | `ticket_id`, links to order via `order_id` |
| `orders.csv` | one order | `order_id` |
| `issues.csv` | one ticket's issue classification | `ticket_id` → gives `issue_type` |
| `human_reviews.csv` | one review event (a ticket can have many) | `review_id`, `ticket_id` |
| `file_manifest.csv` | one exported file | export time + expected row count |

The files come from three systems (ticketing, orders, review tool), so they don't always agree.

## Pipeline layers

```
CSV files ──► 00 schema gate  required columns present? if not → PAUSE_LOAD, nothing loaded
          ──► 01 raw_*        land as received (all TEXT, + source_file, source_row, run_id)
          ──► 02 stg_*        trim / NULL-ify / upper-case; nothing dropped
          ──► 03 rule book    ─► rejected_records    (value outside rule book)
                              ─► human_review_queue  (valid values, sources disagree)
          ──► 04 trusted_*    only rows that passed everything
          ──► 05 analysis     issue types most often sent to human review
          ──► 06 run report   reconciliation, freshness, completeness, verdict
```

## The rule book

| Rule | A good ticket… | If broken |
|---|---|---|
| R1 | has a `ticket_id` | REJECT, keep row number, never invent an ID |
| R2 | `ticket_id` appears only once | REJECT **all** copies |
| R3 | REFUND / MISSING_ITEM / LATE_DELIVERY has an `order_id` | REJECT (GENERAL may skip) |
| R4 | `ticket_type` is recognised | REJECT |
| R5 | `ticket_status` is OPEN / PENDING / CLOSED | REJECT + ask client about the contract |
| R6 | `created_at` is a real timestamp | REJECT |
| R7 | its `order_id` exists in orders.csv | REJECT |
| R8 | its order's `delivered_date` is real YYYY-MM-DD | REJECT order row **and** linked tickets |
| R9 | `review_status` is PENDING / APPROVED / REJECTED | REJECT review row + ask: should the CONTRACT change? |
| H1 | orders & issues agree on delivery date | HUMAN_REVIEW: keep both values with sources |

**REJECT** = a value is outside the rule book. **HUMAN_REVIEW** = values are valid but sources disagree.

## Planted problems → where they ended up

| Row / record | Problem | Outcome |
|---|---|---|
| tickets row 7 | blank ticket_id | R1 reject |
| AE-105 (rows 5, 6) | exact duplicate | R2 reject both |
| AE-106 | REFUND with no order | R3 reject |
| AE-107 | status `ESCALATED` | R5 reject + contract question |
| AE-114 | created `2026-11-31` (doesn't exist) | R6 reject |
| AE-109 | order ORD-9999 not in orders.csv | R7 reject |
| ORD-9007 / AE-108 | date `29-11-2026` | R8 reject order + ticket |
| RV-6 | review status `DONE` | R9 reject review |
| AE-104 | orders says 27 Nov, customer says 28 Nov | HUMAN_REVIEW |
| AE-110, 111, 112 | three tickets, same order ORD-9008 | **all kept**. Different ticket_ids aren't duplicates |
| AE-101 | two reviews (RV-1, RV-2) | kept; counted once with `COUNT(DISTINCT)` |
| human_reviews.csv | exported 52 h before the run | STALE → verdict carries a caveat |

## Result

**Reconciliation:** received 16 = published 7 + rejected 8 + held for review 1 ✅

**Issue types most often sent to human review:** MISSING_ITEM (2), then COLD_FOOD (1) and SPILLAGE (1).

**Verdict:** *Yes, with a caveat.* Usable for questions stated as of the review file's export
(27 Nov 22:00 UTC). Not for claims about today's reviews until a fresh review file arrives.

## Interactive walkthrough and Data lab

`console/index.html` (open it in any browser) walks through the same pipeline in 6 steps, using the same rules,
so it gives the same numbers as the SQL. Its **Data lab** tab lets you feed the pipeline wrong data
(duplicates, impossible dates, unknown statuses, a renamed column, a manifest that doesn't match) and
shows which rule catches each one. The console also pauses the whole load if a required column is
missing or renamed (schema drift).

## Tests

`tests/test_pipeline.py` runs the real pipeline against a temporary copy of the data:

| Area | What is proven |
|---|---|
| Reconciliation | 16 received = 7 published + 8 rejected + 1 held |
| Rule book | each planted problem is caught by exactly the expected rule |
| Grain | duplicates reject all copies; three tickets on one order are *not* duplicates; AE-101's two reviews count once |
| Rerun safety | running twice leaves 16 raw rows and 7 published, not 32 and 14 |
| Wrong data | impossible date, unknown status, manifest row-count mismatch, renamed column (pauses the load) |

## Design decisions

- **Reject all copies of a duplicate**, not "keep the first". With identical rows we can't tell which is
  real, and keeping one would hide that the source system double-wrote.
- **Never invent an ID.** A ticket with a blank `ticket_id` is rejected with its row number so the source
  team can find it.
- **REJECT vs HUMAN_REVIEW.** A value outside the rules is broken and gets rejected. Two *valid* values that disagree
  (orders vs customer-reported delivery date) need business judgment, so both go to a person with
  their sources. If both apply, REJECT wins.
- **A bad order rejects its tickets too.** A ticket can't be trusted if the order it depends on can't.
- **One grain per table.** Tickets, orders and reviews stay in separate trusted tables. One big joined table
  would multiply rows (AE-101 has two reviews) and inflate counts.
- **Idempotent by design.** Each run deletes its own `run_id` before loading, and downstream tables are
  rebuilt, so rerunning the same files never doubles the numbers.
- **The verdict is bounded.** A stale file doesn't block the answer; it limits it to "as of" that file's
  export time.

## Assumptions and open questions for the reviewer

1. Freshness threshold is **24 hours** for every file. Should the review file have a different SLA?
2. `GENERAL` tickets are allowed without an order. Is that the right contract?
3. When delivery dates disagree, nobody has named a source of truth yet. Should `orders.csv` own it?
4. "Sent to human review" = the ticket has at least one valid review row. Should a `PENDING` review count?

## Next steps

- Move the rule book into a `validation_rules.csv` file so rules can change without code changes.
- Add a second case study using the same pattern.

## Does this happen in real companies?

Yes. This is almost exactly how production data teams work. Only the names differ:

- **Raw → staging → trusted** is the *medallion architecture* (bronze → silver → gold) used on
  Databricks, Snowflake and BigQuery, often built with **dbt**.
- **Rule book** = *data quality tests / data contracts* (dbt tests such as `unique`, `not_null`,
  `relationships`, `accepted_values`; or tools like Great Expectations / Soda).
- **rejected_records** = a *quarantine* or *dead-letter* table. Bad rows are parked with a
  reason, not silently deleted.
- **Freshness & row-count checks** = *data observability* (dbt `source freshness`, Monte Carlo
  and similar tools), usually alerting on Slack or PagerDuty.
- **Idempotency** = reruns use delete-then-insert by partition, or `MERGE`/upsert, so an Airflow
  retry after a crash doesn't double the numbers.
- **Schema drift** (e.g. `order_id` renamed to `order_number`): real pipelines fail loudly and
  someone confirms with the source team before remapping. Nobody guesses.
- **Human review queue** = *data stewardship*. Conflicts that need business judgment go to a
  person.

The main difference at scale is automation: a scheduler (Airflow / Dagster) runs it nightly, CI
runs the tests on every change, and alerts fire when a rule breaks.

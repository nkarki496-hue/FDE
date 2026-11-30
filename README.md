# Data Pipeline Projects

Hands-on projects on data pipelines, data quality and SQL, built around realistic business case studies.
Each project starts from a business question, takes messy source files, and produces an answer that can be
**traced, explained and defended**: every row accounted for, every rejected row kept visible with its reason.

**Live demo:** https://nkarki496-hue.github.io/FDE/ (interactive pipeline walkthrough, runs in the browser)

## Projects

| # | Project | Business question | Stack |
|---|---|---|---|
| 1 | [Annapurna Eats: support-ticket pipeline](data-pipelines/annapurna-eats-support-tickets/) | Which complaint types are most often sent to human review? | SQL (SQLite), Python, HTML/JS |

## Review it in 2 minutes (no setup)

1. Click **Code → Codespaces → Create codespace on main**. Python 3.12 and SQLite install automatically.
2. In the terminal:
   ```bash
   cd data-pipelines/annapurna-eats-support-tickets
   python pipeline.py
   ```
3. Browse the result tables by clicking `output/annapurna.db`, or open `console/index.html` for an
   interactive step-by-step walkthrough (including a "Data lab" that feeds the pipeline wrong data on purpose).

## The pattern every project follows

```
received files → raw (as received) → staging (tidied) → rule book (data contract)
   → REJECT        value outside the rules           (kept visible, with reason)
   → HUMAN_REVIEW  valid values that disagree        (both values kept, with source)
   → PUBLISH       trusted tables
   → analysis → load report (reconciliation, freshness, completeness, rerun safety, verdict)
```

## Repository layout

```
.devcontainer/          Codespaces setup (Python 3.12 + sqlite3)
data-pipelines/
  annapurna-eats-support-tickets/
    data/               sample source files (synthetic)
    sql/                pipeline steps 01–06
    pipeline.py         runner
    console/            interactive walkthrough + Data lab
    README.md           problem, rules, results, design decisions
```

All data in this repository is synthetic and the companies are fictional.

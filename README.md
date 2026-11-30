# Data Pipeline Projects

[![tests](https://github.com/nkarki496-hue/FDE/actions/workflows/tests.yml/badge.svg)](https://github.com/nkarki496-hue/FDE/actions/workflows/tests.yml)
[![live demo](https://img.shields.io/badge/live%20demo-open-b4531d)](https://nkarki496-hue.github.io/FDE/)
![SQL](https://img.shields.io/badge/SQL-SQLite-003B57?logo=sqlite&logoColor=white)
![Python](https://img.shields.io/badge/Python-3.12-3776AB?logo=python&logoColor=white)

Data pipelines that take messy source files and produce answers that are **traced, explained and
defensible**: every row accounted for, every rejected row still visible with its reason, and a clear
statement of what the result can and cannot be used for.

**▶ Live demo:** [nkarki496-hue.github.io/FDE](https://nkarki496-hue.github.io/FDE/), an interactive
walkthrough that runs in the browser, including a *Data lab* that feeds the pipeline wrong data on purpose.

---

## Projects

| Project | Business question | Highlights |
|---|---|---|
| [**Annapurna Eats: support tickets**](data-pipelines/annapurna-eats-support-tickets/) | Which complaint types are most often sent to human review? | 10-rule data contract · REJECT vs HUMAN_REVIEW routing · freshness & completeness checks · schema-drift gate · idempotent reruns · 12 automated tests |
| [**Meridian Retail: MySQL hands-on**](databases/meridian-retail-mysql/) | A connected retail support database, evolved stage by stage | MySQL 8.4 auto-starts in its own workspace · constraints · transactions & locking · indexes & EXPLAIN ANALYZE · roles & masked views |

## How every pipeline works

```mermaid
flowchart LR
    A[Source files] --> G{Schema gate}
    G -- column missing / renamed --> P[PAUSE load]
    G --> R[Raw<br/>as received + lineage]
    R --> S[Staging<br/>tidied, nothing dropped]
    S --> B{Rule book}
    B -- value outside the rules --> X[Rejected records<br/>kept with reason]
    B -- valid values disagree --> H[Human review queue<br/>both values + source]
    B -- passed --> T[Trusted tables]
    T --> Q[Analysis]
    X & H & Q --> L[Load report<br/>reconciliation · freshness · verdict]
```

## Results at a glance (Annapurna Eats)

| Received | Published | Rejected | Held for human review | Reconciles? |
|---:|---:|---:|---:|:---:|
| 16 | 7 | 8 | 1 | ✅ |

**Answer:** MISSING_ITEM complaints are sent to human review most often.
**Verdict:** usable *with a caveat*. The review export was 52 hours old, so the answer holds as of that
export, not for today's reviews.

<p align="center"><img src="docs/load-report.png" width="760" alt="Load report: reconciliation, freshness, rerun safety, answer and verdict"></p>

<details>
<summary><b>More screenshots</b></summary>

**Every ticket gets exactly one route, and nothing disappears**
<img src="docs/checks-and-routes.png" width="760" alt="Checks and routes">

**Data lab: break the data, see which rule catches it**
<img src="docs/data-lab.png" width="760" alt="Data lab showing an impossible date rejecting an order and its three tickets">
</details>

## Run it yourself

There are **two separate workspaces**, so each one only starts what it needs:

| Workspace | What's inside | Open it |
|---|---|---|
| **Data pipelines** | Python 3.12, SQLite. Light, starts in about a minute | [![Open in Codespaces](https://github.com/codespaces/badge.svg)](https://codespaces.new/nkarki496-hue/FDE?devcontainer_path=.devcontainer/data-pipelines/devcontainer.json) |
| **MySQL** | MySQL 8.4, Adminer, mysql client, stage-by-stage build script | [![Open in Codespaces](https://github.com/codespaces/badge.svg)](https://codespaces.new/nkarki496-hue/FDE?devcontainer_path=.devcontainer/mysql/devcontainer.json) |

You can also go to **Code → Codespaces → ⋯ → New with options** and pick the *Dev container configuration*.

**Data pipelines workspace:**

```bash
cd data-pipelines/annapurna-eats-support-tickets
python pipeline.py                         # run the pipeline, results in output/
python -m unittest discover -s tests -v    # 12 tests
```

**MySQL workspace:** MySQL starts by itself. Build the database stage by stage with
`run_pack.sh` (see [databases/meridian-retail-mysql](databases/meridian-retail-mysql/)), then type `mysql meridian_retail`
or open the **Ports** tab, then port **8080** (Adminer).

**Locally:** the pipeline only needs Python 3 (SQLite is built in).

## Repository layout

```
.devcontainer/
  data-pipelines/               workspace 1: Python 3.12 + SQLite
  mysql/                        workspace 2: MySQL 8.4 + Adminer, auto-started
.github/workflows/tests.yml     runs the pipeline + tests on every push
data-pipelines/
  annapurna-eats-support-tickets/
    data/        source files (synthetic)
    sql/         pipeline steps 01–06
    pipeline.py  runner (with the schema gate)
    tests/       automated tests
    output/      committed results (CSV tables + run report)
    console/     interactive walkthrough + Data lab (also the live demo)
databases/
  meridian-retail-mysql/
    00_…08_*.sql the SQL files, added stage by stage
    run_pack.sh  runs them in order, one connection per file
docs/            screenshots
```

All data is synthetic and the companies are fictional.

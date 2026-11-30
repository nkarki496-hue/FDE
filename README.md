# FDE – Forward Deployed Engineer learning journey (Scaler)

Homework, case studies and practice projects from the Scaler FDE programme.

## Open it in GitHub Codespaces (no local setup on Windows)

1. On this repo's page, click **Code → Codespaces → Create codespace on main**.
2. Wait about 1–2 minutes. Python 3.12 and `sqlite3` are installed automatically, plus VS Code
   extensions for SQLite and CSV viewing.
3. In the terminal:
   ```bash
   cd module-01-data-pipelines/annapurna-eats-pipeline
   python pipeline.py
   ```
4. Open `output/annapurna.db` in the file explorer to browse every table (SQLite Viewer).
   Or query it from the terminal: `sqlite3 output/annapurna.db "SELECT * FROM rejected_records;"`

> Tip: stop the codespace when you're done (**Codespaces → Stop**) so it doesn't use up your free monthly hours.

## Practice console (no setup)

Open `module-01-data-pipelines/annapurna-eats-pipeline/console/index.html` in a browser (in Codespaces:
right-click → *Open with Live Preview*, or download it and double-click). It walks through the same
pipeline step by step, like the class's Meridian console, with the sample files built in.

## Modules

| Module | Topic | Project |
|---|---|---|
| 01 | Data pipelines: from checked cases to trusted data | [`annapurna-eats-pipeline`](module-01-data-pipelines/annapurna-eats-pipeline/). Meridian's pipeline rebuilt for a food-delivery support case study |

## Pipeline pattern used in every case study

```
received files → raw (as received) → staging (tidied) → rule book
   → REJECT (outside rules) / HUMAN_REVIEW (sources disagree) / PUBLISH (trusted)
   → analysis → load report (reconciliation, freshness, rerun safety, verdict)
```

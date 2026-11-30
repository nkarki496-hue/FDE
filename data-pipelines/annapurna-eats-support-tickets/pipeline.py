"""
Annapurna Eats - support ticket data pipeline (SQLite, no installs needed).

Usage:
    python pipeline.py                      # default run
    python pipeline.py --run-id 2026-11-30  # same run_id again = same result (idempotent)

Flow:  CSV files -> raw_* (as received) -> stg_* (tidied) -> rule book
       -> rejected_records / human_review_queue / trusted_*
       -> analysis -> run report
"""
import argparse
import csv
import sqlite3
from pathlib import Path

HERE = Path(__file__).parent
FILES = {
    "file_manifest.csv":   "raw_file_manifest",
    "support_tickets.csv": "raw_support_tickets",
    "orders.csv":          "raw_orders",
    "issues.csv":          "raw_issues",
    "human_reviews.csv":   "raw_human_reviews",
}


def run_sql_file(con, path):
    con.executescript(path.read_text())


def land_raw(con, data_dir, run_id):
    """Load every CSV exactly as received. Delete this run_id first => idempotent."""
    for file_name, table in FILES.items():
        con.execute(f"DELETE FROM {table} WHERE run_id = ?", (run_id,))
        with open(data_dir / file_name, newline="", encoding="utf-8") as fh:
            reader = csv.DictReader(fh)
            cols = reader.fieldnames
            sql = (f"INSERT INTO {table} (run_id, source_file, source_row, {', '.join(cols)}) "
                   f"VALUES (?, ?, ?, {', '.join('?' * len(cols))})")
            for row_no, row in enumerate(reader, start=1):   # row 1 = first data row
                con.execute(sql, (run_id, file_name, row_no, *[row[c] for c in cols]))


def print_table(con, title, table):
    cur = con.execute(f"SELECT * FROM {table}")
    cols = [d[0] for d in cur.description]
    rows = cur.fetchall()
    widths = [max(len(str(c)), *(len(str(r[i])) for r in rows)) if rows else len(c)
              for i, c in enumerate(cols)]
    print(f"\n=== {title} ===")
    print("  ".join(str(c).ljust(w) for c, w in zip(cols, widths)))
    for r in rows:
        print("  ".join(str(v).ljust(w) for v, w in zip(r, widths)))


def export_csv(con, table, out_dir):
    cur = con.execute(f"SELECT * FROM {table}")
    with open(out_dir / f"{table}.csv", "w", newline="", encoding="utf-8") as fh:
        w = csv.writer(fh)
        w.writerow([d[0] for d in cur.description])
        w.writerows(cur.fetchall())


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--data-dir", default=HERE / "data", type=Path)
    ap.add_argument("--db", default=HERE / "output" / "annapurna.db", type=Path)
    ap.add_argument("--run-id", default="2026-11-30-nightly")
    ap.add_argument("--run-at", default="2026-11-30T02:30:00Z",
                    help="pipeline start time used for freshness checks")
    args = ap.parse_args()
    args.db.parent.mkdir(parents=True, exist_ok=True)

    con = sqlite3.connect(args.db)
    sql_dir = HERE / "sql"

    run_sql_file(con, sql_dir / "01_raw_landing.sql")
    con.execute("DELETE FROM run_context")
    con.execute("INSERT INTO run_context VALUES (?, ?)", (args.run_id, args.run_at))
    land_raw(con, args.data_dir, args.run_id)
    con.commit()

    for step in ["02_staging.sql", "03_rule_book.sql", "04_trusted.sql",
                 "05_analysis.sql", "06_run_report.sql"]:
        run_sql_file(con, sql_dir / step)
    con.commit()

    print_table(con, "RECONCILIATION (received = published + rejected + held)", "report_reconciliation")
    print_table(con, "FILE HEALTH (freshness + completeness)", "report_file_health")
    print_table(con, "REJECTED RECORDS (kept visible, with reasons)", "rejected_records")
    print_table(con, "HUMAN REVIEW QUEUE (sources disagree)", "human_review_queue")
    print_table(con, "TRUSTED TICKETS (published)", "trusted_tickets")
    print_table(con, "ANSWER: issue types most often sent to human review",
                "analysis_issue_types_sent_to_review")
    print_table(con, "VERDICT", "report_verdict")

    out_dir = args.db.parent
    for t in ["rejected_records", "human_review_queue", "trusted_tickets",
              "analysis_issue_types_sent_to_review", "report_reconciliation",
              "report_file_health", "report_rejections_by_rule", "report_verdict"]:
        export_csv(con, t, out_dir)
    con.close()


if __name__ == "__main__":
    main()

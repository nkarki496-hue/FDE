"""
Tests for the Annapurna Eats pipeline. Standard library only.

    python -m unittest discover -s tests -v

Each test runs the real pipeline (pipeline.py + sql/) against a temporary
copy of the data, so the committed data and output are never touched.
"""
import shutil
import sqlite3
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

PROJECT = Path(__file__).resolve().parent.parent


def run_pipeline(data_dir, db_path):
    return subprocess.run(
        [sys.executable, str(PROJECT / "pipeline.py"),
         "--data-dir", str(data_dir), "--db", str(db_path)],
        capture_output=True, text=True)


class PipelineTestCase(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp())
        self.data = self.tmp / "data"
        shutil.copytree(PROJECT / "data", self.data)
        self.db = self.tmp / "out" / "test.db"

    def tearDown(self):
        shutil.rmtree(self.tmp, ignore_errors=True)

    def run_ok(self):
        result = run_pipeline(self.data, self.db)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        return sqlite3.connect(self.db)

    def edit(self, file_name, old, new):
        path = self.data / file_name
        text = path.read_text()
        self.assertIn(old, text, f"test setup: '{old}' not found in {file_name}")
        path.write_text(text.replace(old, new, 1))


class TestOriginalData(PipelineTestCase):
    def test_every_row_is_accounted_for(self):
        con = self.run_ok()
        received, published, rejected, held, status = con.execute(
            "SELECT * FROM report_reconciliation").fetchone()
        self.assertEqual((received, published, rejected, held), (16, 7, 8, 1))
        self.assertTrue(status.startswith("OK"))

    def test_each_planted_problem_is_caught_by_the_right_rule(self):
        con = self.run_ok()
        caught = set(con.execute(
            "SELECT rule_id, COALESCE(record_key, 'blank') FROM rejected_records"))
        expected = {
            ("R1_TICKET_ID_PRESENT", "blank"),
            ("R2_TICKET_ID_UNIQUE", "AE-105"),
            ("R3_ORDER_ID_REQUIRED", "AE-106"),
            ("R5_TICKET_STATUS_KNOWN", "AE-107"),
            ("R6_CREATED_AT_VALID", "AE-114"),
            ("R7_ORDER_EXISTS", "AE-109"),
            ("R8_DELIVERED_DATE_VALID", "ORD-9007"),
            ("R8_DELIVERED_DATE_VALID", "AE-108"),
            ("R9_REVIEW_STATUS_KNOWN", "RV-6"),
        }
        self.assertEqual(caught, expected)

    def test_duplicates_reject_all_copies(self):
        con = self.run_ok()
        rows = con.execute("SELECT COUNT(*) FROM rejected_records "
                           "WHERE rule_id = 'R2_TICKET_ID_UNIQUE'").fetchone()[0]
        self.assertEqual(rows, 2)

    def test_date_conflict_goes_to_a_human_not_rejected(self):
        con = self.run_ok()
        held = [r[0] for r in con.execute("SELECT ticket_id FROM human_review_queue")]
        self.assertEqual(held, ["AE-104"])

    def test_same_order_different_tickets_are_not_duplicates(self):
        con = self.run_ok()
        kept = {r[0] for r in con.execute(
            "SELECT ticket_id FROM trusted_tickets WHERE order_id = 'ORD-9008'")}
        self.assertEqual(kept, {"AE-110", "AE-111", "AE-112"})

    def test_answer_counts_tickets_not_review_rows(self):
        con = self.run_ok()
        answer = con.execute(
            "SELECT issue_type, sent_to_human_review FROM analysis_issue_types_sent_to_review "
            "WHERE sent_to_human_review > 0").fetchall()
        # AE-101 has two reviews but must count once under COLD_FOOD
        self.assertEqual(answer, [("MISSING_ITEM", 2), ("COLD_FOOD", 1), ("SPILLAGE", 1)])

    def test_stale_review_file_limits_the_verdict(self):
        con = self.run_ok()
        verdict = con.execute("SELECT can_i_use_this_data FROM report_verdict").fetchone()[0]
        self.assertTrue(verdict.startswith("YES, WITH A CAVEAT"), verdict)


class TestRerunSafety(PipelineTestCase):
    def test_running_twice_does_not_double_anything(self):
        self.run_ok()
        con = self.run_ok()
        self.assertEqual(con.execute("SELECT COUNT(*) FROM raw_support_tickets").fetchone()[0], 16)
        self.assertEqual(con.execute("SELECT published FROM report_reconciliation").fetchone()[0], 7)


class TestWrongData(PipelineTestCase):
    def test_impossible_order_date_rejects_order_and_its_tickets(self):
        self.edit("orders.csv", "Curry Leaf,DELIVERED,2026-11-29", "Curry Leaf,DELIVERED,2026-02-30")
        con = self.run_ok()
        keys = {r[0] for r in con.execute(
            "SELECT record_key FROM rejected_records WHERE rule_id = 'R8_DELIVERED_DATE_VALID'")}
        self.assertTrue({"ORD-9008", "AE-110", "AE-111", "AE-112"} <= keys)

    def test_unknown_status_is_rejected(self):
        self.edit("support_tickets.csv", "Raita was missing,MISSING_ITEM,OPEN",
                  "Raita was missing,MISSING_ITEM,REOPENED")
        con = self.run_ok()
        self.assertIn(("AE-110",), con.execute(
            "SELECT record_key FROM rejected_records WHERE rule_id = 'R5_TICKET_STATUS_KNOWN'"))

    def test_row_count_mismatch_with_manifest_blocks_the_verdict(self):
        path = self.data / "support_tickets.csv"
        path.write_text(path.read_text().rstrip("\n") +
                        "\nAE-115,ORD-9001,2026-11-29T12:00:00Z,Extra chutney missing,MISSING_ITEM,OPEN\n")
        con = self.run_ok()
        verdict = con.execute("SELECT can_i_use_this_data FROM report_verdict").fetchone()[0]
        self.assertTrue(verdict.startswith("NO"), verdict)

    def test_renamed_column_pauses_the_whole_load(self):
        self.edit("support_tickets.csv", "ticket_id,order_id,", "ticket_id,order_number,")
        result = run_pipeline(self.data, self.db)
        self.assertEqual(result.returncode, 2)
        self.assertIn("PAUSE_LOAD", result.stdout)
        self.assertFalse(self.db.exists() and sqlite3.connect(self.db).execute(
            "SELECT name FROM sqlite_master WHERE name = 'trusted_tickets'").fetchone())


if __name__ == "__main__":
    unittest.main()

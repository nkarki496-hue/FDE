"""
Generate the Meridian Retail practice dataset (synthetic, deterministic).

    python generate_data.py        # writes seed/*.csv

Fixed seed => identical IDs and counts on every run. This is TRUSTED data
(already validated), so it is clean and keys/constraints all hold.
"""
import csv
import random
from datetime import date, datetime, timedelta
from pathlib import Path

random.seed(7)
OUT = Path(__file__).parent / "seed"
OUT.mkdir(exist_ok=True)

N_ORDERS, N_CASES = 10000, 12000
START, END = date(2026, 6, 1), date(2026, 9, 15)
DAYS = (END - START).days
EXTRACT = {  # when each file was exported; reviews are deliberately older
    "orders": "2026-09-18 06:00:00", "support_cases": "2026-09-18 06:00:00",
    "issue_records": "2026-09-18 06:00:00", "human_reviews": "2026-09-16 08:00:00",
}
PRODUCTS = {  # product: price range in INR
    "Wireless Earbuds": (1499, 4999), "Smart Watch": (2999, 14999), "Air Fryer": (3499, 8999),
    "Office Chair": (4999, 15999), "Bedsheet Set": (899, 2999), "Running Shoes": (1999, 7999),
    "Backpack": (999, 3499), "Mixer Grinder": (2499, 6999), "LED Desk Lamp": (799, 2499),
    "Cotton Kurta": (699, 2499), "Water Purifier": (7999, 18999), "Bluetooth Speaker": (1299, 5999),
    "Pressure Cooker": (1199, 3499), "Laptop Stand": (899, 2999), "Denim Jacket": (1499, 4499),
}


def pick(w):
    return random.choices(list(w), weights=list(w.values()))[0]


def ts(d):
    return d.strftime("%Y-%m-%d %H:%M:%S")


# ---------------- orders ----------------
orders = []
for i in range(N_ORDERS):
    order_date = START + timedelta(days=random.randint(0, DAYS))
    product = random.choice(list(PRODUCTS))
    lo, hi = PRODUCTS[product]
    undelivered = random.random() < 0.05
    orders.append({
        "order_id": f"MO-{20001 + i}",
        "product": product,
        "order_date": order_date.isoformat(),
        "delivery_date": "" if undelivered else (order_date + timedelta(days=random.randint(1, 7))).isoformat(),
        "payment_status": pick({"PAID": 72, "REFUNDED": 11, "PARTIALLY_REFUNDED": 7, "PENDING": 6, "FAILED": 4}),
        "order_value_inr": random.randint(lo, hi),
        "extract_generated_at": EXTRACT["orders"],
    })
delivered = [o for o in orders if o["delivery_date"]]

# ---------------- support cases + issue records ----------------
QUESTIONS = {
    "DAMAGED_ITEM": ["Product arrived broken", "Box was crushed and item damaged", "Screen cracked on arrival"],
    "WRONG_ITEM": ["Received a different product", "Wrong size delivered", "Wrong colour sent"],
    "MISSING_PARTS": ["Charger missing from the box", "Only one shoe in the box", "Screws missing"],
    "NOT_AS_DESCRIBED": ["Quality not as shown", "Material feels cheap", "Size chart was wrong"],
    "LATE_DELIVERY": ["Order arrived a week late", "Still not delivered", "Delivery date keeps changing"],
    "REFUND_DELAY": ["Refund not received yet", "Return picked up but no refund", "Partial refund only"],
    "GENERAL": ["How do I change my address?", "Do you ship to Pune?", "Can I get a GST invoice?"],
}
CASE_TO_ISSUE = {
    "RETURN": {"WRONG_ITEM": 38, "NOT_AS_DESCRIBED": 34, "REFUND_DELAY": 28},
    "DAMAGE": {"DAMAGED_ITEM": 78, "MISSING_PARTS": 22},
    "DELIVERY": {"LATE_DELIVERY": 100},
    "GENERAL": {"GENERAL": 100},
}
cases, issues = [], []
for i in range(N_CASES):
    case_type = pick({"RETURN": 38, "DAMAGE": 30, "DELIVERY": 18, "GENERAL": 14})
    order = None if case_type == "GENERAL" and random.random() < 0.75 else random.choice(delivered)
    base = datetime.fromisoformat(order["delivery_date"]) if order else \
        datetime.combine(START + timedelta(days=random.randint(0, DAYS)), datetime.min.time())
    received = base + timedelta(hours=random.randint(2, 96), minutes=random.randint(0, 59))
    issue_type = pick(CASE_TO_ISSUE[case_type])
    case_id = f"MCS-{10001 + i}"
    cases.append({
        "case_id": case_id,
        "order_id": order["order_id"] if order else "",
        "received_at": ts(received),
        "customer_question": random.choice(QUESTIONS[issue_type]),
        "case_type": case_type,
        "review_status": pick({"PENDING": 30, "APPROVED": 50, "REJECTED": 20}),
        "extract_generated_at": EXTRACT["support_cases"],
        "_order": order,
    })
    reported = ""
    if order:
        d = date.fromisoformat(order["delivery_date"])
        reported = (d + timedelta(days=random.choice([-2, -1, 1, 2]))).isoformat() if random.random() < 0.06 else d.isoformat()
    issues.append({
        "case_id": case_id,
        "issue_type": issue_type,
        "issue_details": random.choice(QUESTIONS[issue_type]),
        "reported_delivery_date": reported,
        "evidence_status": pick({"PHOTO_PROVIDED": 55, "REQUESTED": 25, "NONE": 20}) if order else "NONE",
        "extract_generated_at": EXTRACT["issue_records"],
    })

# ---------------- human reviews ----------------
ROLES = {"SUPPORT_AGENT": (3, 15), "RETURNS_SPECIALIST": (8, 30), "QUALITY_ANALYST": (10, 40), "TEAM_LEAD": (5, 25)}
REASONS = {
    "APPROVED": ["Photo evidence confirms the issue", "Within return window", "Courier confirmed the delay"],
    "REJECTED": ["Outside return window", "No evidence provided", "Item shows signs of use"],
    "ESCALATED": ["Needs a second opinion", "High-value order", "Conflicting delivery records"],
}
reviews = []
issue_by_case = {x["case_id"]: x for x in issues}
review_cut = datetime.fromisoformat(EXTRACT["human_reviews"])
for c in cases:
    order, issue = c["_order"], issue_by_case[c["case_id"]]
    if order and issue["reported_delivery_date"] and issue["reported_delivery_date"] != order["delivery_date"]:
        rule = "VR-006"                     # two valid delivery dates disagree
    elif order and order["order_value_inr"] > 9000 and c["case_type"] in ("RETURN", "DAMAGE"):
        rule = "HIGH_VALUE_CASE"
    elif c["case_type"] == "DAMAGE" and issue["evidence_status"] == "NONE":
        rule = "NO_EVIDENCE"
    elif random.random() < 0.12:
        rule = "RANDOM_QA_SAMPLE"
    else:
        continue
    when = datetime.fromisoformat(c["received_at"])
    n = random.choices([1, 2, 3], weights=[68, 26, 6])[0]
    for k in range(n):
        when += timedelta(minutes=random.randint(20, 900))
        if when > review_cut:               # the review export stops at its extract time
            break
        role = ("RETURNS_SPECIALIST" if rule == "HIGH_VALUE_CASE" else "SUPPORT_AGENT") if k == 0 else \
            random.choice(["QUALITY_ANALYST", "TEAM_LEAD"])
        decision = "ESCALATED" if k < n - 1 else pick({"APPROVED": 62, "REJECTED": 38})
        lo, hi = ROLES[role]
        reviews.append({
            "review_id": f"MHR-{len(reviews) + 1:05d}",
            "case_id": c["case_id"],
            "reviewer_role": role,
            "decision": decision,
            "decision_reason": random.choice(REASONS[decision]),
            "triggered_rule_id": rule,
            "handling_minutes": random.randint(lo, hi),
            "reviewed_at": ts(when),
            "extract_generated_at": EXTRACT["human_reviews"],
        })

# ---------------- validation rules (the data contract) ----------------
rules = [
    ("VR-001", "support_cases.csv", "case_id", "REQUIRED", "case_id is not blank", "REJECT", "A case without an ID cannot be traced"),
    ("VR-002", "support_cases.csv", "case_id", "UNIQUE", "case_id appears once per load", "REJECT", "Duplicates are rejected in every copy"),
    ("VR-003", "support_cases.csv", "order_id", "CONDITIONAL_REQUIRED", "RETURN or DAMAGE needs order_id", "REJECT", "Return and damage cases must link to an order"),
    ("VR-004", "support_cases.csv", "review_status", "ALLOWED_VALUES", "PENDING, APPROVED or REJECTED", "REJECT", "Unknown statuses need a contract decision"),
    ("VR-005", "orders.csv", "delivery_date", "DATE_FORMAT", "blank or a real YYYY-MM-DD date", "REJECT", "Invalid dates reject the order and linked cases"),
    ("VR-006", "orders.csv + issue_records.csv", "delivery_date", "CROSS_SOURCE_MATCH", "both delivery dates agree", "HUMAN_REVIEW", "Two valid sources disagree; ownership unresolved"),
    ("VR-007", "all files", "required columns", "SCHEMA", "every required column present", "PAUSE_LOAD", "Schema drift must be confirmed before loading"),
    ("VR-008", "all files", "extract_generated_at", "FRESHNESS", "exported within 24 hours", "LOAD_WARNING", "Stale files limit what the load can answer"),
    ("VR-009", "published outputs", "record key + content hash", "IDEMPOTENCY", "rerun adds zero rows", "PAUSE_LOAD", "The same load must never publish twice"),
]
rule_rows = [dict(zip(["rule_id", "applies_to_file", "field_name", "rule_type", "condition_text",
                       "failure_route", "reason"], r), enabled=1) for r in rules]


def write(name, rows):
    cols = [c for c in rows[0] if not c.startswith("_")]
    with open(OUT / name, "w", newline="", encoding="utf-8") as fh:
        w = csv.DictWriter(fh, fieldnames=cols, extrasaction="ignore", lineterminator="\n")
        w.writeheader()
        w.writerows(rows)
    print(f"{name:22} {len(rows):>6} rows")


write("orders.csv", orders)
write("support_cases.csv", cases)
write("issue_records.csv", issues)
write("human_reviews.csv", reviews)
write("validation_rules.csv", rule_rows)

"""
Generate the Annapurna Eats practice dataset (synthetic, deterministic).

    python generate_data.py        # writes seed/*.csv

Same seed => same files every time, so everyone gets identical query results.
This is the *trusted* (already validated) data: it is clean, so you can focus on SQL.
"""
import csv
import random
from datetime import date, datetime, timedelta
from pathlib import Path

random.seed(42)
OUT = Path(__file__).parent / "seed"
OUT.mkdir(exist_ok=True)

N_ORDERS, N_TICKETS = 9000, 12000
START, END = date(2026, 9, 1), date(2026, 11, 28)
DAYS = (END - START).days

RESTAURANTS = ["Biryani House", "Punjabi Dhaba", "Chaat Corner", "Spice Route", "Sweet Treats",
               "Pizza Point", "Curry Leaf", "Momo Station", "Dosa Plaza", "Tandoor Tales",
               "Wok Express", "Paratha Gali", "Kebab Junction", "Thali Ghar", "Roll Republic"]
CITIES = ["Delhi", "Gurugram", "Noida", "Ghaziabad", "Faridabad"]


def pick(weights):
    return random.choices(list(weights), weights=list(weights.values()))[0]


def ts(d):
    return d.strftime("%Y-%m-%d %H:%M:%S")


# ---------------- orders ----------------
orders = []
for i in range(N_ORDERS):
    order_day = START + timedelta(days=random.randint(0, DAYS))
    placed = datetime(order_day.year, order_day.month, order_day.day,
                      random.randint(9, 22), random.randint(0, 59), random.randint(0, 59))
    cancelled = random.random() < 0.04
    delivered = None if cancelled else (placed + timedelta(minutes=random.randint(25, 95)))
    orders.append({
        "order_id": f"ORD-{100001 + i}",
        "restaurant": random.choice(RESTAURANTS),
        "city": random.choice(CITIES),
        "order_placed_at": ts(placed),
        "delivered_date": delivered.date().isoformat() if delivered else "",
        "order_status": "CANCELLED" if cancelled else "DELIVERED",
        "payment_status": "FAILED" if cancelled and random.random() < 0.6 else
                          pick({"PAID": 70, "REFUNDED": 12, "PARTIALLY_REFUNDED": 8, "COD_PENDING": 6, "FAILED": 1}),
        "order_value_inr": f"{random.randint(120, 1800)}.{random.choice(['00', '50'])}",
        "_delivered_dt": delivered,
    })
delivered_orders = [o for o in orders if o["_delivered_dt"]]

# ---------------- tickets + issue records ----------------
MESSAGES = {
    "COLD_FOOD": ["Food arrived cold", "Biryani was cold", "Pizza was cold and soggy"],
    "WRONG_ITEM": ["Got paneer instead of chicken", "Wrong dish delivered", "Received someone else's order"],
    "SPILLAGE": ["Curry spilled in the bag", "Box leaked everywhere", "Dal spilled inside the bag"],
    "PAYMENT": ["Charged twice", "Refund not received", "Paid online but asked for cash"],
    "MISSING_ITEM": ["Naan was missing", "Raita was missing", "Dessert was missing", "Drink was missing"],
    "LATE": ["Rider was very late", "Order took 90 minutes", "Late by 40 minutes"],
    "OTHER": ["Do you deliver to my area?", "How do I change my address?", "Rider was rude", "Can I get a GST invoice?"],
}
REFUND_ISSUES = {"COLD_FOOD": 52, "WRONG_ITEM": 22, "SPILLAGE": 16, "PAYMENT": 10}

tickets, issues = [], []
for i in range(N_TICKETS):
    ticket_type = pick({"REFUND": 45, "MISSING_ITEM": 24, "LATE_DELIVERY": 18, "GENERAL": 13})
    if ticket_type == "GENERAL" and random.random() < 0.7:
        order = None
        received = datetime.combine(START + timedelta(days=random.randint(0, DAYS)), datetime.min.time()) \
            + timedelta(minutes=random.randint(8 * 60, 23 * 60))
    else:
        order = random.choice(delivered_orders)
        received = order["_delivered_dt"] + timedelta(minutes=random.randint(5, 36 * 60))
    issue_type = {"REFUND": None, "MISSING_ITEM": "MISSING_ITEM", "LATE_DELIVERY": "LATE",
                  "GENERAL": "OTHER"}[ticket_type] or pick(REFUND_ISSUES)
    age_days = (datetime(2026, 11, 30) - received).days
    status = pick({"OPEN": 40, "PENDING": 45, "CLOSED": 15}) if age_days < 3 else \
        pick({"OPEN": 8, "PENDING": 22, "CLOSED": 70})
    ticket_id = f"TK-{i + 1:06d}"
    tickets.append({
        "ticket_id": ticket_id,
        "order_id": order["order_id"] if order else "",
        "received_at": ts(received),
        "ticket_type": ticket_type,
        "ticket_status": status,
        "customer_message": random.choice(MESSAGES[issue_type]),
        "_order": order,
    })
    reported = ""
    if order:
        d = order["_delivered_dt"].date()
        reported = (d + timedelta(days=random.choice([-1, 1]))).isoformat() if random.random() < 0.05 else d.isoformat()
    issues.append({"ticket_id": ticket_id, "issue_type": issue_type,
                   "customer_reported_delivery_date": reported})

# ---------------- human reviews ----------------
ROLES = {  # role: (reviewers, typical handling minutes range)
    "SUPPORT_AGENT": (["aarav", "diya", "kabir", "meera", "rohan", "sana"], (3, 15)),
    "REFUND_SPECIALIST": (["priya", "arjun", "neha"], (8, 30)),
    "QUALITY_ANALYST": (["rahul", "ishita"], (10, 40)),
    "TEAM_LEAD": (["vikram", "anjali"], (5, 25)),
}
reviews = []
issue_by_ticket = {x["ticket_id"]: x for x in issues}
for t in tickets:
    order, issue = t["_order"], issue_by_ticket[t["ticket_id"]]
    rule = None
    if order and issue["customer_reported_delivery_date"] and \
            issue["customer_reported_delivery_date"] != order["delivered_date"]:
        rule = "H1"                                   # delivery dates disagree
    elif t["ticket_type"] == "REFUND" and order and float(order["order_value_inr"]) > 1200:
        rule = "HIGH_VALUE_REFUND"
    elif random.random() < 0.18:
        rule = "AI_LOW_CONFIDENCE"
    if not rule:
        continue
    n = random.choices([1, 2, 3], weights=[70, 25, 5])[0]
    when = datetime.strptime(t["received_at"], "%Y-%m-%d %H:%M:%S")
    for k in range(n):
        role = "SUPPORT_AGENT" if k == 0 and rule == "AI_LOW_CONFIDENCE" else \
            "REFUND_SPECIALIST" if k == 0 and rule == "HIGH_VALUE_REFUND" else \
            random.choice(["QUALITY_ANALYST", "TEAM_LEAD"]) if k > 0 else \
            random.choice(list(ROLES))
        names, (lo, hi) = ROLES[role]
        when += timedelta(minutes=random.randint(10, 600))
        last = k == n - 1
        reviews.append({
            "review_id": f"RV-{len(reviews) + 1:06d}",
            "ticket_id": t["ticket_id"],
            "reviewer": random.choice(names),
            "reviewer_role": role,
            "triggered_rule_id": rule,
            "decision": pick({"APPROVED": 60, "REJECTED": 25, "PENDING": 15}) if last else "ESCALATED",
            "handling_minutes": random.randint(lo, hi),
            "reviewed_at": ts(when),
        })


def write(name, rows):
    cols = [c for c in rows[0] if not c.startswith("_")]
    with open(OUT / name, "w", newline="", encoding="utf-8") as fh:
        w = csv.DictWriter(fh, fieldnames=cols, extrasaction="ignore", lineterminator="\n")
        w.writeheader()
        w.writerows(rows)
    print(f"{name:22} {len(rows):>6} rows")


write("orders.csv", orders)
write("support_tickets.csv", tickets)
write("issue_records.csv", issues)
write("human_reviews.csv", reviews)

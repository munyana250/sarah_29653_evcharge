"""Count data-quality issues in the raw CSV. Reads only: it fixes nothing.

Name: Sarah Munyana | ID: 29653 | Group: wed | Project: evcharge
Usage: python3 scripts/profile_data.py
Output: printed, and saved to screenshots/output/profile_data.txt
"""
import csv
from collections import Counter, defaultdict
from datetime import datetime
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
RAW = ROOT / "data/raw/station_data_dataverse.csv"
OUT = ROOT / "screenshots/output/profile_data.txt"
lines = []


def say(label, value=""):
    line = f"{label:<62}{value}"
    lines.append(line)
    print(line)


def real_date(text):
    """Read '0014-11-18 ...' as 2014, in memory only, so we can test the dates."""
    return datetime.strptime("20" + text[2:], "%Y-%m-%d %H:%M:%S")


def is_dependency(rows, left, right):
    """True when each value of `left` always has exactly one value of `right`."""
    seen = defaultdict(set)
    for r in rows:
        seen[tuple(r[c] for c in left)].add(r[right])
    return all(len(v) == 1 for v in seen.values())


def overlaps(rows, key):
    """Sessions that start before the previous session of the same key has ended."""
    groups = defaultdict(list)
    for r in rows:
        groups[r[key]].append((real_date(r["created"]), real_date(r["ended"])))
    total = 0
    for spans in groups.values():
        spans.sort()
        total += sum(b[0] < a[1] for a, b in zip(spans, spans[1:]))
    return total


with RAW.open(newline="", encoding="utf-8") as f:
    rows = list(csv.DictReader(f))
cols = list(rows[0])

say("== SIZE ==")
say("Rows (excluding header)", len(rows))
say("Columns", len(cols))
for c in ("userId", "stationId", "locationId", "facilityType", "platform"):
    say(f"Distinct {c}", len({r[c] for r in rows}))
starts = [real_date(r["created"]) for r in rows]
say("First / last session start", f"{min(starts)} / {max(starts)}")

say("\n== MISSING VALUES AND TEXT PROBLEMS ==")
say("Blank cells", sum(r[c].strip() == "" for r in rows for c in cols))
say("Cells with leading or trailing spaces", sum(r[c] != r[c].strip() for r in rows for c in cols))
say("distance stored as the text 'NA'", sum(r["distance"] == "NA" for r in rows))
known = {(r["userId"], r["locationId"]) for r in rows if r["distance"] != "NA"}
say("  ...recoverable from another session, same driver and site",
    sum(r["distance"] == "NA" and (r["userId"], r["locationId"]) in known for r in rows))
say("Spellings of platform", dict(Counter(r["platform"] for r in rows)))

say("\n== DUPLICATES ==")
say("Repeated sessionId", len(rows) - len({r["sessionId"] for r in rows}))
say("Rows identical apart from sessionId",
    len(rows) - len({tuple(v for k, v in r.items() if k != "sessionId") for r in rows}))

say("\n== WRONG OR DOUBTFUL VALUES ==")
say("created with wrong century (year 0014 or 0015)", sum(r["created"][:2] == "00" for r in rows))
say("ended with wrong century (year 0014 or 0015)", sum(r["ended"][:2] == "00" for r in rows))
say("Sessions that end before they start", sum(real_date(r["ended"]) <= real_date(r["created"]) for r in rows))
say("Sessions with 0 kWh", sum(float(r["kwhTotal"]) == 0 for r in rows))
say("  ...of which the driver still paid", sum(float(r["kwhTotal"]) == 0 and float(r["dollars"]) > 0 for r in rows))
say("Sessions longer than 24 hours", sum(float(r["chargeTimeHrs"]) > 24 for r in rows))
say("Average power above 20 kW", sum(float(r["kwhTotal"]) / float(r["chargeTimeHrs"]) > 20 for r in rows))
say("Sessions overlapping another on the same station", overlaps(rows, "stationId"))
say("Sessions overlapping another of the same driver", overlaps(rows, "userId"))
say("Free sessions (dollars = 0) / paid sessions",
    f"{sum(float(r['dollars']) == 0 for r in rows)} / {sum(float(r['dollars']) > 0 for r in rows)}")

say("\n== DERIVED COLUMNS (do they always agree with created / ended?) ==")
flags = dict(Mon="Mon", Tue="Tues", Wed="Wed", Thu="Thurs", Fri="Fri", Sat="Sat", Sun="Sun")
say("startTime differs from the hour of created", sum(real_date(r["created"]).hour != int(r["startTime"]) for r in rows))
say("endTime differs from the hour of ended", sum(real_date(r["ended"]).hour != int(r["endTime"]) for r in rows))
say("chargeTimeHrs differs from ended - created", sum(
    abs((real_date(r["ended"]) - real_date(r["created"])).total_seconds() / 3600 - float(r["chargeTimeHrs"])) > 0.001
    for r in rows))
say("weekday differs from created", sum(real_date(r["created"]).strftime("%a") != r["weekday"] for r in rows))
say("Mon..Sun flags differ from weekday", sum(
    any(int(r[col]) != (day == r["weekday"]) for day, col in flags.items()) for r in rows))

say("\n== FUNCTIONAL DEPENDENCIES (used for normalization) ==")
for left, right in [(["userId"], "platform"), (["userId"], "managerVehicle"), (["userId"], "reportedZip"),
                    (["userId"], "distance"), (["stationId"], "locationId"), (["locationId"], "facilityType")]:
    say(f"{', '.join(left)} -> {right}", "holds" if is_dependency(rows, left, right) else "does NOT hold")
numeric = [r for r in rows if r["distance"] != "NA"]
say("(userId, locationId) -> distance, ignoring 'NA'",
    "holds" if is_dependency(numeric, ["userId", "locationId"], "distance") else "does NOT hold")
pairs = {(r["userId"], r["locationId"]) for r in rows}
say("Distinct (driver, site) pairs", len(pairs))
say("  ...with no distance in any session", len(pairs - known))
say("Drivers who use more than one site", sum(n > 1 for n in Counter(u for u, _ in pairs).values()))

OUT.parent.mkdir(parents=True, exist_ok=True)
OUT.write_text("\n".join(lines) + "\n", encoding="utf-8")

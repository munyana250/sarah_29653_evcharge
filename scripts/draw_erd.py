"""Draw the ERD from the live data dictionary, so that it always matches the real tables.

Name: Sarah Munyana | ID: 29653 | Group: wed | Project: evcharge
Usage: .venv/bin/python scripts/draw_erd.py     (writes docs/design/erd.svg and erd.png)
"""
import os
import subprocess
import tempfile
from pathlib import Path

import oracledb
from dotenv import load_dotenv

ROOT = Path(__file__).resolve().parent.parent
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
load_dotenv(ROOT / ".env")
# Where each table is drawn: (column, row)
GRID = {"FACILITY_TYPE": (0, 0), "SITE": (1, 0), "DRIVER_SITE": (2, 0), "DRIVER": (3, 0), "PLATFORM": (4, 0),
        "STATION": (1, 1), "CHARGING_SESSION": (2, 1), "HOLIDAYS": (4, 1),
        "EMPLOYEE": (0, 2), "MAINTENANCE_TICKET": (1, 2), "INVOICE": (2, 2), "TARIFF": (3, 2), "AUDIT_LOG": (4, 2),
        "PAYMENT": (2, 3), "APP_CONFIG": (4, 3)}
W, LINE, HEAD, GAP_X, GAP_Y, TOP = 330, 19, 28, 130, 90, 84

conn = oracledb.connect(user=os.environ["DB_ADMIN_USER"], password=os.environ["DB_ADMIN_PASSWORD"], dsn=os.environ["DB_DSN"])
cur = conn.cursor()
columns = {}
for table, name, dtype, length, prec, scale, nullable in cur.execute(
        """SELECT table_name, column_name, data_type, char_length, data_precision, data_scale, nullable
           FROM user_tab_columns ORDER BY table_name, column_id""").fetchall():
    if table in GRID:
        size = f"({length})" if "CHAR" in dtype else f"({prec}{',' + str(scale) if scale else ''})" if prec else ""
        columns.setdefault(table, []).append((name, dtype.split("(")[0] + size, nullable == "Y"))
keys = {}
for table, name, kind, condition in cur.execute(
        """SELECT cc.table_name, cc.column_name, c.constraint_type, c.search_condition_vc
           FROM user_constraints c JOIN user_cons_columns cc ON cc.constraint_name = c.constraint_name
           WHERE c.constraint_type IN ('P','R','U','C')""").fetchall():
    if kind != "C" or "IS NOT NULL" not in (condition or "") or " " in condition.replace(" IS NOT NULL", "").strip():
        keys.setdefault((table, name), set()).add({"P": "PK", "R": "FK", "U": "UQ", "C": "CK"}[kind])
links = cur.execute(
    """SELECT c.table_name, cc.column_name, p.table_name, c.delete_rule
       FROM user_constraints c JOIN user_cons_columns cc ON cc.constraint_name = c.constraint_name
       JOIN user_constraints p ON p.constraint_name = c.r_constraint_name WHERE c.constraint_type = 'R'""").fetchall()

height = {t: HEAD + LINE * len(columns[t]) + 8 for t in GRID}
row_height = [max(height[t] for t, (_, r) in GRID.items() if r == row) for row in range(4)]
row_top = [TOP + sum(row_height[:r]) + GAP_Y * r for r in range(4)]
pos = {t: (30 + c * (W + GAP_X), row_top[r]) for t, (c, r) in GRID.items()}
svg = []


def text(x, y, value, size=12, weight="normal", fill="#0b0b0b", anchor="start"):
    svg.append(f'<text x="{x}" y="{y}" font-size="{size}" font-weight="{weight}" fill="{fill}" text-anchor="{anchor}">{value}</text>')


def line(x1, y1, x2, y2, dash=""):
    svg.append(f'<line x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}" stroke="#333" stroke-width="1.6" {dash}/>')


def end_mark(x, y, dx, dy, many, optional):
    """Crow's foot at a table edge. (dx, dy) points away from the table."""
    px, py = dy, dx                                            # the direction across the line
    if many:
        for side in (-8, 0, 8):
            line(x + dx * 14, y + dy * 14, x + px * side, y + py * side)
    else:
        line(x + dx * 10 + px * 8, y + dy * 10 + py * 8, x + dx * 10 - px * 8, y + dy * 10 - py * 8)
    if optional:
        svg.append(f'<circle cx="{x + dx * 21}" cy="{y + dy * 21}" r="5.5" fill="#fff" stroke="#333" stroke-width="1.6"/>')
    else:
        line(x + dx * 18 + px * 8, y + dy * 18 + py * 8, x + dx * 18 - px * 8, y + dy * 18 - py * 8)


for child, column, parent, rule in links:
    nullable = next(n for c, _, n in columns[child] if c == column)
    one_to_one = "UQ" in keys.get((child, column), set())
    (cx, cy), (px, py) = pos[child], pos[parent]
    (cc, cr), (pc, pr) = GRID[child], GRID[parent]
    if (parent, child) == ("DRIVER", "CHARGING_SESSION"):       # the only line with a corner
        a, b = (px + 60, py + height[parent], 0, 1), (cx + W, cy + 60, 1, 0)
        points = [(a[0], a[1]), (a[0], b[1]), (b[0], b[1])]
        label = (a[0] - 8, b[1] - 8, "end")
    elif cr == pr:                                              # side by side
        y = max(cy, py) + 50
        right = pc < cc
        a = (px + W, y, 1, 0) if right else (px, y, -1, 0)
        b = (cx, y, -1, 0) if right else (cx + W, y, 1, 0)
        points = [(a[0], y), (b[0], y)]
        label = ((a[0] + b[0]) / 2, y - 13, "middle")
    else:                                                       # parent above child
        x = px + W / 2
        a, b = (x, py + height[parent], 0, 1), (x, cy, 0, -1)
        points = [(x, a[1]), (x, b[1])]
        label = (x + 14, (a[1] + b[1]) / 2 + 4, "start")
    for (x1, y1), (x2, y2) in zip(points, points[1:]):
        line(x1, y1, x2, y2)
    end_mark(*a, many=False, optional=nullable)                 # parent end: optional only if the FK may be empty
    end_mark(*b, many=not one_to_one, optional=True)            # child end: a parent may have no children
    text(*label[:2], rule, 11, "bold", "#8a3b00", label[2])

for table, (x, y) in pos.items():
    linked = any(table in (c, p) for c, _, p, _ in links)
    svg.append(f'<rect x="{x}" y="{y}" width="{W}" height="{height[table]}" rx="4" fill="#fff" stroke="#333"/>')
    svg.append(f'<rect x="{x}" y="{y}" width="{W}" height="{HEAD}" rx="4" fill="{"#1f4e79" if linked else "#5b5b5b"}"/>')
    text(x + W / 2, y + 19, table, 14, "bold", "#fff", "middle")
    for i, (name, dtype, nullable) in enumerate(columns[table]):
        line_y = y + HEAD + LINE * (i + 1) - 4
        mark = keys.get((table, name), set())
        text(x + 8, line_y, " ".join(k for k in ("PK", "FK", "UQ", "CK") if k in mark), 10, "bold", "#1f4e79")
        text(x + 66, line_y, name.lower() + ("" if nullable else " *"), 12, "bold" if "PK" in mark else "normal")
        text(x + W - 8, line_y, dtype, 10.5, "normal", "#555", "end")

width, total = 60 + 5 * W + 4 * GAP_X, row_top[3] + row_height[3] + 60
text(30, 34, "EV Charging Financial and Operations Management System: ERD", 20, "bold")
text(30, 58, "Sarah Munyana, 29653, group wed. PDB: wed_29653_sarah_evcharge_db. Drawn from the live data dictionary. "
             "* = NOT NULL. Orange text = ON DELETE rule. Grey tables have no foreign keys.", 13, fill="#444")
text(30, total - 18, "How to read the line ends: crow's foot = many, single bar = one, circle = optional (zero allowed), second bar = mandatory.", 13, fill="#444")
document = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{total}" viewBox="0 0 {width} {total}" '
            f'font-family="Helvetica, Arial, sans-serif"><rect width="100%" height="100%" fill="#fff"/>{"".join(svg)}</svg>')
out = ROOT / "docs/design"
(out / "erd.svg").write_text(document, encoding="utf-8")
with tempfile.TemporaryDirectory() as tmp:
    page = Path(tmp) / "erd.html"
    page.write_text(f"<!doctype html><meta charset='utf-8'><body style='margin:0'>{document}", encoding="utf-8")
    subprocess.run([CHROME, "--headless", "--disable-gpu", f"--user-data-dir={tmp}/profile", "--hide-scrollbars",
                    "--force-device-scale-factor=1.5", f"--window-size={width},{total}", f"--screenshot={out / 'erd.png'}", page.as_uri()],
                   check=True, capture_output=True, timeout=90)
print("Wrote", out / "erd.png", "with", len(GRID), "tables and", len(links), "relationships")

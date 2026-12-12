"""Draw the ERD from the live data dictionary, so that it always matches the real tables.

Name: Sarah Munyana | ID: 29653 | Group: wed | Project: evcharge
Usage: .venv/bin/python scripts/draw_erd.py     (writes docs/design/erd.drawio and erd.png)
"""
import json
import os
import subprocess
import tempfile
from html import escape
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
cells = []


def vertex(cell_id, value, style, x, y, w, h, parent="1"):
    cells.append(f'<mxCell id="{cell_id}" value="{escape(value)}" style="{style}" vertex="1" parent="{parent}">'
                 f'<mxGeometry x="{x}" y="{y}" width="{w}" height="{h}" as="geometry"/></mxCell>')


linked = {t for child, _, parent, _ in links for t in (child, parent)}
LABEL = "text;html=1;align=left;verticalAlign=middle;strokeColor=none;fillColor=none;"
vertex("title", "EV Charging Financial and Operations Management System: ERD", LABEL + "fontSize=20;fontStyle=1;", 30, 14, 1200, 28)
vertex("note", "Sarah Munyana, 29653, group wed. PDB: wed_29653_sarah_evcharge_db. * = NOT NULL. Orange text = ON DELETE rule. "
       "Grey tables have no foreign keys.", LABEL + "fontSize=13;fontColor=#444444;", 30, 44, 1500, 22)

for table, (x, y) in pos.items():
    colour = "#1f4e79" if table in linked else "#5b5b5b"
    vertex(table, table, f"swimlane;html=1;startSize={HEAD};collapsible=0;rounded=1;arcSize=4;fillColor={colour};fontColor=#ffffff;"
           "fontStyle=1;fontSize=14;strokeColor=#333333;swimlaneFillColor=#ffffff;", x, y, W, height[table])
    for i, (name, dtype, nullable) in enumerate(columns[table]):
        mark = keys.get((table, name), set())
        row_y = HEAD + 4 + LINE * i
        bold = "fontStyle=1;" if "PK" in mark else ""
        vertex(f"{table}.{name}.k", " ".join(k for k in ("PK", "FK", "UQ", "CK") if k in mark),
               LABEL + "fontSize=10;fontStyle=1;fontColor=#1f4e79;", 6, row_y, 58, LINE, table)
        vertex(f"{table}.{name}", name.lower() + ("" if nullable else " *"), LABEL + "fontSize=12;" + bold, 64, row_y, 170, LINE, table)
        vertex(f"{table}.{name}.t", dtype, LABEL.replace("align=left", "align=right") + "fontSize=10;fontColor=#555555;",
               W - 116, row_y, 110, LINE, table)

for child, column, parent, rule in links:
    nullable = next(n for c, _, n in columns[child] if c == column)
    one_to_one = "UQ" in keys.get((child, column), set())
    (cc, cr), (pc, pr) = GRID[child], GRID[parent]
    (cx, cy), (px, py) = pos[child], pos[parent]
    bend = ""
    if (parent, child) == ("DRIVER", "CHARGING_SESSION"):       # the only line with a corner
        ends = f"exitX={60 / W};exitY=1;entryX=1;entryY={60 / height[child]};"
        bend = f'<Array as="points"><mxPoint x="{px + 60}" y="{cy + 60}"/></Array>'
    elif cr == pr:                                              # side by side, 50 px below the top of both tables
        right = pc < cc
        ends = f"exitX={int(right)};exitY={50 / height[parent]};entryX={int(not right)};entryY={50 / height[child]};"
    else:                                                       # parent above child
        ends = "exitX=0.5;exitY=1;entryX=0.5;entryY=0;"
    # Parent end: optional only if the FK may be empty. Child end: a parent may have no children.
    style = (f"edgeStyle=none;html=1;rounded=0;strokeColor=#333333;strokeWidth=1.6;{ends}exitPerimeter=0;entryPerimeter=0;"
             f"startArrow={'ERzeroToOne' if nullable else 'ERmandOne'};endArrow={'ERzeroToOne' if one_to_one else 'ERzeroToMany'};"
             "startSize=16;endSize=16;startFill=0;endFill=0;fontSize=11;fontStyle=1;fontColor=#8a3b00;labelBackgroundColor=#ffffff;")
    offset = '<mxPoint x="0" y="-16" as="offset"/>' if cr == pr else ""
    cells.append(f'<mxCell id="{child}.{column}.fk" value="{rule}" style="{style}" edge="1" parent="1" source="{parent}" target="{child}">'
                 f'<mxGeometry relative="1" as="geometry">{bend}{offset}</mxGeometry></mxCell>')

width, total = 60 + 5 * W + 4 * GAP_X, row_top[3] + row_height[3] + 60
vertex("legend", "How to read the line ends: crow's foot = many, single bar = one, circle = optional (zero allowed), second bar = mandatory.",
       LABEL + "fontSize=13;fontColor=#444444;", 30, total - 34, 1200, 22)
document = (f'<mxfile host="app.diagrams.net"><diagram id="erd" name="ERD"><mxGraphModel page="1" pageWidth="{width}" pageHeight="{total}" '
            f'grid="1" gridSize="10" background="#ffffff"><root><mxCell id="0"/><mxCell id="1" parent="0"/>{"".join(cells)}'
            '</root></mxGraphModel></diagram></mxfile>')
out = ROOT / "docs/design"
(out / "erd.drawio").write_text(document, encoding="utf-8")

# The picture is made from the draw.io file with draw.io's own viewer, so the two always match. Needs internet for the viewer.
config = escape(json.dumps({"nav": False, "resize": False, "toolbar": None, "border": 0, "xml": document}))
with tempfile.TemporaryDirectory() as tmp:
    page = Path(tmp) / "erd.html"
    page.write_text(f"<!doctype html><meta charset='utf-8'><body style='margin:20px;background:#fff'><div class='mxgraph' style='border:0' "
                    f"data-mxgraph=\"{config}\"></div><script src='https://viewer.diagrams.net/js/viewer-static.min.js'></script>", encoding="utf-8")
    subprocess.run([CHROME, "--headless", "--disable-gpu", f"--user-data-dir={tmp}/profile", "--hide-scrollbars", "--virtual-time-budget=20000",
                    "--force-device-scale-factor=1.5", f"--window-size={width},{total}", f"--screenshot={out / 'erd.png'}", page.as_uri()],
                   check=True, capture_output=True, timeout=120)
print("Wrote", out / "erd.drawio", "and erd.png with", len(GRID), "tables and", len(links), "relationships")

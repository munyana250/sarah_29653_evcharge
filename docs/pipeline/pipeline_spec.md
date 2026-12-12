# Pipeline Diagram Specification

This describes `data_pipeline.drawio`. The exported image `data_pipeline.png` is on slide 9.

**Layout:** 8 boxes in two rows of four, landscape. The second row runs from right to left. Solid arrows 1 → 2 → … → 8. Number every box and write its phase.

| # | Title (phase) | Write in the box | Arrow to the next box |
|---|---|---|---|
| 1 | Data source (0, II) | Harvard Dataverse, CC0, 455 KB, `data/raw/` CSV, 3,395 rows, 24 columns | raw CSV |
| 2 | Quality check and design (II) | 3,395 wrong centuries, 1,065 missing distances; UNF → 3NF; ERD; data dictionary | design |
| 3 | Database (III) | PDB `wed_29653_sarah_evcharge_db`; user `sarah_admin`; tablespaces data, idx, temp | empty database |
| 4 | Cleaning and loading (IV) | External table → staging (text) → clean → 7 tables. 3,395 sessions, 85 drivers, 105 stations, 25 sites | clean tables |
| 5 | Business logic (V) | 4 procedures, 6 functions, `pkg_charging`, bulk cursor, 5 analyses. 379 invoices | calls |
| 6 | Rules, security, auditing (VI) | 13 triggers: ALLOWED or DENIED → AUDIT_LOG; 3 roles; bind variables | allowed changes |
| 7 | Innovation (VII) | Streamlit app: calls PL/SQL, reads views | screens |
| 8 | Final results (VII) | Dashboard, invoices and balances, station board, refused attempts | – |

**Three extra arrows (dashed)**
- 7 → 5, "calls procedures": the app uses the business logic.
- 5 → 6, "every change passes the triggers".
- 6 → 8, "refused attempts are shown to the analyst".

**Say this when you present it:** "The raw file is never changed. Every change to the data, also from the app, passes through
PL/SQL and the triggers."

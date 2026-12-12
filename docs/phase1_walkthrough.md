# Phase I Walkthrough

## What was built
- `business_process_explanation.md` and `.pdf`: the one-page explanation, plus an annex of data activities
- `diagram_spec.md`: what to draw, lane by lane
- `scripts/md_to_pdf.py`: rebuilds the PDF after you edit the text

## How to rebuild the PDF
```bash
python3 -m venv .venv && .venv/bin/pip install markdown     # first time only
.venv/bin/python scripts/md_to_pdf.py docs/business_process/business_process_explanation.md
```
The script needs Google Chrome. It prints the page to PDF.

## Why it was designed this way
- **One process, not the whole system.** The brief asks for one important process. This one links operations to finance.
- **The payment provider is a separate pool.** It is another organisation; we only exchange messages with it.
- **A fault still leads to billing.** The driver received some energy, so the session is closed and priced normally.
- **Free sessions have their own ending.** The dataset has 3,016 sessions at $0 and 379 paid, so this is a real case.
- **Nothing is deleted.** Financial history changes status instead.

## Likely defence questions

**Why is the charging station an actor?** It is a system that performs work: it delivers energy and measures kWh.
BPMN lanes can be people, departments or systems.

**What is the difference between a sequence flow and a message flow?** A sequence flow (solid) is the order of work
inside one pool. A message flow (dashed) is information sent between two pools.

**What happens if the driver never pays?** Task 11 has a timer on its border. When the due date passes, it interrupts
the task and the finance officer follows up.

**Why record failed payments?** To show the driver tried, to investigate provider problems, and to keep an audit trail.

**Can a driver pay in parts?** Yes. At "Invoice fully paid?" the No path returns to payment for the remaining balance.

**Which tables does this process suggest?** Driver, Site, Station, Session, Tariff, Invoice, Payment and Maintenance Ticket.

**Which activity creates the most important record?** "Open session": invoices and payments both depend on it.

**What would you change to let drivers book a station?** Add a "Reserve station" task (C Reservation) before task 1
and check the reservation in task 2. *Practise making this change live in draw.io.*

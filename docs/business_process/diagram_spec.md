# Diagram Specification: Charging Session → Billing → Payment

Use this to draw the diagram yourself, shape by shape, in draw.io, Lucidchart or Canva. It is a description,
not an import file. Working file: never submit this in place of the diagram.

**Notation:** BPMN. In draw.io: *More Shapes… → BPMN 2.0*. Page: A3 landscape.

## 1. Pools and lanes

Pool 1, **EV Charging Operator**, has five lanes from top to bottom:
1. Driver
2. Charging Station
3. EVCharge System
4. Finance Officer
5. Operations Manager

Pool 2, **Payment Provider (external)**, is a separate empty pool ("black box") under Pool 1. It is outside the
organisation, so we show only the messages exchanged with it, not its internal steps.

## 2. Events

| ID | Symbol | Lane | Label |
|---|---|---|---|
| S | Start (thin circle) | Driver | Driver arrives to charge |
| T1 | Timer on the border of task 11 (interrupting) | Driver | Due date passed |
| T2 | Intermediate timer (double circle, clock) | Finance Officer | End of day |
| E1 | End (thick circle) | EVCharge System | Request refused |
| E2 | End | EVCharge System | Free session completed |
| E3 | End | Finance Officer | Invoice overdue |
| E4 | End | Operations Manager | Session paid and reported |

## 3. Tasks

Write the number and the C/R/U mark in each box, or put the mark in a small coloured tag at its corner.

| No. | Lane | Task label | Mark | Data |
|---|---|---|---|---|
| 1 | Driver | Scan station code | – | driver ID, station ID |
| 2 | System | Check driver and station | **R** | Driver, Station, Site |
| 3 | System | Show refusal reason | – | message |
| 4 | System | Open session | **C** Session, **U** Station | status → In use |
| 5 | Station | Deliver energy and measure kWh | – | kWh |
| 6 | System | Create maintenance ticket | **C** Ticket, **U** Station | status → Out of service |
| 7 | Driver | Stop charging and unplug | – | stop request |
| 8 | System | Close session | **U** Session, **U** Station | end time, kWh |
| 9 | System | Calculate cost | **R** Session, Tariff | cost in RWF |
| 10 | System | Create invoice | **C** Invoice | amount, due date |
| 11 | Driver | Choose method and pay | – | amount, method |
| 12 | System | Send payment request and receive result | – | approved / declined |
| 13 | System | Record failed attempt | **C** Payment | status Failed |
| 14 | System | Record payment and update balance | **C** Payment, **U** Invoice | balance |
| 15 | Finance | Follow up overdue invoice | **R** Invoice, Driver, **U** Invoice | status → Overdue |
| 16 | Finance | Reconcile payments | **R** Invoice, **U** Payment | status → Reconciled |
| 17 | Manager | Review performance report | **R** | revenue, usage, tickets |

## 4. Gateways (diamonds with an X: exclusive)

| ID | Lane | Question | Yes → | No → |
|---|---|---|---|---|
| G1 | System | Driver and station valid? | 4 | 3 |
| G2 | Station | Fault during charging? | 6 | 7 |
| G3 | System | Cost above zero? | 10 | E2 |
| G4 | System | Payment approved? | 14 | 13 |
| G5 | System | Invoice fully paid? | T2 | 11 |

## 5. Sequence flows (solid arrows)

```
S → 1 → 2 → G1
G1 No  → 3 → E1
G1 Yes → 4 → 5 → G2
G2 Yes → 6 → 8
G2 No  → 7 → 8
8 → 9 → G3
G3 No  → E2
G3 Yes → 10 → 11
11 → 12 → G4                  (normal path)
11 (border timer T1) → 15 → E3   (due date passed)
G4 No  → 13 → 11              (driver tries again)
G4 Yes → 14 → G5
G5 No  → 11                   (pay the remaining balance)
G5 Yes → T2 → 16 → 17 → E4
```

## 6. Message flows (dashed arrows, between the two pools only)

- Task 12 → Payment Provider: **Payment request** (invoice number, amount, phone or card token)
- Payment Provider → Task 12: **Payment result** (approved/declined, transaction reference)

## 7. Legend and title

- Title: *EV Charging: Session, Billing and Payment Process*, then your name, ID, group and date.
- Legend: **C** green, **R** blue, **U** orange, **D** red: "not used: records change status and are never deleted".

## 8. Check before publishing

- [ ] 1 start, 4 ends, 2 timers, 17 tasks, 5 gateways, 5 lanes and 1 external pool
- [ ] Both exits of every gateway are labelled Yes / No
- [ ] No solid arrow crosses between the two pools
- [ ] Every path reaches an end event
- [ ] Task numbers match the annex of the explanation

## 9. Publish

1. draw.io: **File → Publish → Link**. Access: anyone with the link can view.
2. Open the link in a private/incognito window to test it.
3. Export as `docs/business_process/business_process_diagram.pdf`.
4. Replace `<PUBLISHED_LINK>` in `README.md`. Keep the editable original: you may be asked to change it at the defence.

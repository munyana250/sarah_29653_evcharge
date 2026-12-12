# Business Process: Charging Session → Billing → Payment

**Sarah Munyana · 29653 · Group wed** · EV Charging Financial and Operations Management System (Rwanda)

**Purpose and objectives.** This process controls what happens from the moment a driver asks to charge a vehicle until the money for that charge is received and reported. Its objectives are to let only valid drivers use working stations, to measure the energy delivered, to charge the correct price in RWF, and to match every payment to an invoice. The expected outcome is that every session ends either free, fully paid, or clearly recorded as overdue.

**Problem and importance.** When sessions, prices and payments are kept in separate places, an operator cannot easily tell which sessions were billed, which invoices are unpaid, or which stations are out of service. One shared process and database closes these gaps. It matters because energy sales are the operator's income, and a station that is out of service earns nothing.

**How it begins and progresses.** A driver arrives and scans the station's code. The system looks up the driver and the station. If both are valid, it opens a session and marks the station *In use*. The charging station delivers energy and measures the kWh until the driver stops or a fault occurs. The system then closes the session, finds the tariff in force and calculates the cost. If the cost is above zero, it creates an invoice, and the driver pays through an external payment provider. At the end of the day the finance officer reconciles payments, and the operations manager reviews the results.

**What each actor does.**

| Actor | Type | Responsibility |
|---|---|---|
| Driver | Customer | Requests charging, stops the session, pays the invoice |
| Charging station | Device | Delivers energy, measures kWh, reports faults |
| EVCharge system | Our database and app | Validates, records sessions, prices, invoices, records payments |
| Finance officer | Employee | Follows up overdue invoices, reconciles payments |
| Operations manager | Employee | Reviews revenue, station use and open maintenance tickets |
| Payment provider | External system | Approves or declines mobile money and card payments |

**How decisions are made.** Five decisions control the flow. (1) *Are the driver and station valid?* If not, the request is refused. (2) *Did a fault occur?* If so, a maintenance ticket is created and the station goes out of service, but energy already delivered is still billed. (3) *Is the cost above zero?* Some sessions are free, so they need no invoice. (4) *Was the payment approved?* If not, the failed attempt is recorded and the driver can try again. (5) *Is the invoice fully paid?* If not, the remaining balance stays due. If the due date passes first, the finance officer follows up.

**How information moves.** The driver's and station's identities go to the system, the station returns the measured kWh, and the system combines this with the tariff to produce the invoice. The payment request goes to the provider, whose answer returns as a payment record that updates the invoice balance. Each step uses the record made by the step before it, so any payment can be traced back to its session, driver and station.

**Support for operations and management.** Station status and tickets show daily staff what needs attention. For managers, the same records answer questions such as which sites earn the most, when demand is highest, how much money is overdue, and where new stations or a tariff change may be needed.

<div class="pagebreak"></div>

## Annex: activities that touch data

**C** = create, **R** = retrieve, **U** = update, **D** = delete. Numbers match the tasks in the diagram.

| No. | Activity | Mark | Information used or generated |
|---|---|---|---|
| 2 | Check driver and station | R | Driver status; station status and its site |
| 4 | Open session | C, U | New session (driver, station, start time); station becomes *In use* |
| 6 | Create maintenance ticket | C, U | New ticket (station, time, fault); station becomes *Out of service* |
| 8 | Close session | U | Session end time, kWh and duration; station becomes *Available* unless faulty |
| 9 | Calculate cost | R | Reads the session and the active tariff; the result is saved in task 10 |
| 10 | Create invoice | C | New invoice (session, amount in RWF, due date), status *Unpaid* |
| 13 | Record failed attempt | C | New payment row with status *Failed*; invoice unchanged |
| 14 | Record payment and update balance | C, U | New payment row with status *Approved*; invoice balance and status |
| 15 | Follow up overdue invoice | R, U | Invoice and driver details; invoice status becomes *Overdue* |
| 16 | Reconcile payments | R, U | Payments against invoices; payments marked *Reconciled* |
| 17 | Review performance report | R | Revenue, energy, station use, overdue invoices, open tickets |

**No activity is marked D.** Sessions, invoices and payments are financial history, so this process never deletes them. A record that is no longer active changes status instead (for example *Closed*, *Paid* or *Overdue*).

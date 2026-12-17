# BusSeat - Kigali Bus Card and Boarding System
**DUSHIMIMANA GASANA Aristide · ID 28399 · Group B · INSY 8311 · Instructor: Eric Maniraguha**
*(Updated for Kigali. To send as Word: Times New Roman 12, headings 13-16 bold, line spacing 1.15, justified, max 2 pages.)*

## Problem statement
Kigali buses are paid with a contactless bus card that passengers buy for 500 RWF and load at agent centres or by mobile money. Since December 2025 the "Generation 2" model makes buses leave on schedule regardless of passenger numbers, so some departures run nearly empty while others are full. Operators hold the tap data but cannot easily see which route and hour slots waste a bus. At the same time the money rules (minimum top-up, sufficient balance, blocked or lost cards, full bus) and changes to the network must be enforced and audited.

## Proposed solution
An Oracle database that (1) stores districts, stops, routes, operators, buses, drivers, trips, cards, taps, agent centres, payment channels, top-ups and card sales in 3NF; (2) runs sale, top-up and boarding through PL/SQL procedures that enforce the money rules; (3) blocks changes to routes, buses and drivers on weekdays and public holidays and audits every attempt; and (4) scores every route/hour slot with a low-occupancy risk score.

## Data source
SIMULATED Kigali data generated with a Python script (seed 28399), because no open, licensed real tap data exists: 41,650 taps (2,075 trips, 12 routes, 13 real Kigali stops) and 2,661 top-ups, November 2026, no personal data. Quality problems were planted so that cleaning is real work. See data/dataset_card.md.

## Planned tables
DISTRICT, STOP, ROUTE, OPERATOR, BUS_TYPE, BUS, DRIVER, TRIP, BUS_CARD, TAP, PAYMENT_CHANNEL, AGENT_CENTER, CARD_TOPUP, CARD_SALE; later ROUTE_HOUR_STATS, PUBLIC_HOLIDAY, AUDIT_LOG.

## Planned PL/SQL features
- Procedures: `pr_sell_card`, `pr_top_up_card` (returns the new balance), `pr_board_bus` (locks the card row and takes the fare), `pr_block_card` (IN OUT status), `pr_board_group` (SAVEPOINT: a group boards all or nothing).
- Functions: `fn_card_balance`, `fn_trip_passengers`, `fn_trip_occupancy_pct`, `fn_can_board`.
- Package `pkg_busseat_analytics`: explicit cursor, BULK COLLECT / FORALL to rebuild route/hour statistics, risk score and level.
- Triggers: row triggers on ROUTE and BUS and a compound trigger on DRIVER refuse changes on weekdays and holidays and write to AUDIT_LOG through an autonomous transaction.
- Window functions: route ranking, day-to-day change (LAG/LEAD), running totals, busiest hour per route, spending quartiles.

## Innovation - advanced analytics with a user interface
A Python Streamlit web app connected live to the PDB: clerks sell cards and top up (MTN MoMo, Airtel Money, BK, Cash), the bus reader boards passengers, planners see the low-occupancy risk dashboard, and managers try network changes. Rules stay in Oracle: on a weekday the app shows the trigger's refusal.

## References
See docs/research/research_log.md and the README (APA).

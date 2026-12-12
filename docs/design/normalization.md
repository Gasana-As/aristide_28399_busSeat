# Normalization — from the raw CSV files to 3NF (Phase II)
**DUSHIMIMANA GASANA Aristide · 28399 · Group B · BusSeat (Kigali)**

All rows below are real rows copied from `data/raw/kigali_bus_taps_SIMULATED.csv` and `data/raw/kigali_card_topups_SIMULATED.csv` (some columns shortened to fit).

## UNF — one bus trip with a repeating list of boardings
Seen as a trip, the taps file is a trip "document" that holds a repeating group of boardings:

| trip_no | operator | bus_plate | bus_type | capacity | driver | route_no | from_stop → to_stop | districts | km | fare | boardings (tap_id, time, card, age group, payment) |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | Umurava Transport | RAC 175 R | Bus | 70 | DRV027 Alexis Niyonzima | 101 | Downtown → Remera | Nyarugenge → Gasabo | 7 | 230 | (1, 06:28:35, TG1479208041, 45-59, Bus card), (2, 06:28:43, TG7121400233, 60+, Bus card), (3, 06:26:07, TG8755089707, 35-44, Bus card) … |
| 2 | Umurava Transport | RAE 912 L | Bus | 70 | DRV042 Didier Ndayisaba | 101 | Downtown → Remera | Nyarugenge → Gasabo | 7 | 230 | (19, 07:31:19, TG2372814756, 45-59, Bus card), (20, 07:33:14, TG4595946221, 25-34, Bus card) … |

A card is the same: one card with a repeating list of top-ups (card TG1479208041 was loaded 4 times in November).

## 1NF — one value per cell, no repeating group
One row per boarding (this is the shape of the CSV). Primary key: **tap_id**.

| tap_id | trip_no | tap_datetime | card_number | age_group | operator | bus_plate | bus_type | capacity | driver_code | driver_name | route_no | from_stop | to_stop | from_district | to_district | km | fare_rwf | payment_mode |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 1 | 2026-11-01 06:28:35 | TG1479208041 | 45-59 | Umurava Transport | RAC 175 R | Bus | 70 | DRV027 | Alexis Niyonzima | 101 | Downtown | Remera | Nyarugenge | Gasabo | 7 | 230 | Bus card |
| 2 | 1 | 2026-11-01 06:28:43 | TG7121400233 | 60+ | Umurava Transport | RAC 175 R | Bus | 70 | DRV027 | Alexis Niyonzima | 101 | Downtown | Remera | Nyarugenge | Gasabo | 7 | 230 | Bus card |
| 19 | 2 | 2026-11-01 07:31:19 | TG2372814756 | 45-59 | Umurava Transport | RAE 912 L | Bus | 70 | DRV042 | Didier Ndayisaba | 101 | Downtown | Remera | Nyarugenge | Gasabo | 7 | 230 | Bus card |

Top-ups in 1NF, primary key **topup_id**:

| topup_id | topup_datetime | card_number | agent_center | center_district | channel | amount_rwf | card_sold_here | card_price_rwf |
|---|---|---|---|---|---|---|---|---|
| 1291 | 2026-11-03 07:57 | TG1479208041 | Nyabugogo Agent Centre | Nyarugenge | MTN MoMo | 1000 | N | |
| 1293 | 2026-11-07 07:58 | TG1479208041 | Remera Agent Centre | Gasabo | BK | 3000 | N | |
| 6 | 2026-11-05 18:27 | TG8224067766 | Kabuga Agent Centre | Gasabo | Cash | 1000 | Y | 500 |

**Removed:** the repeating groups (boardings inside a trip, top-ups inside a card).

## 2NF — remove partial dependencies
Look at the boarding table with the key (trip_no, card_number) — the pair that identifies a boarding in the real world. Many columns depend on **trip_no alone**: operator, bus_plate, bus_type, capacity, driver, route_no, stops, districts, km, fare. Others depend on **card_number alone**: age_group. They depend on only part of the key, so they move out:

**TRIP** (key trip_no). The file has no departure column: `departure` is the time of the trip's first tap, cut to the minute (trip 1: first tap 06:25:28 → 06:25).
| trip_no | departure | operator | bus_plate | bus_type | capacity | driver_code | driver_name | route_no | from_stop | to_stop | from_district | to_district | km | fare |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 2026-11-01 06:25 | Umurava Transport | RAC 175 R | Bus | 70 | DRV027 | Alexis Niyonzima | 101 | Downtown | Remera | Nyarugenge | Gasabo | 7 | 230 |
| 2 | 2026-11-01 07:30 | Umurava Transport | RAE 912 L | Bus | 70 | DRV042 | Didier Ndayisaba | 101 | Downtown | Remera | Nyarugenge | Gasabo | 7 | 230 |

**BUS_CARD** (key card_number)
| card_number | age_group |
|---|---|
| TG1479208041 | 45-59 |
| TG7121400233 | 60+ |

**TAP** (key tap_id; trip_no and card_number are foreign keys)
| tap_id | trip_no | card_number | tap_datetime | fare_paid | payment_mode |
|---|---|---|---|---|---|
| 1 | 1 | TG1479208041 | 2026-11-01 06:28:35 | 230 | Bus card |
| 2 | 1 | TG7121400233 | 2026-11-01 06:28:43 | 230 | Bus card |

The top-ups split the same way: the centre's district depends on the centre, not on the top-up.

**Removed:** partial dependencies (trip facts and card facts no longer repeat on every boarding).

## 3NF — remove transitive dependencies
Inside TRIP and the top-ups, some columns depend on another non-key column, not on the key:

| Transitive dependency | New table |
|---|---|
| trip → bus_plate → bus_type, operator | **BUS** (plate, bus_type_id, operator_id) |
| bus_type → capacity | **BUS_TYPE** (Bus 70, Coaster 30) |
| trip → driver_code → driver_name, operator | **DRIVER** |
| bus/driver → operator name | **OPERATOR** |
| trip → route_no → from_stop, to_stop, km, fare | **ROUTE** |
| stop → district | **STOP** and **DISTRICT** |
| top-up → agent_center → center_district | **AGENT_CENTER** (→ DISTRICT) |
| top-up → channel name | **PAYMENT_CHANNEL** |
| card_sold_here, card_price describe a sale, not a top-up | **CARD_SALE** |

Final rows (ids are illustrative; Oracle sequences give the real ones):

| DISTRICT | | STOP | | | ROUTE | | | | | |
|---|---|---|---|---|---|---|---|---|---|---|
| district_id | name | stop_id | stop_name | district_id | route_no | from_stop_id | to_stop_id | distance_km | fare_rwf | |
| 1 | Nyarugenge | 1 | Downtown | 1 | 101 | 1 | 2 | 7 | 230 | |
| 2 | Gasabo | 2 | Remera | 2 | | | | | | |

| OPERATOR | | BUS_TYPE | | | BUS | | | | DRIVER | | |
|---|---|---|---|---|---|---|---|---|---|---|---|
| operator_id | name | bus_type_id | type_name | capacity | plate | bus_type_id | operator_id | | driver_code | full_name | operator_id |
| 1 | Umurava Transport | 1 | Bus | 70 | RAC 175 R | 1 | 1 | | DRV027 | Alexis Niyonzima | 1 |
| | | 2 | Coaster | 30 | RAE 912 L | 1 | 1 | | DRV042 | Didier Ndayisaba | 1 |

| TRIP | | | | | TAP | | | | | |
|---|---|---|---|---|---|---|---|---|---|---|
| trip_id | route_no | bus plate | driver_code | departure_at | tap_id | trip_id | card_number | tap_at | fare_paid | channel / mode |
| 1 | 101 | RAC 175 R | DRV027 | 2026-11-01 06:25 | 1 | 1 | TG1479208041 | 06:28:35 | 230 | Bus card |
| 2 | 101 | RAE 912 L | DRV042 | 2026-11-01 07:30 | 2 | 1 | TG7121400233 | 06:28:43 | 230 | Bus card |

| PAYMENT_CHANNEL | | AGENT_CENTER | | | CARD_TOPUP | | | | | | CARD_SALE | | | | |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| channel_id | name | center_id | name | district_id | topup_id | card | center_id | channel_id | amount | topup_at | sale_id | card | center_id | sold_at | price |
| 1 | MTN MoMo | 1 | Nyabugogo Agent Centre | 1 | 1291 | TG1479208041 | 1 | 1 | 1000 | 2026-11-03 07:57 | 1 | TG8224067766 | 6 | 2026-11-05 18:27 | 500 |
| 2 | Airtel Money | 6 | Kabuga Agent Centre | 2 | 1293 | TG1479208041 | 4 | 3 | 3000 | 2026-11-07 07:58 | | | | | |
| 3 | BK | | | | | | | | | | | | | | |
| 4 | Cash | | | | | | | | | | | | | | |

**Removed:** transitive dependencies. Every non-key column now depends on the key, the whole key, and nothing but the key.

## Many-to-many relationships and their junction tables
- BUS_CARD ↔ TRIP (a card rides many trips; a trip carries many cards) → **TAP**
- BUS_CARD ↔ AGENT_CENTER (a card is loaded at many centres; a centre loads many cards) → **CARD_TOPUP**

## Two design decisions to explain
1. **TAP keeps fare_paid** although ROUTE has a fare: prices change, and a past boarding must keep the price paid that day. This is history, not duplication.
2. **TAP.card_number is optional**: a MoMo QR boarding has no card (3,392 rows in the file).

## Final list: 14 tables
DISTRICT, STOP, ROUTE, OPERATOR, BUS_TYPE, BUS, DRIVER, TRIP, BUS_CARD, TAP, PAYMENT_CHANNEL, AGENT_CENTER, CARD_TOPUP, CARD_SALE.

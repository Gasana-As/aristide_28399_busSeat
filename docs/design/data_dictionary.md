# Data dictionary — BusSeat (Kigali)
**DUSHIMIMANA GASANA Aristide · 28399 · Group B · Phase II**

Conventions: every table has a surrogate primary key filled by an Oracle sequence (`NUMBER`, never changes, no business meaning). Business identifiers (plate, card number, route number) are kept as UNIQUE columns. All constraints will be named: `pk_`, `fk_<child>_<parent>`, `uq_`, `ck_`, `nn_`.

## 1. DISTRICT — Kigali districts
| Column | Data type | Null? | Constraint | Description |
|---|---|---|---|---|
| district_id | NUMBER(4) | No | PK | Surrogate key |
| district_name | VARCHAR2(40) | No | UQ | Gasabo, Kicukiro, Nyarugenge |

## 2. STOP — bus stops and terminals
| Column | Data type | Null? | Constraint | Description |
|---|---|---|---|---|
| stop_id | NUMBER(6) | No | PK | Surrogate key |
| stop_name | VARCHAR2(60) | No | UQ, CK trimmed | e.g. Nyabugogo, Downtown |
| district_id | NUMBER(4) | No | FK → DISTRICT | District of the stop |

## 3. ROUTE — numbered route between two stops
| Column | Data type | Null? | Constraint | Description |
|---|---|---|---|---|
| route_id | NUMBER(6) | No | PK | Surrogate key |
| route_no | VARCHAR2(10) | No | UQ | Route number shown on the bus, e.g. 101 |
| from_stop_id | NUMBER(6) | No | FK → STOP | Start stop |
| to_stop_id | NUMBER(6) | No | FK → STOP, CK ≠ from_stop_id | End stop |
| distance_km | NUMBER(5,1) | No | CK > 0 | Length of the route |
| fare_rwf | NUMBER(6) | No | CK > 0 | Current fare in RWF |

## 4. OPERATOR — bus company
| Column | Data type | Null? | Constraint | Description |
|---|---|---|---|---|
| operator_id | NUMBER(4) | No | PK | Surrogate key |
| operator_name | VARCHAR2(60) | No | UQ | Company name |

## 5. BUS_TYPE — kind of vehicle
| Column | Data type | Null? | Constraint | Description |
|---|---|---|---|---|
| bus_type_id | NUMBER(4) | No | PK | Surrogate key |
| type_name | VARCHAR2(20) | No | UQ | Bus, Coaster |
| capacity | NUMBER(3) | No | CK 1–100 | Places; depends on the type, not on the plate (3NF) |

## 6. BUS — one vehicle
| Column | Data type | Null? | Constraint | Description |
|---|---|---|---|---|
| bus_id | NUMBER(6) | No | PK | Surrogate key |
| plate_no | VARCHAR2(12) | No | UQ, CK format `RA? 999 ?` | Rwandan plate |
| bus_type_id | NUMBER(4) | No | FK → BUS_TYPE | Type (gives capacity) |
| operator_id | NUMBER(4) | No | FK → OPERATOR | Owner company |

## 7. DRIVER
| Column | Data type | Null? | Constraint | Description |
|---|---|---|---|---|
| driver_id | NUMBER(6) | No | PK | Surrogate key |
| driver_code | VARCHAR2(10) | No | UQ | Staff code, e.g. DRV027 |
| full_name | VARCHAR2(80) | No | — | Driver name (fictional data) |
| operator_id | NUMBER(4) | No | FK → OPERATOR | Employer |

## 8. TRIP — one bus, one driver, one route, one departure
| Column | Data type | Null? | Constraint | Description |
|---|---|---|---|---|
| trip_id | NUMBER(10) | No | PK | Surrogate key |
| source_trip_no | NUMBER(10) | Yes | UQ | trip_no from the raw file (NULL for trips created later) |
| route_id | NUMBER(6) | No | FK → ROUTE | Route driven |
| bus_id | NUMBER(6) | No | FK → BUS | Vehicle |
| driver_id | NUMBER(6) | **Yes** | FK → DRIVER (SET NULL) | Driver; NULL if the driver record is removed |
| departure_at | DATE | No | — | First tap of the trip, to the minute |

## 9. BUS_CARD — a passenger's card
| Column | Data type | Null? | Constraint | Description |
|---|---|---|---|---|
| card_id | NUMBER(8) | No | PK | Surrogate key |
| card_number | VARCHAR2(12) | No | UQ, CK `TG` + 10 digits | Number printed on the card |
| age_group | VARCHAR2(5) | No | CK in (18-24, 25-34, 35-44, 45-59, 60+) | Holder's age group (no name stored) |
| balance_rwf | NUMBER(8) | No | DEFAULT 0, CK ≥ 0 | Money on the card; top-ups minus fares |
| card_status | VARCHAR2(10) | No | DEFAULT 'ACTIVE', CK in (ACTIVE, BLOCKED, LOST) | A lost card is blocked, never deleted |

## 10. TAP — one boarding (junction BUS_CARD ↔ TRIP)
| Column | Data type | Null? | Constraint | Description |
|---|---|---|---|---|
| tap_id | NUMBER(12) | No | PK | Surrogate key (tap_id from the file) |
| trip_id | NUMBER(10) | No | FK → TRIP (CASCADE) | Trip boarded |
| card_id | NUMBER(8) | **Yes** | FK → BUS_CARD | Card used; NULL for MoMo QR |
| tap_at | DATE | No | DEFAULT SYSDATE | Time of boarding |
| fare_paid_rwf | NUMBER(6) | No | CK > 0 | Fare actually paid that day (kept even if the route fare changes) |
| payment_mode | VARCHAR2(10) | No | CK in (BUS_CARD, MOMO_QR); CK card required when BUS_CARD | How the passenger paid |

## 11. PAYMENT_CHANNEL
| Column | Data type | Null? | Constraint | Description |
|---|---|---|---|---|
| channel_id | NUMBER(4) | No | PK | Surrogate key |
| channel_name | VARCHAR2(20) | No | UQ | MTN MoMo, Airtel Money, BK, Cash |

## 12. AGENT_CENTER — where cards are sold and loaded
| Column | Data type | Null? | Constraint | Description |
|---|---|---|---|---|
| center_id | NUMBER(4) | No | PK | Surrogate key |
| center_name | VARCHAR2(60) | No | UQ | e.g. Nyabugogo Agent Centre |
| district_id | NUMBER(4) | No | FK → DISTRICT | District of the centre |

## 13. CARD_TOPUP — money loaded on a card (junction BUS_CARD ↔ AGENT_CENTER)
| Column | Data type | Null? | Constraint | Description |
|---|---|---|---|---|
| topup_id | NUMBER(10) | No | PK | Surrogate key (topup_id from the file) |
| card_id | NUMBER(8) | No | FK → BUS_CARD | Card loaded |
| center_id | NUMBER(4) | No | FK → AGENT_CENTER | Where |
| channel_id | NUMBER(4) | No | FK → PAYMENT_CHANNEL | How it was paid |
| amount_rwf | NUMBER(7) | No | CK 100–100000 | Amount loaded |
| topup_at | DATE | No | DEFAULT SYSDATE | When |

## 14. CARD_SALE — sale of a new card
| Column | Data type | Null? | Constraint | Description |
|---|---|---|---|---|
| sale_id | NUMBER(8) | No | PK | Surrogate key |
| card_id | NUMBER(8) | No | FK → BUS_CARD, **UQ** | A card is sold only once |
| center_id | NUMBER(4) | No | FK → AGENT_CENTER | Where it was sold |
| sold_at | DATE | No | DEFAULT SYSDATE | When |
| price_rwf | NUMBER(5) | No | DEFAULT 500, CK ≥ 0 | Card price |

## Foreign keys and delete rules
| Foreign key | Child → Parent | Rule | Why |
|---|---|---|---|
| fk_tap_trip | TAP → TRIP | **ON DELETE CASCADE** | A boarding has no meaning without its trip |
| fk_trip_driver | TRIP → DRIVER | **ON DELETE SET NULL** | If a driver record is removed, the trip history stays |
| fk_tap_bus_card | TAP → BUS_CARD | NO ACTION | Cards are blocked, never deleted; boarding history stays |
| fk_card_topup_bus_card | CARD_TOPUP → BUS_CARD | NO ACTION | Money records must never disappear |
| fk_card_sale_bus_card | CARD_SALE → BUS_CARD | NO ACTION | Same reason |
| fk_card_topup_agent_center, fk_card_sale_agent_center | → AGENT_CENTER | NO ACTION | A centre with history can only be closed, not deleted |
| fk_card_topup_payment_channel | → PAYMENT_CHANNEL | NO ACTION | Same |
| fk_trip_route, fk_trip_bus | TRIP → ROUTE / BUS | NO ACTION | Trip history must stay |
| fk_bus_bus_type, fk_bus_operator, fk_driver_operator | → BUS_TYPE / OPERATOR | NO ACTION | Reference data in use cannot vanish |
| fk_route_stop_from, fk_route_stop_to | ROUTE → STOP | NO ACTION | Same |
| fk_stop_district, fk_agent_center_district | → DISTRICT | NO ACTION | Same |

## Referential actions in Oracle
| Rule | Supported? | What happens to the children |
|---|---|---|
| ON DELETE CASCADE | Yes | Deleted together with the parent |
| ON DELETE SET NULL | Yes (FK column must be nullable) | Kept; their FK becomes NULL |
| NO ACTION (default) | Yes | Parent delete refused while children exist (ORA-02292) |
| ON UPDATE CASCADE | **No** | Not needed: surrogate keys never change |

## Expected row counts after loading (Phase IV)
DISTRICT 3 · STOP 13 · ROUTE 12 · OPERATOR 3 · BUS_TYPE 2 · BUS 36 · DRIVER 45 · TRIP 2,075 · BUS_CARD 900 · PAYMENT_CHANNEL 4 · AGENT_CENTER 6 · CARD_TOPUP 2,661 · CARD_SALE 383 · TAP 41,650 raw minus 30 duplicates and the 25 rows without a time (decided in Phase IV cleaning).

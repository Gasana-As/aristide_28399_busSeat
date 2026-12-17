# BusSeat - Kigali Bus Card and Boarding System

| | |
|---|---|
| **Student** | DUSHIMIMANA GASANA Aristide |
| **Student ID** | 28399 |
| **Group** | B |
| **Course** | INSY 8311 - Database Development with PL/SQL (AUCA), Instructor: Eric Maniraguha |
| **PDB** | `b_28399_aristide_busseat_db` (owner `aristide_admin`) |
| **Database** | Oracle AI Database 26ai Free (23.26), CDB `FREE` |
| **Data** | **SIMULATED** Kigali bus-card data (see [data/dataset_card.md](data/dataset_card.md)) |

---

## 1. Problem and objectives

**Problem statement.** Kigali buses are paid with a contactless bus card. Passengers buy the card
(500 RWF) and load money on it at agent centres or by mobile money, then tap it on the bus reader.
Since December 2025 the city's "Generation 2" model makes buses leave at scheduled times whatever
the number of passengers. As a result, some departures run almost empty while others are full.
Operators have the tap data but no simple way to see which route and hour slots waste a bus.
At the counter and on the bus, the money rules (minimum top-up, enough balance, blocked or lost
cards, full bus) must be enforced reliably, and changes to the network must be controlled and audited.

**Main objective.** Build an Oracle database with PL/SQL that records bus-card sales, top-ups and
boardings, enforces the rules inside the database, and scores every route/hour slot for
**low-occupancy risk**.

**Specific objectives**
1. Normalise the raw tap and top-up data to 3NF (14 tables) and load it with full validation.
2. Implement sale, top-up and boarding in PL/SQL with clear error codes (ORA-200xx), row locking and all-or-nothing group boarding.
3. Compute a low-occupancy risk score per route and departure hour (package with BULK COLLECT / FORALL).
4. Block changes to routes, buses and drivers on weekdays and public holidays, and audit every attempt.
5. Apply least privilege (clerk and analyst roles) and protect against SQL injection.
6. Give users a live interface (web app) that calls the PL/SQL and shows the risk dashboard.

## 2. Data source

| Item | Value |
|---|---|
| Files | [data/raw/kigali_bus_taps_SIMULATED.csv](data/raw/kigali_bus_taps_SIMULATED.csv) (41,650 rows, 19 columns, 6.9 MB) · [data/raw/kigali_card_topups_SIMULATED.csv](data/raw/kigali_card_topups_SIMULATED.csv) (2,661 rows) |
| Source | Generated with a Python script (random seed 28399) |
| Licence | Own work, free to use for education; no personal data |
| Period | 1-30 November 2026 |
| Content | 12 routes, 13 real Kigali stops, 3 fictional operators, 36 buses, 45 drivers, 900 cards, 6 agent centres, 4 payment channels (MTN MoMo, Airtel Money, BK, Cash) |

**Why simulated data:** no open, licensed Kigali bus-card dataset was available. The lecturer
allowed the change, on condition that it is explained. The data is clearly labelled SIMULATED
everywhere. Stops and districts are real places; operators, plates, drivers and cards are invented.
Deliberate quality problems were planted (wrong spellings, text fares, empty times, duplicates),
so that the cleaning in Phase IV is real work. Details: [data/dataset_card.md](data/dataset_card.md).

## 3. Business process (Phase I)

Modelled in **draw.io** as a swimlane diagram (passenger, agent centre, bus reader, operator, system).

- Source: [docs/business_process/BusSeat_business_process.drawio](docs/business_process/BusSeat_business_process.drawio)
- Diagram: [docs/business_process/business_process_diagram.pdf](docs/business_process/business_process_diagram.pdf)
- Explanation: [docs/business_process/business_process_explanation.pdf](docs/business_process/business_process_explanation.pdf)
- Published diagram: YOUR_LINK

## 4. Database design (Phase II)

14 tables in 3NF: `district, stop, route, operator, bus_type, bus, driver, trip, bus_card, tap,
payment_channel, agent_center, card_topup, card_sale`.
Phases V-VI add `route_hour_stats, plsql_test_log, public_holiday, audit_log`.

![ERD](docs/design/erd.png)

- Normalisation UNF → 3NF with real rows: [docs/design/normalization.md](docs/design/normalization.md)
- Data dictionary: [docs/design/data_dictionary.md](docs/design/data_dictionary.md)

## 5. How to run (in order)

Paths are relative to the repository folder. Every script starts with a header giving the student,
project and the user to run it as. `<your_password>` is a placeholder: no password is stored in this repository.

**Phase III - PDB (SQL\*Plus `sqlplus / as sysdba`)**

| # | Script | Does |
|---|---|---|
| 1 | `database/setup/01_create_pdb.sql` | creates and opens the PDB |
| 2 | `database/setup/02_create_user.sql` | creates `aristide_admin` |
| 3 | `database/setup/03_tablespaces.sql` | BUSSEAT_DATA / _IDX / _TEMP |
| 4 | `database/setup/04_archive_log.sql` | ARCHIVELOG mode |
| 5 | `database/setup/05_verify.sql` | checks everything |

**Phase IV - tables and data** (as `aristide_admin`:
`sqlplus aristide_admin/<your_password>@localhost:1521/b_28399_aristide_busseat_db`)

| # | Script | Does |
|---|---|---|
| 6 | `database/ddl/01_create_tables.sql` | 14 tables + sequences |
| 7 | `database/ddl/02_constraints.sql` | named PK, FK, UNIQUE, CHECK |
| 8 | `database/dml/03_staging_tables.sql` | staging tables |
| 9 | Command Prompt, in the repository folder: `sqlldr aristide_admin/<your_password>@localhost:1521/b_28399_aristide_busseat_db control=database\dml\stg_taps.ctl` and the same with `stg_topups.ctl` | loads the raw CSVs |
| 10 | `database/dml/03b_staging_checks.sql` | counts the data problems |
| 11 | `database/dml/04_clean.sql` | 9 logged cleaning steps |
| 12 | `database/dml/05_load_tables.sql` | loads the 14 tables |
| 13 | `database/ddl/03_indexes.sql` | 17 indexes (plan before/after) |
| 14 | `database/ddl/04_views.sql` | 6 views |
| 15 | `tests/database/05_constraint_tests.sql`, `06_delete_rule_tests.sql`, `07_validation.sql` | proofs |

**Phase V - PL/SQL**

| # | Script | Does |
|---|---|---|
| 16 | `plsql/functions/01..04_*.sql` | 4 functions |
| 17 | `plsql/procedures/01..05_*.sql` | 5 procedures |
| 18 | `plsql/packages/01_route_hour_stats_table.sql`, `02_..._spec.sql`, `03_..._body.sql` | analytics package |
| 19 | `plsql/analytics/01_window_functions.sql` | window functions |
| 20 | `tests/plsql/02_procedures_quick_test.sql`, `03_package_test.sql` | quick tests |
| 21 | `tests/plsql/04_test_log_table.sql`, `05_full_tests.sql` | 30 tests → `plsql_test_log` |

**Phase VI - rules, security, audit**

| # | Script | Does |
|---|---|---|
| 22 | `plsql/triggers/01_holiday_audit_setup.sql` | holidays, audit log, rule, autonomous audit |
| 23 | `plsql/triggers/02_triggers.sql` | row and compound triggers |
| 24 | `tests/plsql/06_holiday_audit_test.sql`, `07_trigger_test.sql` | rule and trigger proofs |
| 25 | `plsql/security/03_roles_privileges.sql`, then `tests/plsql/08_roles_test.sql` | roles and least privilege |
| 26 | `plsql/security/04_sql_injection_demo.sql` | SQL injection demo |
| 27 | `trace/01_trace_session.sql`, `trace/02_trace_results.sql` | SQL trace (results in `trace/trace_results.txt`) |
| 28 | `queries/audit_log_queries.sql` | audit reports |

**Phase VII - innovation:** see [innovation/README.md](innovation/README.md).

## 6. PL/SQL, triggers and security (summary)

| Part | Objects |
|---|---|
| Functions | `fn_card_balance`, `fn_trip_passengers`, `fn_trip_occupancy_pct`, `fn_can_board` |
| Procedures | `pr_sell_card`, `pr_top_up_card` (OUT balance), `pr_board_bus` (SELECT … FOR UPDATE), `pr_block_card` (IN OUT), `pr_board_group` (SAVEPOINT, all or nothing) |
| Package | `pkg_busseat_analytics`: explicit cursor, BULK COLLECT LIMIT 100, FORALL insert, private function, low-occupancy risk score |
| Window functions | ROW_NUMBER, RANK, DENSE_RANK, LAG, LEAD, running SUM, PARTITION BY, NTILE |
| Tests | 30 tests (10 normal, 7 edge, 13 invalid), all PASS, logged in `plsql_test_log` |
| Rule | no change to route, bus or driver on weekdays (Mon-Fri) or Rwanda public holidays |
| Triggers | `trg_route_restrict`, `trg_bus_restrict` (row level), `trg_driver_compound` (compound: one check and one audit row per statement) |
| Audit | `audit_log` written by `pr_log_audit` (PRAGMA AUTONOMOUS_TRANSACTION, kept even after a rollback) |
| Roles | `busseat_clerk` (executes the card procedures only, no table access), `busseat_analyst` (read-only reports + package) |
| Injection | bind variables; unsafe demo leaked 902 cards, safe version 0 |
| Performance | SQL trace: index 2 blocks/execution vs full scan 247 |

Full Phase VI report: [docs/phase6_report.pdf](docs/phase6_report.pdf)

## 7. Innovation

**BusSeat Kigali web app** (Python 3.12 + Streamlit), connected live to the PDB. It lets clerks sell
cards and top up (MoMo / Airtel / BK / Cash), lets the bus reader board passengers, shows the
**low-occupancy risk dashboard** (114 HIGH-risk route/hour slots, for example route 110 at 21h runs
98.6 % empty), and lets a manager try a network change. The app only calls the PL/SQL: a weekday fare
change from the app is still refused by `trg_route_restrict` (ORA-20051) and audited.
Details, setup and screenshots: [innovation/README.md](innovation/README.md).

## 8. Data pipeline, challenges and future work

![Data pipeline](docs/pipeline/data_pipeline.png)

Raw CSV (data/raw) → quality check and 3NF design → PDB → SQL\*Loader, cleaning and loading →
PL/SQL business logic → triggers, audit and roles → web app → what clerks, readers, planners and managers see.

**Challenges and how they were solved**

| Challenge | Solution |
|---|---|
| No open, licensed Kigali bus-card dataset | Simulated data, clearly labelled, with planted quality problems (approved by the lecturer) |
| Dirty data: 60 stop spellings, 40 text fares, 25 empty times, 30 duplicates, 20 channel spellings | 9 logged cleaning steps, rejects table, validation source = loaded + rejected (difference 0) |
| Oracle 26ai differs from the course notes (CDB `FREE`, no EM Express, PDB creation failed silently) | `FILE_NAME_CONVERT` with real paths; SQL\*Plus checks instead of EM Express |
| `ORA-01017` for the admin user | `ALTER USER … ACCOUNT UNLOCK` and a password reset |
| draw.io arrows missing in the ERD | edge ids clashed with box ids; renamed |
| A test showed `pr_board_group` failing with `ORA-01086` for 11 people | fixed: the size check is raised before the savepoint is used |
| Windows Smart App Control blocked `tkprof.exe` and the `oracledb` Python driver | security left on; trace read from `V$SQL` / `DBMS_XPLAN`; the app uses SQL\*Plus |

**Future work**
- Use real tap data from an operator, to measure real empty departures.
- A nightly `DBMS_SCHEDULER` job that refreshes the risk score and alerts the planner by e-mail.
- Forecast demand per route and hour, to set timetables before buses leave empty.
- A passenger mobile view (balance, history, card blocking) through Oracle REST Data Services.
- Mobile-money API callbacks, so that MoMo and Airtel top-ups arrive without a clerk.

## 9. Repository structure

```
aristide_28399_busSeat/
├── README.md
├── data/                 raw/ · dataset_card.md
├── docs/                 research/ · proposal/ · business_process/ · design/ · pipeline/ · presentation/ · phase6_report.pdf
├── database/             setup/ · ddl/ · dml/
├── plsql/                functions/ · procedures/ · packages/ · analytics/ · triggers/ · security/
├── queries/              audit log queries
├── tests/                database/ · plsql/
├── trace/                trace scripts and results
├── innovation/           README.md · app.py · requirements.txt · screenshots/
└── screenshots/          evidence for every phase
```

## 10. References

- AC Group. (2020). *Tap&Go solutions* [Presentation]. SSATP / UITP. https://ssatp.org/sites/default/files/publication/AC%20Group%20-%20Tap%26Go%20_%20UITP%20Presentation%20Vf.pdf
- Arabghalizi, T., & Labrinidis, A. (2020). Data-driven bus crowding prediction models using context-specific features. *ACM Transactions on Data Science*. https://doi.org/10.1145/3406962
- Codd, E. F. (1970). A relational model of data for large shared data banks. *Communications of the ACM, 13*(6), 377-387. https://doi.org/10.1145/362384.362685
- Oracle. (n.d.). *Oracle Database PL/SQL language reference, 23ai*. Oracle Corporation. https://docs.oracle.com/en/database/oracle/oracle-database/23/lnpls/
- Oracle. (n.d.). *Oracle Database security guide, 23ai*. Oracle Corporation. https://docs.oracle.com/en/database/oracle/oracle-database/23/dbseg/
- Oracle. (n.d.). *Oracle Database SQL tuning guide, 23ai*. Oracle Corporation. https://docs.oracle.com/en/database/oracle/oracle-database/23/tgsql/
- The New Times. (2019). FEATURED: Tap&Go and the myth that surrounds it. https://www.newtimes.co.rw/article/167806/News/featured-tapgo-and-the-myth-that-surrounds-it
- The New Times. (2025, December 9). Kigali commuters hail new public transport model. https://allafrica.com/stories/202512090228.html
- Transitec. (2023). *Kigali* [Public transport case study for AFD and SSATP]. MobiliseYourCity. https://www.mobiliseyourcity.net/sites/default/files/2023-06/Kigali_vf.pdf

More sources with notes: [docs/research/research_log.md](docs/research/research_log.md).

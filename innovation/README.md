# Innovation: BusSeat Kigali web app (live on Oracle)

**Student:** DUSHIMIMANA GASANA Aristide · **ID:** 28399 · **Group:** B
**Project:** BusSeat - Kigali Bus Card and Boarding System
**PDB:** `b_28399_aristide_busseat_db` · **Data:** SIMULATED Kigali data

## What it does

A small web app that agent-centre clerks, bus readers and planners can use. It is
connected **live** to the Oracle PDB. The app only **shows data and calls the PL/SQL**.
Every business rule stays inside Oracle, so the app cannot bypass it.

| Screen | Who uses it | What it calls in Oracle |
|---|---|---|
| Agent centre | clerk at an agent centre | `fn_card_balance`, `pr_top_up_card` (MTN MoMo / Airtel Money / BK / Cash), `pr_sell_card` |
| Board a bus | the bus card reader | `fn_can_board`, `pr_board_bus`, `fn_trip_passengers`, `fn_trip_occupancy_pct` |
| Risk dashboard | network planner | `pkg_busseat_analytics.pr_refresh_stats`, table `route_hour_stats` |
| Network change & audit | operations manager | `UPDATE route` (guarded by trigger `trg_route_restrict`), `fn_dml_allowed`, `audit_log` |

**Innovation option:** *Advanced analytics* (the low-occupancy **risk score** per route
and hour, computed in PL/SQL) delivered through a *user interface*.
risk score = 100 − average % full. HIGH ≥ 70 (buses less than 30 % full), MEDIUM 40–69.9, LOW < 40.
It tells the operator which route/hour slots run almost empty buses, so that buses can be
moved to busy hours.

## Rules stay in PL/SQL (proof)

| Action in the app | Who refuses it | Result shown |
|---|---|---|
| Top up 50 RWF | `pr_top_up_card` | `ORA-20025: Top-up must be between 100 and 100,000 RWF.` |
| Board with a lost or blocked card, low balance, or a full bus | `fn_can_board` / `pr_board_bus` | `ORA-20027: Boarding refused: …` |
| Change a route fare on a weekday or a holiday | trigger `trg_route_restrict` | `ORA-20051: Change to ROUTE refused: DENIED - WEEKDAY THU`, and an audit row is written |

## Tools and versions

| Tool | Version |
|---|---|
| Python | 3.12 |
| Streamlit | 1.40 or newer |
| pandas | 2.0 or newer |
| Oracle AI Database 26ai Free | 23.26 |
| SQL\*Plus (Oracle client) | 23.26 |

**Why SQL\*Plus and not `python-oracledb`:** on this laptop, Windows *Smart App Control*
blocked a compiled file inside the `oracledb` package (`DLL load failed … An Application
Control policy has blocked this file`). Security was not switched off. Instead the app
talks to Oracle through SQL\*Plus, Oracle's own client, which already runs on the laptop.

**Safety:**
- Typed values are passed as quoted SQL literals, with every `'` doubled (`lit()` in
  `app.py`). Typed text can therefore never close the string and add SQL, which protects
  against SQL injection.
- Numbers are converted with `int()` before they are used.
- The password is passed to SQL\*Plus on standard input, never on the command line.

## How to connect it to your PDB and run it

1. Make sure the PDB is open and the listener is running (SQL\*Plus works).
2. Open **Command Prompt** (cmd):

```
cd C:\Users\HP\Documents\aristide_28399_busSeat\innovation
py -m pip install -r requirements.txt
set BUSSEAT_PASSWORD=<your_password>
py -m streamlit run app.py
```

3. The browser opens `http://localhost:8501`. The header must say
   *Live on Oracle PDB B_28399_ARISTIDE_BUSSEAT_DB*.

Optional environment variables (the defaults are shown):

| Variable | Default |
|---|---|
| `BUSSEAT_USER` | `aristide_admin` |
| `BUSSEAT_DSN` | `localhost:1521/b_28399_aristide_busseat_db` |
| `BUSSEAT_SQLPLUS` | `sqlplus` (give the full path if it is not on PATH) |

The password is **never** stored in the code or in the repository. `set` keeps it only
while that cmd window is open.

## Screenshots

| | |
|---|---|
| Card balance | ![balance](screenshots/app_01_balance.png) |
| Top-up by MTN MoMo | ![top-up](screenshots/app_02_topup.png) |
| Top-up below 100 RWF refused by PL/SQL | ![refused](screenshots/app_03_topup_refused.png) |
| Boarding a bus | ![board](screenshots/app_04_board.png) |
| Risk dashboard | ![risk](screenshots/app_05_risk_dashboard.png) |
| Weekday fare change refused by the trigger, with the audit log | ![trigger](screenshots/app_06_trigger_refused.png) |

## Files

| File | Purpose |
|---|---|
| `app.py` | the Streamlit app |
| `requirements.txt` | Python packages |
| `screenshots/` | evidence from the live demo |

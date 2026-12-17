/* =====================================================================
   Student : DUSHIMIMANA GASANA Aristide      ID : 28399     Group : B
   Project : BusSeat - Kigali Bus Card and Boarding System
   PDB     : b_28399_aristide_busseat_db
   File    : database/ddl/04_views.sql                    (Phase IV - Task 6)
   Run as  : aristide_admin
   Purpose : Six views:
     vw_tap_details        REPORTING  - one readable line per boarding
     vw_trip_occupancy     one row per trip: passengers, places, % full
     vw_daily_route_sales  SUMMARY    - GROUP BY day and route
     vw_card_activity      SUMMARY    - money in and money out per card
     vw_active_cards       PROTECTED  - WITH CHECK OPTION
     vw_route_list         PROTECTED  - WITH READ ONLY
   ===================================================================== */

SET ECHO ON
SPOOL C:\Users\HP\Documents\aristide_28399_busSeat\screenshots\phase4_views_output.txt

-- 1) REPORTING: every boarding with trip, route, bus, driver and card
CREATE OR REPLACE VIEW vw_tap_details AS
SELECT tp.tap_id,
       tp.tap_at,
       tp.payment_mode,
       tp.fare_paid_rwf,
       c.card_number,
       c.age_group,
       t.trip_id,
       t.departure_at,
       r.route_no,
       fs.stop_name   AS from_stop,
       ts.stop_name   AS to_stop,
       b.plate_no,
       bt.type_name   AS bus_type,
       o.operator_name,
       d.full_name    AS driver_name
FROM   tap tp
JOIN   trip t          ON t.trip_id      = tp.trip_id
JOIN   route r         ON r.route_id     = t.route_id
JOIN   stop fs         ON fs.stop_id     = r.from_stop_id
JOIN   stop ts         ON ts.stop_id     = r.to_stop_id
JOIN   bus b           ON b.bus_id       = t.bus_id
JOIN   bus_type bt     ON bt.bus_type_id = b.bus_type_id
JOIN   operator o      ON o.operator_id  = b.operator_id
LEFT JOIN driver d     ON d.driver_id    = t.driver_id
LEFT JOIN bus_card c   ON c.card_id      = tp.card_id;

-- 2) One row per trip: passengers, places, % full, weekday and hour
--    day_of_week: 1 = Monday ... 7 = Sunday (days since the ISO week start)
CREATE OR REPLACE VIEW vw_trip_occupancy AS
SELECT t.trip_id,
       t.route_id,
       r.route_no,
       b.plate_no,
       bt.type_name                                         AS bus_type,
       t.departure_at,
       (TRUNC(t.departure_at) - TRUNC(t.departure_at, 'IW')) + 1 AS day_of_week,
       TO_NUMBER(TO_CHAR(t.departure_at, 'HH24'))           AS dep_hour,
       bt.capacity,
       NVL(p.passengers, 0)                                 AS passengers,
       NVL(p.revenue_rwf, 0)                                AS revenue_rwf,
       ROUND(100 * NVL(p.passengers, 0) / bt.capacity, 2)   AS occupancy_pct
FROM   trip t
JOIN   route r     ON r.route_id     = t.route_id
JOIN   bus b       ON b.bus_id       = t.bus_id
JOIN   bus_type bt ON bt.bus_type_id = b.bus_type_id
LEFT JOIN (SELECT trip_id, COUNT(*) AS passengers, SUM(fare_paid_rwf) AS revenue_rwf
           FROM   tap
           GROUP  BY trip_id) p ON p.trip_id = t.trip_id;

-- 3) SUMMARY: per day and route - trips, passengers, places, revenue
CREATE OR REPLACE VIEW vw_daily_route_sales AS
SELECT TRUNC(departure_at)                                   AS travel_day,
       route_no,
       COUNT(*)                                              AS trips,
       SUM(passengers)                                       AS passengers,
       SUM(capacity)                                         AS places_offered,
       ROUND(100 * SUM(passengers) / SUM(capacity), 2)       AS occupancy_pct,
       SUM(revenue_rwf)                                      AS revenue_rwf
FROM   vw_trip_occupancy
GROUP  BY TRUNC(departure_at), route_no;

-- 4) SUMMARY: per card - money loaded, fares paid, number of boardings
CREATE OR REPLACE VIEW vw_card_activity AS
SELECT c.card_id,
       c.card_number,
       c.age_group,
       c.card_status,
       c.balance_rwf,
       NVL(tu.topups, 0)       AS topups,
       NVL(tu.loaded_rwf, 0)   AS loaded_rwf,
       NVL(tp.boardings, 0)    AS boardings,
       NVL(tp.fares_rwf, 0)    AS fares_rwf
FROM   bus_card c
LEFT JOIN (SELECT card_id, COUNT(*) AS topups, SUM(amount_rwf) AS loaded_rwf
           FROM card_topup GROUP BY card_id) tu ON tu.card_id = c.card_id
LEFT JOIN (SELECT card_id, COUNT(*) AS boardings, SUM(fare_paid_rwf) AS fares_rwf
           FROM tap WHERE card_id IS NOT NULL GROUP BY card_id) tp ON tp.card_id = c.card_id;

-- 5) PROTECTED (WITH CHECK OPTION): the agent centres work only on
--    ACTIVE cards. Through this view nobody can insert a card, or change
--    one, so that it is no longer ACTIVE (blocking needs the procedure).
CREATE OR REPLACE VIEW vw_active_cards AS
SELECT card_id, card_number, age_group, balance_rwf, card_status
FROM   bus_card
WHERE  card_status = 'ACTIVE'
WITH CHECK OPTION CONSTRAINT ck_vw_active_cards;

-- 6) PROTECTED (WITH READ ONLY): route list for clerks and analysts;
--    they can read it but never change it through this view.
CREATE OR REPLACE VIEW vw_route_list AS
SELECT r.route_id, r.route_no, fs.stop_name AS from_stop, ts.stop_name AS to_stop,
       r.distance_km, r.fare_rwf
FROM   route r
JOIN   stop fs ON fs.stop_id = r.from_stop_id
JOIN   stop ts ON ts.stop_id = r.to_stop_id
WITH READ ONLY CONSTRAINT ro_vw_route_list;

-- ---------------------------------------------------------------------
-- Checks
-- ---------------------------------------------------------------------
SET LINESIZE 200
SET PAGESIZE 100

-- All views VALID (expected 6 rows, VALID)
COLUMN object_name FORMAT A25
SELECT object_name, status FROM user_objects
WHERE  object_type = 'VIEW' ORDER BY object_name;

-- One query on each view
COLUMN from_stop FORMAT A12
COLUMN to_stop   FORMAT A16
COLUMN fare_rwf  CLEAR
SELECT * FROM vw_route_list ORDER BY route_no;

SELECT tap_id, TO_CHAR(tap_at, 'YYYY-MM-DD HH24:MI') AS tap_at, route_no,
       plate_no, payment_mode, fare_paid_rwf
FROM   vw_tap_details ORDER BY tap_id FETCH FIRST 5 ROWS ONLY;

SELECT route_no, bus_type, COUNT(*) AS trips,
       ROUND(AVG(occupancy_pct), 1) AS avg_occupancy_pct
FROM   vw_trip_occupancy GROUP BY route_no, bus_type ORDER BY route_no, bus_type;

SELECT * FROM vw_daily_route_sales
WHERE  travel_day = DATE '2026-11-05' ORDER BY route_no;

SELECT card_number, topups, loaded_rwf, boardings, fares_rwf
FROM   vw_card_activity ORDER BY boardings DESC FETCH FIRST 5 ROWS ONLY;

-- expected 900
SELECT COUNT(*) AS active_cards FROM vw_active_cards;

-- The protected views refuse bad changes
--   WITH READ ONLY   -> ORA-42399
UPDATE vw_route_list SET fare_rwf = 1 WHERE route_no = '101';
--   WITH CHECK OPTION -> ORA-01402
UPDATE vw_active_cards SET card_status = 'LOST' WHERE ROWNUM = 1;
ROLLBACK;

SPOOL OFF

/* =====================================================================
   Student : DUSHIMIMANA GASANA Aristide      ID : 28399     Group : B
   Project : BusSeat - Kigali Bus Card and Boarding System
   PDB     : b_28399_aristide_busseat_db
   File    : database/dml/05_load_tables.sql            (Phase IV - Task 9)
   Run as  : aristide_admin, after 04_clean.sql
   Purpose : Fill the 14 tables from the clean staging data, parents
             first, so every foreign key finds its parent.
   Notes   : - TAP and CARD_TOPUP keep the ids of the raw files.
             - BUS_CARD.balance_rwf starts at 0: the file covers November
               only and the balance before it is unknown, so it is not
               guessed. From now on the PL/SQL procedures (Phase V) add
               top-ups and subtract fares.
             - Run before the Phase VI triggers (they block weekday DML).
   ===================================================================== */

SET ECHO ON
SPOOL C:\Users\HP\Documents\aristide_28399_busSeat\screenshots\phase4_load_output.txt

-- Start from empty tables (children first) so the script can run again
DELETE FROM tap;
DELETE FROM card_topup;
DELETE FROM card_sale;
DELETE FROM trip;
DELETE FROM bus_card;
DELETE FROM bus;
DELETE FROM driver;
DELETE FROM route;
DELETE FROM agent_center;
DELETE FROM stop;
DELETE FROM payment_channel;
DELETE FROM bus_type;
DELETE FROM operator;
DELETE FROM district;

-- 1) DISTRICT: every district named in either file
INSERT INTO district (district_name)
SELECT from_district FROM stg_taps_clean
UNION
SELECT to_district   FROM stg_taps_clean
UNION
SELECT center_district FROM stg_topups_clean;

-- 2) STOP: every start and end stop, with its district
INSERT INTO stop (stop_name, district_id)
SELECT s.stop_name, d.district_id
FROM  (SELECT from_stop AS stop_name, from_district AS district_name FROM stg_taps_clean
       UNION
       SELECT to_stop, to_district FROM stg_taps_clean) s
JOIN   district d ON d.district_name = s.district_name;

-- 3) OPERATOR
INSERT INTO operator (operator_name)
SELECT DISTINCT operator FROM stg_taps_clean;

-- 4) BUS_TYPE: one capacity per type (Bus 70, Coaster 30)
INSERT INTO bus_type (type_name, capacity)
SELECT bus_type, MAX(capacity_num)
FROM   stg_taps_clean
GROUP  BY bus_type
HAVING COUNT(DISTINCT capacity_num) = 1;

-- 5) PAYMENT_CHANNEL
INSERT INTO payment_channel (channel_name)
SELECT DISTINCT channel FROM stg_topups_clean;

-- 6) AGENT_CENTER with its district
INSERT INTO agent_center (center_name, district_id)
SELECT s.agent_center, d.district_id
FROM  (SELECT DISTINCT agent_center, center_district FROM stg_topups_clean) s
JOIN   district d ON d.district_name = s.center_district;

-- 7) ROUTE: number, two stops, distance, fare
INSERT INTO route (route_no, from_stop_id, to_stop_id, distance_km, fare_rwf)
SELECT s.route_no, f.stop_id, t.stop_id, s.distance_num, s.fare_num
FROM  (SELECT DISTINCT route_no, from_stop, to_stop, distance_num, fare_num
       FROM   stg_taps_clean) s
JOIN   stop f ON f.stop_name = s.from_stop
JOIN   stop t ON t.stop_name = s.to_stop;

-- 8) BUS: plate, type, operator
INSERT INTO bus (plate_no, bus_type_id, operator_id)
SELECT s.bus_plate, bt.bus_type_id, o.operator_id
FROM  (SELECT DISTINCT bus_plate, bus_type, operator FROM stg_taps_clean) s
JOIN   bus_type bt ON bt.type_name     = s.bus_type
JOIN   operator o  ON o.operator_name  = s.operator;

-- 9) DRIVER: code, name, employer
INSERT INTO driver (driver_code, full_name, operator_id)
SELECT s.driver_code, s.driver_name, o.operator_id
FROM  (SELECT DISTINCT driver_code, driver_name, operator FROM stg_taps_clean) s
JOIN   operator o ON o.operator_name = s.operator;

-- 10) BUS_CARD: every card number, with the holder's age group
INSERT INTO bus_card (card_number, age_group)
SELECT card_number, MAX(passenger_age_group)
FROM   stg_taps_clean
WHERE  card_number IS NOT NULL
GROUP  BY card_number;

-- 11) TRIP: departure = first tap of the trip, cut to the minute
INSERT INTO trip (source_trip_no, route_id, bus_id, driver_id, departure_at)
SELECT s.trip_num, r.route_id, b.bus_id, dr.driver_id, s.departure_at
FROM  (SELECT trip_num,
              MAX(route_no)    AS route_no,
              MAX(bus_plate)   AS bus_plate,
              MAX(driver_code) AS driver_code,
              TRUNC(MIN(tap_at), 'MI') AS departure_at
       FROM   stg_taps_clean
       GROUP  BY trip_num) s
JOIN   route  r  ON r.route_no     = s.route_no
JOIN   bus    b  ON b.plate_no     = s.bus_plate
JOIN   driver dr ON dr.driver_code = s.driver_code;

-- 12) TAP: each boarding; card is NULL for MoMo QR payments
INSERT INTO tap (tap_id, trip_id, card_id, tap_at, fare_paid_rwf, payment_mode)
SELECT s.tap_no, t.trip_id, c.card_id, s.tap_at, s.fare_num, s.payment_mode
FROM   stg_taps_clean s
JOIN   trip t          ON t.source_trip_no = s.trip_num
LEFT JOIN bus_card c   ON c.card_number    = s.card_number;

-- 13) CARD_TOPUP: each load of money
INSERT INTO card_topup (topup_id, card_id, center_id, channel_id, amount_rwf, topup_at)
SELECT s.topup_no, c.card_id, a.center_id, p.channel_id, s.amount_num, s.topup_at
FROM   stg_topups_clean s
JOIN   bus_card c        ON c.card_number  = s.card_number
JOIN   agent_center a    ON a.center_name  = s.agent_center
JOIN   payment_channel p ON p.channel_name = s.channel;

-- 14) CARD_SALE: the top-up rows marked "card sold here"
INSERT INTO card_sale (card_id, center_id, sold_at, price_rwf)
SELECT c.card_id, a.center_id, s.topup_at, s.price_num
FROM   stg_topups_clean s
JOIN   bus_card c     ON c.card_number = s.card_number
JOIN   agent_center a ON a.center_name = s.agent_center
WHERE  s.card_sold_here = 'Y';

COMMIT;

-- ---------------------------------------------------------------------
-- Row counts. Expected: DISTRICT 3, STOP 13, OPERATOR 3, BUS_TYPE 2,
-- PAYMENT_CHANNEL 4, AGENT_CENTER 6, ROUTE 12, BUS 36, DRIVER 45,
-- BUS_CARD 900, TRIP 2075, TAP 41620, CARD_TOPUP 2661, CARD_SALE 383
-- ---------------------------------------------------------------------
COLUMN table_name FORMAT A16
SELECT 'DISTRICT' AS table_name, COUNT(*) AS row_count FROM district
UNION ALL SELECT 'STOP',            COUNT(*) FROM stop
UNION ALL SELECT 'OPERATOR',        COUNT(*) FROM operator
UNION ALL SELECT 'BUS_TYPE',        COUNT(*) FROM bus_type
UNION ALL SELECT 'PAYMENT_CHANNEL', COUNT(*) FROM payment_channel
UNION ALL SELECT 'AGENT_CENTER',    COUNT(*) FROM agent_center
UNION ALL SELECT 'ROUTE',           COUNT(*) FROM route
UNION ALL SELECT 'BUS',             COUNT(*) FROM bus
UNION ALL SELECT 'DRIVER',          COUNT(*) FROM driver
UNION ALL SELECT 'BUS_CARD',        COUNT(*) FROM bus_card
UNION ALL SELECT 'TRIP',            COUNT(*) FROM trip
UNION ALL SELECT 'TAP',             COUNT(*) FROM tap
UNION ALL SELECT 'CARD_TOPUP',      COUNT(*) FROM card_topup
UNION ALL SELECT 'CARD_SALE',       COUNT(*) FROM card_sale;

SPOOL OFF

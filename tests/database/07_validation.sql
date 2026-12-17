/* =====================================================================
   Student : DUSHIMIMANA GASANA Aristide      ID : 28399     Group : B
   Project : BusSeat - Kigali Bus Card and Boarding System
   PDB     : b_28399_aristide_busseat_db
   File    : database/tests/07_validation.sql          (Phase IV - Task 10)
   Run as  : aristide_admin
   Purpose : Prove the load is complete and correct:
             1) raw rows = loaded rows + rejected rows
             2) no orphan rows (every child finds its parent)
             3) business rules hold (no trip over capacity)
             4) all constraints ENABLED and VALIDATED
             5) test queries: JOIN, GROUP BY, subqueries
   ===================================================================== */

SET LINESIZE 200
SET PAGESIZE 100
SPOOL C:\Users\HP\Documents\aristide_28399_busSeat\screenshots\phase4_validation.txt

SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI') AS run_at FROM dual;

-- 1) Raw = loaded + rejected. Expected: 41650 = 41620 + 30, difference 0
SELECT (SELECT COUNT(*) FROM stg_taps)        AS raw_taps,
       (SELECT COUNT(*) FROM tap)             AS loaded_taps,
       (SELECT COUNT(*) FROM stg_tap_rejects) AS rejected_duplicates,
       (SELECT COUNT(*) FROM stg_taps) - (SELECT COUNT(*) FROM tap)
     - (SELECT COUNT(*) FROM stg_tap_rejects) AS unexplained_difference
FROM dual;

-- Expected: 2661 = 2661, and 2075 trips in both
SELECT (SELECT COUNT(*) FROM stg_topups)                   AS raw_topups,
       (SELECT COUNT(*) FROM card_topup)                   AS loaded_topups,
       (SELECT COUNT(DISTINCT trip_no) FROM stg_taps)      AS raw_trips,
       (SELECT COUNT(*) FROM trip)                         AS loaded_trips
FROM dual;

-- 2) Orphans: every child row must find its parent. Expected: all 0
SELECT 'tap without trip' AS check_name, COUNT(*) AS problems
FROM   tap x WHERE NOT EXISTS (SELECT 1 FROM trip t WHERE t.trip_id = x.trip_id)
UNION ALL
SELECT 'tap with unknown card', COUNT(*)
FROM   tap x WHERE x.card_id IS NOT NULL
AND    NOT EXISTS (SELECT 1 FROM bus_card c WHERE c.card_id = x.card_id)
UNION ALL
SELECT 'trip without route/bus', COUNT(*)
FROM   trip x WHERE NOT EXISTS (SELECT 1 FROM route r WHERE r.route_id = x.route_id)
                 OR NOT EXISTS (SELECT 1 FROM bus b WHERE b.bus_id = x.bus_id)
UNION ALL
SELECT 'top-up without card/centre/channel', COUNT(*)
FROM   card_topup x
WHERE  NOT EXISTS (SELECT 1 FROM bus_card c WHERE c.card_id = x.card_id)
   OR  NOT EXISTS (SELECT 1 FROM agent_center a WHERE a.center_id = x.center_id)
   OR  NOT EXISTS (SELECT 1 FROM payment_channel p WHERE p.channel_id = x.channel_id)
UNION ALL
SELECT 'route without stops', COUNT(*)
FROM   route x WHERE NOT EXISTS (SELECT 1 FROM stop s WHERE s.stop_id = x.from_stop_id)
                  OR NOT EXISTS (SELECT 1 FROM stop s WHERE s.stop_id = x.to_stop_id)
UNION ALL
-- 3) business rule: no trip carries more passengers than places
SELECT 'trip over capacity', COUNT(*)
FROM   vw_trip_occupancy WHERE passengers > capacity;

-- 4) Constraints not ENABLED or not VALIDATED. Expected: no rows selected
SELECT table_name, constraint_name, status, validated
FROM   user_constraints
WHERE  table_name NOT LIKE 'STG%'
AND   (status <> 'ENABLED' OR validated <> 'VALIDATED');

-- 5a) JOIN: 5 boardings with trip, route, bus and driver
COLUMN driver_name FORMAT A22
SELECT tap_id, TO_CHAR(tap_at, 'YYYY-MM-DD HH24:MI') AS tap_at, route_no,
       from_stop, to_stop, plate_no, driver_name, fare_paid_rwf
FROM   vw_tap_details ORDER BY tap_id FETCH FIRST 5 ROWS ONLY;

-- 5b) GROUP BY: money loaded per payment channel
SELECT p.channel_name, COUNT(*) AS topups, SUM(t.amount_rwf) AS total_rwf
FROM   card_topup t JOIN payment_channel p ON p.channel_id = t.channel_id
GROUP  BY p.channel_name ORDER BY total_rwf DESC;

-- 5c) GROUP BY + HAVING: operators with more than 600 trips
SELECT o.operator_name, COUNT(*) AS trips
FROM   trip t JOIN bus b ON b.bus_id = t.bus_id
JOIN   operator o ON o.operator_id = b.operator_id
GROUP  BY o.operator_name HAVING COUNT(*) > 600 ORDER BY trips DESC;

-- 5d) SUBQUERY: routes fuller than the average of all routes
SELECT route_no, ROUND(AVG(occupancy_pct), 1) AS avg_occupancy_pct
FROM   vw_trip_occupancy
GROUP  BY route_no
HAVING AVG(occupancy_pct) > (SELECT AVG(occupancy_pct) FROM vw_trip_occupancy)
ORDER  BY 2 DESC;

-- 5e) SUBQUERY (NOT EXISTS): stops where no route starts
SELECT stop_name FROM stop s
WHERE  NOT EXISTS (SELECT 1 FROM route r WHERE r.from_stop_id = s.stop_id)
ORDER  BY stop_name;

SPOOL OFF

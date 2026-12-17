/* =====================================================================
   Student : DUSHIMIMANA GASANA Aristide      ID : 28399     Group : B
   Project : BusSeat - Kigali Bus Card and Boarding System
   PDB     : b_28399_aristide_busseat_db
   File    : plsql/analytics/01_window_functions.sql       (Phase V)
   Purpose : Window (analytic) functions on the bus data.
     Q1 ROW_NUMBER / RANK / DENSE_RANK  - routes ranked by passengers
     Q2 LAG / LEAD                      - day-to-day change in passengers
     Q3 SUM() OVER running total        - top-up money collected in Nov
     Q4 PARTITION BY + ROW_NUMBER       - busiest hour of each route
     Q5 NTILE(4)                        - cards split in 4 groups by spending
   ===================================================================== */
SET LINESIZE 200
SET PAGESIZE 100

PROMPT ===== Q1  Routes ranked by passengers (ROW_NUMBER, RANK, DENSE_RANK)
SELECT r.route_no,
       COUNT(tp.tap_id)                                   AS passengers,
       ROW_NUMBER() OVER (ORDER BY COUNT(tp.tap_id) DESC) AS row_no,
       RANK()       OVER (ORDER BY COUNT(tp.tap_id) DESC) AS rnk,
       DENSE_RANK() OVER (ORDER BY COUNT(tp.tap_id) DESC) AS dense_rnk,
       ROUND(100 * RATIO_TO_REPORT(COUNT(tp.tap_id)) OVER (), 1) AS pct_of_all
FROM   route r
JOIN   trip t   ON t.route_id = r.route_id
LEFT JOIN tap tp ON tp.trip_id = t.trip_id
GROUP  BY r.route_no
ORDER  BY passengers DESC;

PROMPT ===== Q2  Passengers per day and change vs the day before (LAG / LEAD)
SELECT day,
       passengers,
       LAG(passengers)  OVER (ORDER BY day)              AS prev_day,
       passengers - LAG(passengers) OVER (ORDER BY day)  AS change,
       LEAD(passengers) OVER (ORDER BY day)              AS next_day
FROM  (SELECT TRUNC(t.departure_at) AS day, COUNT(tp.tap_id) AS passengers
       FROM   trip t JOIN tap tp ON tp.trip_id = t.trip_id
       GROUP  BY TRUNC(t.departure_at))
ORDER BY day;

PROMPT ===== Q3  Top-up money per day with running total (SUM OVER)
SELECT TRUNC(topup_at)                                       AS day,
       SUM(amount_rwf)                                       AS topped_up_rwf,
       SUM(SUM(amount_rwf)) OVER (ORDER BY TRUNC(topup_at)
                                  ROWS UNBOUNDED PRECEDING)  AS running_total_rwf
FROM   card_topup
GROUP  BY TRUNC(topup_at)
ORDER  BY day;

PROMPT ===== Q4  Busiest departure hour of each route (PARTITION BY)
SELECT route_no, hour_of_day, trips, passengers, avg_occupancy_pct
FROM  (SELECT r.route_no, s.hour_of_day, s.trips, s.passengers, s.avg_occupancy_pct,
              ROW_NUMBER() OVER (PARTITION BY s.route_id
                                 ORDER BY s.passengers DESC) AS rn
       FROM   route_hour_stats s JOIN route r ON r.route_id = s.route_id)
WHERE  rn = 1
ORDER  BY route_no;

PROMPT ===== Q5  Bus cards split into 4 equal groups by money spent (NTILE)
SELECT quartile,
       COUNT(*)          AS cards,
       MIN(spent_rwf)    AS min_spent,
       MAX(spent_rwf)    AS max_spent,
       ROUND(AVG(spent_rwf)) AS avg_spent
FROM  (SELECT tp.card_id,
              SUM(tp.fare_paid_rwf)                          AS spent_rwf,
              NTILE(4) OVER (ORDER BY SUM(tp.fare_paid_rwf) DESC) AS quartile
       FROM   tap tp
       WHERE  tp.card_id IS NOT NULL
       GROUP  BY tp.card_id)
GROUP  BY quartile
ORDER  BY quartile;

/* =====================================================================
   Student : DUSHIMIMANA GASANA Aristide      ID : 28399     Group : B
   Project : BusSeat - Kigali Bus Card and Boarding System
   PDB     : b_28399_aristide_busseat_db
   File    : plsql/packages/03_pkg_busseat_analytics_body.sql (Phase V)
   Purpose : PACKAGE BODY = how it is done.
     - explicit cursor c_slots (OPEN / FETCH / CLOSE)
     - BULK COLLECT ... LIMIT 100 (reads 100 rows per trip to the DB)
     - FORALL insert (writes the whole batch in one call)
     - private helper fn_slot_count (not in the spec, so hidden)
   Errors  : -20041 p_top outside 1 - 50
   ===================================================================== */
CREATE OR REPLACE PACKAGE BODY pkg_busseat_analytics
IS
  -- one row of the summary
  TYPE t_slot IS RECORD (
    route_id          route.route_id%TYPE,
    hour_of_day       NUMBER(2),
    trips             NUMBER,
    passengers        NUMBER,
    avg_occupancy_pct NUMBER,
    risk_score        NUMBER,
    risk_level        VARCHAR2(6)
  );
  TYPE t_slot_tab IS TABLE OF t_slot;

  -- route x hour: trips, passengers, average % full
  CURSOR c_slots IS
    SELECT t.route_id,
           TO_NUMBER(TO_CHAR(t.departure_at, 'HH24'))           AS hour_of_day,
           COUNT(*)                                             AS trips,
           SUM(NVL(p.pax, 0))                                   AS passengers,
           ROUND(AVG(100 * NVL(p.pax, 0) / bt.capacity), 2)     AS avg_occupancy_pct,
           CAST(NULL AS NUMBER)                                 AS risk_score,
           CAST(NULL AS VARCHAR2(6))                            AS risk_level
    FROM   trip t
    JOIN   bus b       ON b.bus_id = t.bus_id
    JOIN   bus_type bt ON bt.bus_type_id = b.bus_type_id
    LEFT JOIN (SELECT trip_id, COUNT(*) AS pax
               FROM   tap GROUP BY trip_id) p ON p.trip_id = t.trip_id
    GROUP BY t.route_id, TO_NUMBER(TO_CHAR(t.departure_at, 'HH24'));

  -- private: not declared in the spec
  FUNCTION fn_slot_count RETURN PLS_INTEGER IS
    l_n PLS_INTEGER;
  BEGIN
    SELECT COUNT(*) INTO l_n FROM route_hour_stats;
    RETURN l_n;
  END fn_slot_count;

  FUNCTION fn_risk_score (p_avg_occupancy_pct IN NUMBER) RETURN NUMBER IS
  BEGIN
    RETURN ROUND(GREATEST(0, LEAST(100, 100 - NVL(p_avg_occupancy_pct, 0))), 1);
  END fn_risk_score;

  FUNCTION fn_risk_level (p_risk_score IN NUMBER) RETURN VARCHAR2 IS
  BEGIN
    RETURN CASE
             WHEN p_risk_score >= c_high_from   THEN 'HIGH'
             WHEN p_risk_score >= c_medium_from THEN 'MEDIUM'
             ELSE 'LOW'
           END;
  END fn_risk_level;

  PROCEDURE pr_refresh_stats (p_rows OUT PLS_INTEGER) IS
    l_batch t_slot_tab;
  BEGIN
    DELETE FROM route_hour_stats;
    p_rows := 0;

    OPEN c_slots;
    LOOP
      FETCH c_slots BULK COLLECT INTO l_batch LIMIT 100;
      EXIT WHEN l_batch.COUNT = 0;

      FOR i IN 1 .. l_batch.COUNT LOOP          -- add the risk to each row
        l_batch(i).risk_score := fn_risk_score(l_batch(i).avg_occupancy_pct);
        l_batch(i).risk_level := fn_risk_level(l_batch(i).risk_score);
      END LOOP;

      FORALL i IN 1 .. l_batch.COUNT
        INSERT INTO route_hour_stats
               (route_id, hour_of_day, trips, passengers,
                avg_occupancy_pct, risk_score, risk_level)
        VALUES (l_batch(i).route_id, l_batch(i).hour_of_day, l_batch(i).trips,
                l_batch(i).passengers, l_batch(i).avg_occupancy_pct,
                l_batch(i).risk_score, l_batch(i).risk_level);

      p_rows := p_rows + SQL%ROWCOUNT;
    END LOOP;
    CLOSE c_slots;

    COMMIT;
    g_last_refresh := SYSDATE;
    DBMS_OUTPUT.PUT_LINE('Stats refreshed: ' || fn_slot_count || ' route/hour slots.');
  EXCEPTION
    WHEN OTHERS THEN
      IF c_slots%ISOPEN THEN CLOSE c_slots; END IF;
      ROLLBACK;
      RAISE;
  END pr_refresh_stats;

  PROCEDURE pr_show_risky (p_top IN PLS_INTEGER DEFAULT 5) IS
  BEGIN
    IF p_top IS NULL OR p_top NOT BETWEEN 1 AND 50 THEN
      RAISE_APPLICATION_ERROR(-20041, 'p_top must be 1 to 50.');
    END IF;

    DBMS_OUTPUT.PUT_LINE(RPAD('ROUTE', 7) || RPAD('HOUR', 6) || RPAD('TRIPS', 7)
                         || RPAD('PAX', 6) || RPAD('%FULL', 8) || RPAD('RISK', 7) || 'LEVEL');
    FOR r IN (SELECT ro.route_no, s.hour_of_day, s.trips, s.passengers,
                     s.avg_occupancy_pct, s.risk_score, s.risk_level
              FROM   route_hour_stats s JOIN route ro ON ro.route_id = s.route_id
              ORDER  BY s.risk_score DESC, s.trips DESC
              FETCH FIRST p_top ROWS ONLY)
    LOOP
      DBMS_OUTPUT.PUT_LINE(RPAD(r.route_no, 7)
                           || RPAD(LPAD(r.hour_of_day, 2, '0') || 'h', 6)
                           || RPAD(r.trips, 7) || RPAD(r.passengers, 6)
                           || RPAD(TO_CHAR(r.avg_occupancy_pct, 'FM990.00'), 8)
                           || RPAD(TO_CHAR(r.risk_score, 'FM990.0'), 7)
                           || r.risk_level);
    END LOOP;
  END pr_show_risky;
END pkg_busseat_analytics;
/
SHOW ERRORS

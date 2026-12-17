/* =====================================================================
   Student : DUSHIMIMANA GASANA Aristide      ID : 28399     Group : B
   Project : BusSeat - Kigali Bus Card and Boarding System
   PDB     : b_28399_aristide_busseat_db
   File    : plsql/functions/03_fn_trip_occupancy_pct.sql  (Phase V)
   Type    : CALCULATION function
   Purpose : Percentage of places used on a trip (0 - 100, 2 decimals).
   Used in : reports, the trace test (Phase VI), the app.
   Errors  : -20012 trip unknown. ZERO_DIVIDE cannot happen because
             capacity >= 1 (CHECK ck_bus_type_capacity).
   ===================================================================== */
CREATE OR REPLACE FUNCTION fn_trip_occupancy_pct (
  p_trip_id IN trip.trip_id%TYPE
) RETURN NUMBER
IS
  l_capacity bus_type.capacity%TYPE;
BEGIN
  SELECT bt.capacity
  INTO   l_capacity
  FROM   trip t
  JOIN   bus b       ON b.bus_id = t.bus_id
  JOIN   bus_type bt ON bt.bus_type_id = b.bus_type_id
  WHERE  t.trip_id = p_trip_id;

  RETURN ROUND(100 * fn_trip_passengers(p_trip_id) / l_capacity, 2);
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(-20012, 'Trip ' || p_trip_id || ' does not exist.');
END fn_trip_occupancy_pct;
/
SHOW ERRORS

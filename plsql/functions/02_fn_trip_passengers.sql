/* =====================================================================
   Student : DUSHIMIMANA GASANA Aristide      ID : 28399     Group : B
   Project : BusSeat - Kigali Bus Card and Boarding System
   PDB     : b_28399_aristide_busseat_db
   File    : plsql/functions/02_fn_trip_passengers.sql     (Phase V)
   Type    : LOOKUP function
   Purpose : Number of passengers who already boarded a trip.
   Used in : fn_trip_occupancy_pct, fn_can_board, pr_board_bus.
   Errors  : -20012 trip unknown
   ===================================================================== */
CREATE OR REPLACE FUNCTION fn_trip_passengers (
  p_trip_id IN trip.trip_id%TYPE
) RETURN PLS_INTEGER
IS
  l_exists     PLS_INTEGER;
  l_passengers PLS_INTEGER;
BEGIN
  -- check the trip exists (COUNT would wrongly return 0 otherwise)
  SELECT COUNT(*) INTO l_exists FROM trip WHERE trip_id = p_trip_id;
  IF l_exists = 0 THEN
    RAISE_APPLICATION_ERROR(-20012, 'Trip ' || p_trip_id || ' does not exist.');
  END IF;

  SELECT COUNT(*) INTO l_passengers FROM tap WHERE trip_id = p_trip_id;
  RETURN l_passengers;
EXCEPTION
  WHEN OTHERS THEN
    -- our own messages (-20000..-20999) pass through unchanged
    IF SQLCODE BETWEEN -20999 AND -20000 THEN RAISE; END IF;
    RAISE_APPLICATION_ERROR(-20099,
      'Could not count passengers of trip ' || p_trip_id || ': ' || SQLERRM);
END fn_trip_passengers;
/
SHOW ERRORS

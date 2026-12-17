/* =====================================================================
   Student : DUSHIMIMANA GASANA Aristide      ID : 28399     Group : B
   Project : BusSeat - Kigali Bus Card and Boarding System
   PDB     : b_28399_aristide_busseat_db
   File    : plsql/functions/04_fn_can_board.sql           (Phase V)
   Type    : VALIDATION function
   Purpose : Answer the card reader's question: can this card board this
             trip? Returns 'YES', or the reason it cannot:
               'NO - CARD BLOCKED', 'NO - CARD LOST',
               'NO - LOW BALANCE', 'NO - BUS FULL'
   Used in : pr_board_bus, the app (before boarding).
   Errors  : -20011 card unknown, -20012 trip unknown
   ===================================================================== */
CREATE OR REPLACE FUNCTION fn_can_board (
  p_card_number IN bus_card.card_number%TYPE,
  p_trip_id     IN trip.trip_id%TYPE
) RETURN VARCHAR2
IS
  l_status   bus_card.card_status%TYPE;
  l_balance  bus_card.balance_rwf%TYPE;
  l_fare     route.fare_rwf%TYPE;
  l_capacity bus_type.capacity%TYPE;
BEGIN
  -- 1) the card
  BEGIN
    SELECT card_status, balance_rwf
    INTO   l_status, l_balance
    FROM   bus_card
    WHERE  card_number = UPPER(TRIM(p_card_number));
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RAISE_APPLICATION_ERROR(-20011, 'Card ' || p_card_number || ' does not exist.');
  END;

  -- 2) the trip: its fare and the bus capacity
  BEGIN
    SELECT r.fare_rwf, bt.capacity
    INTO   l_fare, l_capacity
    FROM   trip t
    JOIN   route r     ON r.route_id = t.route_id
    JOIN   bus b       ON b.bus_id = t.bus_id
    JOIN   bus_type bt ON bt.bus_type_id = b.bus_type_id
    WHERE  t.trip_id = p_trip_id;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RAISE_APPLICATION_ERROR(-20012, 'Trip ' || p_trip_id || ' does not exist.');
  END;

  -- 3) the rules, in the order the card reader checks them
  IF l_status <> 'ACTIVE' THEN
    RETURN 'NO - CARD ' || l_status;
  ELSIF l_balance < l_fare THEN
    RETURN 'NO - LOW BALANCE';
  ELSIF fn_trip_passengers(p_trip_id) >= l_capacity THEN
    RETURN 'NO - BUS FULL';
  END IF;

  RETURN 'YES';
END fn_can_board;
/
SHOW ERRORS

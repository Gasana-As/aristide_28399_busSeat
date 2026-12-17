/* =====================================================================
   Student : DUSHIMIMANA GASANA Aristide      ID : 28399     Group : B
   Project : BusSeat - Kigali Bus Card and Boarding System
   PDB     : b_28399_aristide_busseat_db
   File    : plsql/procedures/03_pr_board_bus.sql          (Phase V)
   Purpose : A passenger taps the card on the bus reader.
             1) locks the card row (FOR UPDATE)
             2) asks fn_can_board
             3) records the tap and takes the fare off the balance
   Params  : IN  card number, trip id, commit? (FALSE when called by
                 pr_board_group, which decides itself)
             OUT tap id, new balance
   Errors  : -20011 card unknown, -20012 trip unknown
             -20027 boarding refused (reason from fn_can_board)
   ===================================================================== */
CREATE OR REPLACE PROCEDURE pr_board_bus (
  p_card_number IN  bus_card.card_number%TYPE,
  p_trip_id     IN  trip.trip_id%TYPE,
  p_tap_id      OUT tap.tap_id%TYPE,
  p_new_balance OUT bus_card.balance_rwf%TYPE,
  p_commit      IN  BOOLEAN DEFAULT TRUE
)
IS
  l_card_id bus_card.card_id%TYPE;
  l_fare    route.fare_rwf%TYPE;
  l_answer  VARCHAR2(30);
BEGIN
  -- 1) lock the card: nobody else can change this balance until we finish
  BEGIN
    SELECT card_id INTO l_card_id
    FROM   bus_card
    WHERE  card_number = UPPER(TRIM(p_card_number))
    FOR UPDATE;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RAISE_APPLICATION_ERROR(-20011, 'Card ' || p_card_number || ' does not exist.');
  END;

  -- 2) the rules (status, balance, bus full) live in one place
  l_answer := fn_can_board(p_card_number, p_trip_id);
  IF l_answer <> 'YES' THEN
    RAISE_APPLICATION_ERROR(-20027, 'Boarding refused: ' || l_answer);
  END IF;

  SELECT r.fare_rwf INTO l_fare
  FROM   trip t JOIN route r ON r.route_id = t.route_id
  WHERE  t.trip_id = p_trip_id;

  -- 3) the tap and the payment
  INSERT INTO tap (trip_id, card_id, tap_at, fare_paid_rwf, payment_mode)
  VALUES (p_trip_id, l_card_id, SYSDATE, l_fare, 'BUS_CARD')
  RETURNING tap_id INTO p_tap_id;

  UPDATE bus_card
  SET    balance_rwf = balance_rwf - l_fare
  WHERE  card_id = l_card_id
  RETURNING balance_rwf INTO p_new_balance;

  IF p_commit THEN
    COMMIT;
  END IF;
END pr_board_bus;
/
SHOW ERRORS

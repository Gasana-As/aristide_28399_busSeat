/* =====================================================================
   Student : DUSHIMIMANA GASANA Aristide      ID : 28399     Group : B
   File    : tests/plsql/02_procedures_quick_test.sql      (Phase V)
   Purpose : One quick run of each procedure on card TG1479208041 and
             trip 1. The full normal / edge / invalid tests are Step 5.
   Note    : run it ONCE. A second run says the test card TG2839900001
             was already sold (that is the duplicate check working).
   ===================================================================== */
SET SERVEROUTPUT ON
SET FEEDBACK OFF

DECLARE
  c_card    CONSTANT VARCHAR2(12) := 'TG1479208041';
  l_trip    trip.trip_id%TYPE;
  l_center  agent_center.center_id%TYPE;
  l_age     bus_card.age_group%TYPE;
  l_card_id bus_card.card_id%TYPE;
  l_balance bus_card.balance_rwf%TYPE;
  l_tap_id  tap.tap_id%TYPE;
  l_boarded PLS_INTEGER;
  l_status  VARCHAR2(30);
BEGIN
  SELECT trip_id INTO l_trip FROM trip WHERE source_trip_no = 1;
  SELECT MIN(center_id) INTO l_center FROM agent_center;
  SELECT MIN(age_group) INTO l_age FROM bus_card;

  DBMS_OUTPUT.PUT_LINE('--- 1. pr_sell_card');
  pr_sell_card('TG2839900001', l_age, l_center, l_card_id);
  DBMS_OUTPUT.PUT_LINE('new card id ' || l_card_id || ', balance '
                       || fn_card_balance('TG2839900001'));

  DBMS_OUTPUT.PUT_LINE('--- 2. pr_top_up_card  (5000 by MTN MoMo)');
  pr_top_up_card(c_card, l_center, 'MTN MoMo', 5000, l_balance);
  DBMS_OUTPUT.PUT_LINE('balance now ' || l_balance
                       || ', can board? ' || fn_can_board(c_card, l_trip));

  DBMS_OUTPUT.PUT_LINE('--- 3. pr_board_bus');
  pr_board_bus(c_card, l_trip, l_tap_id, l_balance);
  DBMS_OUTPUT.PUT_LINE('tap ' || l_tap_id || ', balance ' || l_balance
                       || ', passengers ' || fn_trip_passengers(l_trip));

  DBMS_OUTPUT.PUT_LINE('--- 4. pr_board_group  (3 people)');
  pr_board_group(c_card, l_trip, 3, l_boarded, l_balance);
  DBMS_OUTPUT.PUT_LINE(l_boarded || ' boarded, balance ' || l_balance
                       || ', passengers ' || fn_trip_passengers(l_trip));

  DBMS_OUTPUT.PUT_LINE('--- 4b. group too big for the balance -> all undone');
  BEGIN
    pr_board_group(c_card, l_trip, 10, l_boarded, l_balance);
  EXCEPTION WHEN OTHERS THEN DBMS_OUTPUT.PUT_LINE(SQLERRM);
  END;
  DBMS_OUTPUT.PUT_LINE('balance still ' || fn_card_balance(c_card)
                       || ', passengers still ' || fn_trip_passengers(l_trip));

  DBMS_OUTPUT.PUT_LINE('--- 5. pr_block_card  (IN OUT)');
  l_status := 'LOST';
  pr_block_card(c_card, l_status);
  DBMS_OUTPUT.PUT_LINE(l_status || ', can board? ' || fn_can_board(c_card, l_trip));
  l_status := 'ACTIVE';
  pr_block_card(c_card, l_status);
  DBMS_OUTPUT.PUT_LINE(l_status || ', can board? ' || fn_can_board(c_card, l_trip));
END;
/
SET FEEDBACK ON

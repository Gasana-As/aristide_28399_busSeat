/* =====================================================================
   Student : DUSHIMIMANA GASANA Aristide      ID : 28399     Group : B
   Project : BusSeat - Kigali Bus Card and Boarding System
   PDB     : b_28399_aristide_busseat_db
   File    : database/tests/05_constraint_tests.sql    (Phase IV - Task 3)
   Run as  : aristide_admin (before the Phase VI triggers)
   Purpose : For every kind of constraint, one change that Oracle MUST
             refuse, with the Oracle error printed. Each test catches its
             own error so the script continues. Nothing is kept: the
             script ends with ROLLBACK.
   ===================================================================== */

SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 200
SPOOL C:\Users\HP\Documents\aristide_28399_busSeat\screenshots\phase4_constraint_tests.txt

DECLARE
  l_trip_id   trip.trip_id%TYPE;
  l_card_id   bus_card.card_id%TYPE;
  l_sold_card card_sale.card_id%TYPE;
  l_route_id  route.route_id%TYPE;
  l_n         NUMBER;

  PROCEDURE show (p_test VARCHAR2, p_msg VARCHAR2) IS
  BEGIN
    DBMS_OUTPUT.PUT_LINE(RPAD(p_test, 38) || ' -> ' || p_msg);
  END;
BEGIN
  SELECT trip_id  INTO l_trip_id  FROM trip     WHERE source_trip_no = 1;
  SELECT card_id  INTO l_card_id  FROM bus_card WHERE card_number = 'TG1479208041';
  SELECT MIN(card_id) INTO l_sold_card FROM card_sale;
  SELECT route_id INTO l_route_id FROM route    WHERE route_no = '101';

  -- 1) PRIMARY KEY: a district id that already exists
  BEGIN
    INSERT INTO district (district_id, district_name) VALUES (1, 'Test District');
    show('PK  pk_district', 'NOT refused (problem!)');
  EXCEPTION WHEN OTHERS THEN show('PK  pk_district', SQLERRM);
  END;

  -- 2) FOREIGN KEY: a boarding on a trip that does not exist
  BEGIN
    INSERT INTO tap (trip_id, card_id, fare_paid_rwf, payment_mode)
    VALUES (-1, l_card_id, 230, 'BUS_CARD');
    show('FK  fk_tap_trip', 'NOT refused (problem!)');
  EXCEPTION WHEN OTHERS THEN show('FK  fk_tap_trip', SQLERRM);
  END;

  -- 3) NOT NULL: a trip without a departure time
  BEGIN
    INSERT INTO trip (route_id, bus_id, departure_at)
    SELECT route_id, bus_id, NULL FROM trip WHERE trip_id = l_trip_id;
    show('NN  nn_trip_departure_at', 'NOT refused (problem!)');
  EXCEPTION WHEN OTHERS THEN show('NN  nn_trip_departure_at', SQLERRM);
  END;

  -- 4) UNIQUE: a second bus with plate RAC 175 R
  BEGIN
    INSERT INTO bus (plate_no, bus_type_id, operator_id)
    SELECT 'RAC 175 R', bus_type_id, operator_id FROM bus WHERE ROWNUM = 1;
    show('UQ  uq_bus_plate_no', 'NOT refused (problem!)');
  EXCEPTION WHEN OTHERS THEN show('UQ  uq_bus_plate_no', SQLERRM);
  END;

  -- 5) UNIQUE: selling the same card a second time
  BEGIN
    INSERT INTO card_sale (card_id, center_id)
    SELECT l_sold_card, center_id FROM agent_center WHERE ROWNUM = 1;
    show('UQ  uq_card_sale_card_id', 'NOT refused (problem!)');
  EXCEPTION WHEN OTHERS THEN show('UQ  uq_card_sale_card_id', SQLERRM);
  END;

  -- 6) CHECK: a plate that is not in the Rwandan format
  BEGIN
    UPDATE bus SET plate_no = 'ABC123' WHERE ROWNUM = 1;
    show('CK  ck_bus_plate_no', 'NOT refused (problem!)');
  EXCEPTION WHEN OTHERS THEN show('CK  ck_bus_plate_no', SQLERRM);
  END;

  -- 7) CHECK: a bus type with 0 places
  BEGIN
    UPDATE bus_type SET capacity = 0 WHERE type_name = 'Bus';
    show('CK  ck_bus_type_capacity', 'NOT refused (problem!)');
  EXCEPTION WHEN OTHERS THEN show('CK  ck_bus_type_capacity', SQLERRM);
  END;

  -- 8) CHECK: a card boarding without a card
  BEGIN
    INSERT INTO tap (trip_id, card_id, fare_paid_rwf, payment_mode)
    VALUES (l_trip_id, NULL, 230, 'BUS_CARD');
    show('CK  ck_tap_card_matches_mode', 'NOT refused (problem!)');
  EXCEPTION WHEN OTHERS THEN show('CK  ck_tap_card_matches_mode', SQLERRM);
  END;

  -- 9) CHECK: a route that starts and ends at the same stop
  BEGIN
    UPDATE route SET to_stop_id = from_stop_id WHERE route_id = l_route_id;
    show('CK  ck_route_stops_differ', 'NOT refused (problem!)');
  EXCEPTION WHEN OTHERS THEN show('CK  ck_route_stops_differ', SQLERRM);
  END;

  -- 10) CHECK: a top-up of 50 RWF (minimum is 100)
  BEGIN
    INSERT INTO card_topup (card_id, center_id, channel_id, amount_rwf)
    SELECT l_card_id, MIN(center_id), MIN(channel_id), 50
    FROM   agent_center, payment_channel;
    show('CK  ck_card_topup_amount_rwf', 'NOT refused (problem!)');
  EXCEPTION WHEN OTHERS THEN show('CK  ck_card_topup_amount_rwf', SQLERRM);
  END;

  -- 11) DEFAULT: a new card gets status ACTIVE and balance 0
  INSERT INTO bus_card (card_number, age_group) VALUES ('TG0000000001', '25-34');
  SELECT COUNT(*) INTO l_n FROM bus_card
  WHERE  card_number = 'TG0000000001' AND card_status = 'ACTIVE' AND balance_rwf = 0;
  show('DF  bus_card defaults', CASE WHEN l_n = 1
       THEN 'DEFAULT applied (card_status = ACTIVE, balance_rwf = 0)'
       ELSE 'DEFAULT NOT applied (problem!)' END);

  ROLLBACK;   -- leave the data exactly as it was
END;
/

SPOOL OFF

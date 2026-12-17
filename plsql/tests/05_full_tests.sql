/* =====================================================================
   Student : DUSHIMIMANA GASANA Aristide      ID : 28399     Group : B
   Project : BusSeat - Kigali Bus Card and Boarding System
   PDB     : b_28399_aristide_busseat_db
   File    : plsql/tests/05_full_tests.sql                 (Phase V)
   Purpose : Full tests of the functions, procedures and package.
             NORMAL  = everyday use works
             EDGE    = limits (100 / 100,000 RWF, group of 10,
                       bus filled to exactly its capacity, messy input)
             INVALID = wrong input gives OUR error code (-200xx)
             Every result goes to plsql_test_log.
   Re-run  : safe. Each run sells a new test card TG283991nnnn
             (nnnn = run number).
   ===================================================================== */
SET SERVEROUTPUT ON SIZE UNLIMITED
SET FEEDBACK OFF
SET LINESIZE 200
SET PAGESIZE 100

DECLARE
  l_run      PLS_INTEGER;
  l_card     bus_card.card_number%TYPE;
  l_old_card CONSTANT bus_card.card_number%TYPE := 'TG1479208041';
  l_trip     trip.trip_id%TYPE;        -- a Bus (70 places) trip
  l_fare     route.fare_rwf%TYPE;
  l_center   agent_center.center_id%TYPE;
  l_age      bus_card.age_group%TYPE;
  l_card_id  bus_card.card_id%TYPE;
  l_bal      bus_card.balance_rwf%TYPE;
  l_before   bus_card.balance_rwf%TYPE;
  l_tap      tap.tap_id%TYPE;
  l_n        PLS_INTEGER;
  l_pax      PLS_INTEGER;
  l_status   VARCHAR2(30);
  l_ftrip    trip.trip_id%TYPE;        -- the trip we fill to capacity
  l_free     PLS_INTEGER;

  -- write one result to the log
  PROCEDURE log_it (p_code VARCHAR2, p_cat VARCHAR2, p_name VARCHAR2,
                    p_exp VARCHAR2, p_act VARCHAR2) IS
    l_res VARCHAR2(4) := CASE WHEN p_exp = p_act THEN 'PASS' ELSE 'FAIL' END;
  BEGIN
    INSERT INTO plsql_test_log (run_no, test_code, category, test_name,
                                expected, actual, result)
    VALUES (l_run, p_code, p_cat, p_name, SUBSTR(p_exp,1,60), SUBSTR(p_act,1,60), l_res);
    COMMIT;
    DBMS_OUTPUT.PUT_LINE(RPAD(p_code,5) || RPAD(p_cat,8) || l_res || '  ' || p_name
                         || '  [expected ' || p_exp || ', got ' || p_act || ']');
  END log_it;

BEGIN
  SELECT NVL(MAX(run_no), 0) + 1 INTO l_run FROM plsql_test_log;
  l_card := 'TG283991' || LPAD(l_run, 4, '0');
  -- a 70-place bus trip with the most free places (so re-runs never fill it)
  SELECT trip_id INTO l_trip
  FROM  (SELECT t.trip_id
         FROM   trip t
         JOIN   bus b       ON b.bus_id = t.bus_id
         JOIN   bus_type bt ON bt.bus_type_id = b.bus_type_id
         LEFT JOIN tap tp   ON tp.trip_id = t.trip_id
         WHERE  bt.capacity = 70
         GROUP  BY t.trip_id
         ORDER  BY COUNT(tp.tap_id), t.trip_id)
  FETCH FIRST 1 ROW ONLY;
  SELECT r.fare_rwf INTO l_fare FROM trip t JOIN route r ON r.route_id = t.route_id
  WHERE  t.trip_id = l_trip;
  SELECT MIN(center_id) INTO l_center FROM agent_center;
  SELECT MIN(age_group) INTO l_age FROM bus_card;
  DBMS_OUTPUT.PUT_LINE('TEST RUN ' || l_run || '   test card ' || l_card);
  DBMS_OUTPUT.PUT_LINE('---------------------------------------------------------------');

  ---------------------------------------------------------------- NORMAL
  pr_sell_card(l_card, l_age, l_center, l_card_id);
  log_it('N01','NORMAL','sell a new card: balance starts at 0',
         '0', TO_CHAR(fn_card_balance(l_card)));

  pr_top_up_card(l_card, l_center, 'MTN MoMo', 1000, l_bal);
  log_it('N02','NORMAL','top up 1000 by MTN MoMo', '1000', TO_CHAR(l_bal));

  log_it('N03','NORMAL','card with money can board', 'YES', fn_can_board(l_card, l_trip));

  l_pax := fn_trip_passengers(l_trip);
  pr_board_bus(l_card, l_trip, l_tap, l_bal);
  log_it('N04','NORMAL','board: fare taken off the balance',
         TO_CHAR(1000 - l_fare), TO_CHAR(l_bal));
  log_it('N05','NORMAL','board: trip has one more passenger',
         TO_CHAR(l_pax + 1), TO_CHAR(fn_trip_passengers(l_trip)));

  log_it('N06','NORMAL','occupancy % of a 70-place bus trip',
         TO_CHAR(ROUND(100 * fn_trip_passengers(l_trip) / 70, 2)),
         TO_CHAR(fn_trip_occupancy_pct(l_trip)));

  l_status := 'LOST';
  pr_block_card(l_card, l_status);
  log_it('N07','NORMAL','report card lost (IN OUT)', 'ACTIVE -> LOST', l_status);
  log_it('N08','NORMAL','lost card cannot board', 'NO - CARD LOST', fn_can_board(l_card, l_trip));
  l_status := 'ACTIVE';
  pr_block_card(l_card, l_status);
  log_it('N09','NORMAL','card made active again', 'LOST -> ACTIVE', l_status);

  pkg_busseat_analytics.pr_refresh_stats(l_n);
  SELECT COUNT(*) INTO l_pax
  FROM  (SELECT DISTINCT route_id, TO_CHAR(departure_at,'HH24') FROM trip);
  log_it('N10','NORMAL','package: one stats row per route/hour', TO_CHAR(l_pax), TO_CHAR(l_n));

  ---------------------------------------------------------------- EDGE
  l_before := fn_card_balance(l_card);
  pr_top_up_card(l_card, l_center, 'MTN MoMo', 100, l_bal);
  log_it('E01','EDGE','smallest top-up 100 RWF accepted', TO_CHAR(l_before + 100), TO_CHAR(l_bal));

  pr_top_up_card(l_card, l_center, 'MTN MoMo', 100000, l_bal);
  log_it('E02','EDGE','largest top-up 100,000 RWF accepted', TO_CHAR(l_before + 100100), TO_CHAR(l_bal));

  log_it('E03','EDGE','card number typed in lower case with spaces',
         TO_CHAR(l_bal), TO_CHAR(fn_card_balance('  ' || LOWER(l_card) || ' ')));

  l_pax := fn_trip_passengers(l_trip);
  pr_board_group(l_card, l_trip, 10, l_n, l_bal);
  log_it('E04','EDGE','largest group (10 people) boards', TO_CHAR(l_pax + 10),
         TO_CHAR(fn_trip_passengers(l_trip)));

  -- the trip with the fewest free places left: fill it exactly to capacity
  SELECT trip_id, free INTO l_ftrip, l_free
  FROM  (SELECT t.trip_id, bt.capacity - COUNT(tp.tap_id) AS free
         FROM   trip t
         JOIN   bus b       ON b.bus_id = t.bus_id
         JOIN   bus_type bt ON bt.bus_type_id = b.bus_type_id
         LEFT JOIN tap tp   ON tp.trip_id = t.trip_id
         GROUP  BY t.trip_id, bt.capacity
         HAVING bt.capacity - COUNT(tp.tap_id) > 0
         ORDER  BY free, t.trip_id)
  FETCH FIRST 1 ROW ONLY;
  FOR i IN 1 .. l_free LOOP
    pr_board_bus(l_card, l_ftrip, l_tap, l_bal);
  END LOOP;
  log_it('E05','EDGE','bus filled to exactly its capacity', '100.00',
         TO_CHAR(fn_trip_occupancy_pct(l_ftrip), 'FM990.00'));
  log_it('E06','EDGE','full bus: reader says BUS FULL', 'NO - BUS FULL',
         fn_can_board(l_card, l_ftrip));
  BEGIN
    pr_board_bus(l_card, l_ftrip, l_tap, l_bal);
    log_it('E07','EDGE','one more passenger on a full bus refused', 'ORA-20027', 'no error');
  EXCEPTION WHEN OTHERS THEN
    log_it('E07','EDGE','one more passenger on a full bus refused', 'ORA-20027', SUBSTR(SQLERRM, 1, 9));
  END;

  ---------------------------------------------------------------- INVALID
  BEGIN
    l_bal := fn_card_balance('TG0000000000');
    log_it('I01','INVALID','unknown card number', 'ORA-20011', 'no error');
  EXCEPTION WHEN OTHERS THEN log_it('I01','INVALID','unknown card number', 'ORA-20011', SUBSTR(SQLERRM, 1, 9));
  END;

  BEGIN
    l_n := fn_trip_passengers(-1);
    log_it('I02','INVALID','unknown trip', 'ORA-20012', 'no error');
  EXCEPTION WHEN OTHERS THEN log_it('I02','INVALID','unknown trip', 'ORA-20012', SUBSTR(SQLERRM, 1, 9));
  END;

  BEGIN
    pr_sell_card('AB123', l_age, l_center, l_card_id);
    log_it('I03','INVALID','sell card with wrong number format', 'ORA-20023', 'no error');
  EXCEPTION WHEN OTHERS THEN log_it('I03','INVALID','sell card with wrong number format', 'ORA-20023', SUBSTR(SQLERRM, 1, 9));
  END;

  BEGIN
    pr_sell_card(l_card, l_age, l_center, l_card_id);
    log_it('I04','INVALID','sell the same card twice', 'ORA-20021', 'no error');
  EXCEPTION WHEN OTHERS THEN log_it('I04','INVALID','sell the same card twice', 'ORA-20021', SUBSTR(SQLERRM, 1, 9));
  END;

  BEGIN
    pr_sell_card('TG2839919999', l_age, -1, l_card_id);
    log_it('I05','INVALID','sell at an unknown agent centre', 'ORA-20022', 'no error');
  EXCEPTION WHEN OTHERS THEN log_it('I05','INVALID','sell at an unknown agent centre', 'ORA-20022', SUBSTR(SQLERRM, 1, 9));
  END;

  BEGIN
    pr_top_up_card(l_card, l_center, 'MTN MoMo', 50, l_bal);
    log_it('I06','INVALID','top-up below 100 RWF', 'ORA-20025', 'no error');
  EXCEPTION WHEN OTHERS THEN log_it('I06','INVALID','top-up below 100 RWF', 'ORA-20025', SUBSTR(SQLERRM, 1, 9));
  END;

  BEGIN
    pr_top_up_card(l_card, l_center, 'PayPal', 1000, l_bal);
    log_it('I07','INVALID','top-up by an unknown channel', 'ORA-20024', 'no error');
  EXCEPTION WHEN OTHERS THEN log_it('I07','INVALID','top-up by an unknown channel', 'ORA-20024', SUBSTR(SQLERRM, 1, 9));
  END;

  l_status := 'BLOCKED';
  pr_block_card(l_card, l_status);
  BEGIN
    pr_top_up_card(l_card, l_center, 'MTN MoMo', 1000, l_bal);
    log_it('I08','INVALID','top-up on a blocked card', 'ORA-20026', 'no error');
  EXCEPTION WHEN OTHERS THEN log_it('I08','INVALID','top-up on a blocked card', 'ORA-20026', SUBSTR(SQLERRM, 1, 9));
  END;
  BEGIN
    pr_board_bus(l_card, l_trip, l_tap, l_bal);
    log_it('I09','INVALID','blocked card tries to board', 'ORA-20027', 'no error');
  EXCEPTION WHEN OTHERS THEN log_it('I09','INVALID','blocked card tries to board', 'ORA-20027', SUBSTR(SQLERRM, 1, 9));
  END;
  BEGIN
    l_status := 'BLOCKED';
    pr_block_card(l_card, l_status);
    log_it('I10','INVALID','block a card that is already blocked', 'ORA-20029', 'no error');
  EXCEPTION WHEN OTHERS THEN log_it('I10','INVALID','block a card that is already blocked', 'ORA-20029', SUBSTR(SQLERRM, 1, 9));
  END;
  l_status := 'ACTIVE';
  pr_block_card(l_card, l_status);

  BEGIN
    l_status := 'STOLEN';
    pr_block_card(l_card, l_status);
    log_it('I11','INVALID','status that does not exist', 'ORA-20028', 'no error');
  EXCEPTION WHEN OTHERS THEN log_it('I11','INVALID','status that does not exist', 'ORA-20028', SUBSTR(SQLERRM, 1, 9));
  END;

  BEGIN
    pr_board_group(l_card, l_trip, 11, l_n, l_bal);
    log_it('I12','INVALID','group of 11 people', 'ORA-20030', 'no error');
  EXCEPTION WHEN OTHERS THEN log_it('I12','INVALID','group of 11 people', 'ORA-20030', SUBSTR(SQLERRM, 1, 9));
  END;

  BEGIN
    pkg_busseat_analytics.pr_show_risky(51);
    log_it('I13','INVALID','package: ask for 51 risky slots', 'ORA-20041', 'no error');
  EXCEPTION WHEN OTHERS THEN log_it('I13','INVALID','package: ask for 51 risky slots', 'ORA-20041', SUBSTR(SQLERRM, 1, 9));
  END;
END;
/

PROMPT
PROMPT ===== Summary of the last run (from plsql_test_log)
SELECT category,
       COUNT(*)                                       AS tests,
       SUM(CASE WHEN result = 'PASS' THEN 1 ELSE 0 END) AS passed,
       SUM(CASE WHEN result = 'FAIL' THEN 1 ELSE 0 END) AS failed
FROM   plsql_test_log
WHERE  run_no = (SELECT MAX(run_no) FROM plsql_test_log)
GROUP  BY category
ORDER  BY DECODE(category, 'NORMAL', 1, 'EDGE', 2, 3);

SET FEEDBACK ON

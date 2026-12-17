/* =====================================================================
   Student : DUSHIMIMANA GASANA Aristide      ID : 28399     Group : B
   Project : BusSeat - Kigali Bus Card and Boarding System
   PDB     : b_28399_aristide_busseat_db
   File    : plsql/procedures/05_pr_board_group.sql        (Phase V)
   Purpose : One card pays for a group (e.g. a parent with children).
             ALL OR NOTHING: a SAVEPOINT is set first; if one person
             cannot board (low balance, bus full) every tap of the
             group is undone with ROLLBACK TO the savepoint.
   Params  : IN  card number, trip id, number of people (1 - 10)
             OUT number boarded, new balance
   Errors  : -20030 group size outside 1 - 10
             -20031 group refused (reason of the person who failed)
   ===================================================================== */
CREATE OR REPLACE PROCEDURE pr_board_group (
  p_card_number IN  bus_card.card_number%TYPE,
  p_trip_id     IN  trip.trip_id%TYPE,
  p_people      IN  PLS_INTEGER,
  p_boarded     OUT PLS_INTEGER,
  p_new_balance OUT bus_card.balance_rwf%TYPE
)
IS
  l_tap_id tap.tap_id%TYPE;
BEGIN
  IF p_people IS NULL OR p_people NOT BETWEEN 1 AND 10 THEN
    RAISE_APPLICATION_ERROR(-20030, 'A group must be 1 to 10 people.');
  END IF;

  SAVEPOINT before_group;
  p_boarded := 0;

  FOR i IN 1 .. p_people LOOP
    pr_board_bus(p_card_number, p_trip_id, l_tap_id, p_new_balance,
                 p_commit => FALSE);
    p_boarded := i;
  END LOOP;

  COMMIT;
EXCEPTION
  WHEN OTHERS THEN
    -- size error happens BEFORE the savepoint exists: pass it on as is
    IF SQLCODE = -20030 THEN
      RAISE;
    END IF;
    ROLLBACK TO before_group;
    p_boarded := 0;
    RAISE_APPLICATION_ERROR(-20031,
      'Group of ' || p_people || ' refused, nobody boarded. Reason: ' || SQLERRM);
END pr_board_group;
/
SHOW ERRORS

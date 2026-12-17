/* =====================================================================
   Student : DUSHIMIMANA GASANA Aristide      ID : 28399     Group : B
   Project : BusSeat - Kigali Bus Card and Boarding System
   PDB     : b_28399_aristide_busseat_db
   File    : database/tests/06_delete_rule_tests.sql   (Phase IV - Task 4)
   Run as  : aristide_admin (before the Phase VI triggers)
   Purpose : Show what each delete rule does to the child rows.
             Every test ends with ROLLBACK, so no data is lost.
   ===================================================================== */

SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 200
SPOOL C:\Users\HP\Documents\aristide_28399_busSeat\screenshots\phase4_delete_rule_tests.txt

DECLARE
  l_trip_id   trip.trip_id%TYPE;
  l_driver_id driver.driver_id%TYPE;
  l_before    NUMBER;
  l_after     NUMBER;
BEGIN
  -- 1) ON DELETE CASCADE: deleting a trip deletes its boardings
  SELECT trip_id INTO l_trip_id FROM trip WHERE source_trip_no = 1;
  SELECT COUNT(*) INTO l_before FROM tap WHERE trip_id = l_trip_id;
  DELETE FROM trip WHERE trip_id = l_trip_id;
  SELECT COUNT(*) INTO l_after  FROM tap WHERE trip_id = l_trip_id;
  DBMS_OUTPUT.PUT_LINE('CASCADE   fk_tap_trip    : boardings of trip ' || l_trip_id ||
                       ' before = ' || l_before || ', after delete = ' || l_after);
  ROLLBACK;

  -- 2) ON DELETE SET NULL: deleting a driver keeps his trips,
  --    their driver_id becomes NULL
  SELECT driver_id INTO l_driver_id FROM driver WHERE driver_code = 'DRV027';
  SELECT COUNT(*) INTO l_before FROM trip WHERE driver_id = l_driver_id;
  DELETE FROM driver WHERE driver_id = l_driver_id;
  SELECT COUNT(*) INTO l_after FROM trip WHERE driver_id IS NULL;
  DBMS_OUTPUT.PUT_LINE('SET NULL  fk_trip_driver : trips of DRV027 = ' || l_before ||
                       ', trips now without driver = ' || l_after ||
                       ' (trips kept, link removed)');
  ROLLBACK;

  -- 3) NO ACTION: a route that has trips cannot be deleted
  BEGIN
    DELETE FROM route WHERE route_no = '101';
    DBMS_OUTPUT.PUT_LINE('NO ACTION fk_trip_route  : delete NOT refused (problem!)');
  EXCEPTION WHEN OTHERS THEN
    DBMS_OUTPUT.PUT_LINE('NO ACTION fk_trip_route  : refused -> ' || SQLERRM);
  END;
  ROLLBACK;

  -- 4) NO ACTION: a card with boardings and top-ups cannot be deleted
  --    (money history must never disappear; a lost card is BLOCKED)
  BEGIN
    DELETE FROM bus_card WHERE card_number = 'TG1479208041';
    DBMS_OUTPUT.PUT_LINE('NO ACTION fk_tap_bus_card: delete NOT refused (problem!)');
  EXCEPTION WHEN OTHERS THEN
    DBMS_OUTPUT.PUT_LINE('NO ACTION fk_tap_bus_card: refused -> ' || SQLERRM);
  END;
  ROLLBACK;
END;
/

-- Proof that nothing was lost (expected 2075 trips, 45 drivers, 41620 taps)
SELECT (SELECT COUNT(*) FROM trip)   AS trips,
       (SELECT COUNT(*) FROM driver) AS drivers,
       (SELECT COUNT(*) FROM tap)    AS taps
FROM dual;

SPOOL OFF

/* How we handle key changes without ON UPDATE CASCADE:
   Oracle has no ON UPDATE CASCADE. We avoid the need: every primary key
   is a sequence number with no business meaning, so it never changes.
   Values that may change (plate_no, route_no, card_number) are UNIQUE
   columns that no child table references. */

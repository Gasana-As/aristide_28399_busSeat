/* =====================================================================
   Student : DUSHIMIMANA GASANA Aristide      ID : 28399     Group : B
   Project : BusSeat - Kigali Bus Card and Boarding System
   PDB     : b_28399_aristide_busseat_db
   File    : plsql/security/02_triggers.sql                (Phase VI)
   Purpose : Enforce the rule "no change to routes, buses, drivers on
             weekdays or public holidays", and audit every attempt.
     pkg_clock            - test clock: lets the test pretend it is a
                            Saturday or a holiday (owner only; no role
                            gets EXECUTE on it)
     trg_route_restrict   - ROW trigger      on ROUTE   (-20051)
     trg_bus_restrict     - ROW trigger      on BUS     (-20052)
     trg_driver_compound  - COMPOUND trigger on DRIVER (-20053):
                            checks the rule ONCE per statement and
                            writes ONE audit row for all the rows changed
   ===================================================================== */

------------------------------------------------------------ test clock
CREATE OR REPLACE PACKAGE pkg_clock
IS
  g_override DATE;                    -- NULL = use the real date
  FUNCTION now RETURN DATE;
END pkg_clock;
/
CREATE OR REPLACE PACKAGE BODY pkg_clock
IS
  FUNCTION now RETURN DATE IS
  BEGIN
    RETURN NVL(g_override, SYSDATE);
  END now;
END pkg_clock;
/
SHOW ERRORS

------------------------------------------------------------ ROUTE
CREATE OR REPLACE TRIGGER trg_route_restrict
BEFORE INSERT OR UPDATE OR DELETE ON route
FOR EACH ROW
DECLARE
  l_op     audit_log.operation%TYPE;
  l_key    audit_log.row_key%TYPE;
  l_answer VARCHAR2(100);
BEGIN
  l_op  := CASE WHEN INSERTING THEN 'INSERT'
                WHEN UPDATING  THEN 'UPDATE' ELSE 'DELETE' END;
  l_key := 'route ' || NVL(:NEW.route_no, :OLD.route_no);
  l_answer := fn_dml_allowed(pkg_clock.now);

  IF l_answer = 'ALLOWED' THEN
    pr_log_audit('ROUTE', l_op, l_key, 'ALLOWED', NULL);
  ELSE
    pr_log_audit('ROUTE', l_op, l_key, 'DENIED', l_answer);
    RAISE_APPLICATION_ERROR(-20051, 'Change to ROUTE refused: ' || l_answer);
  END IF;
END trg_route_restrict;
/
SHOW ERRORS

------------------------------------------------------------ BUS
CREATE OR REPLACE TRIGGER trg_bus_restrict
BEFORE INSERT OR UPDATE OR DELETE ON bus
FOR EACH ROW
DECLARE
  l_op     audit_log.operation%TYPE;
  l_key    audit_log.row_key%TYPE;
  l_answer VARCHAR2(100);
BEGIN
  l_op  := CASE WHEN INSERTING THEN 'INSERT'
                WHEN UPDATING  THEN 'UPDATE' ELSE 'DELETE' END;
  l_key := 'bus ' || NVL(:NEW.plate_no, :OLD.plate_no);
  l_answer := fn_dml_allowed(pkg_clock.now);

  IF l_answer = 'ALLOWED' THEN
    pr_log_audit('BUS', l_op, l_key, 'ALLOWED', NULL);
  ELSE
    pr_log_audit('BUS', l_op, l_key, 'DENIED', l_answer);
    RAISE_APPLICATION_ERROR(-20052, 'Change to BUS refused: ' || l_answer);
  END IF;
END trg_bus_restrict;
/
SHOW ERRORS

------------------------------------------------------------ DRIVER (compound)
CREATE OR REPLACE TRIGGER trg_driver_compound
FOR INSERT OR UPDATE OR DELETE ON driver
COMPOUND TRIGGER
  g_op     audit_log.operation%TYPE;
  g_answer VARCHAR2(100);
  g_rows   PLS_INTEGER := 0;

  BEFORE STATEMENT IS
  BEGIN
    g_op := CASE WHEN INSERTING THEN 'INSERT'
                 WHEN UPDATING  THEN 'UPDATE' ELSE 'DELETE' END;
    g_answer := fn_dml_allowed(pkg_clock.now);       -- checked ONCE
    IF g_answer <> 'ALLOWED' THEN
      pr_log_audit('DRIVER', g_op, 'whole statement', 'DENIED', g_answer);
      RAISE_APPLICATION_ERROR(-20053, 'Change to DRIVER refused: ' || g_answer);
    END IF;
  END BEFORE STATEMENT;

  AFTER EACH ROW IS
  BEGIN
    g_rows := g_rows + 1;                              -- just count
  END AFTER EACH ROW;

  AFTER STATEMENT IS
  BEGIN
    pr_log_audit('DRIVER', g_op, g_rows || ' row(s)', 'ALLOWED', NULL);  -- ONE row
  END AFTER STATEMENT;
END trg_driver_compound;
/
SHOW ERRORS

/* =====================================================================
   Student : DUSHIMIMANA GASANA Aristide      ID : 28399     Group : B
   File    : plsql/tests/07_trigger_test.sql               (Phase VI)
   Purpose : 1) TODAY (a weekday)      -> route, bus, driver changes DENIED
             2) a HOLIDAY (25-Dec)     -> DENIED
             3) a SATURDAY (19-Dec)    -> ALLOWED; the compound trigger
                                          writes ONE audit row for 45 drivers
             Changes are "set x = x" (nothing really changes) and are
             rolled back; the audit rows stay (autonomous).
   ===================================================================== */
SET SERVEROUTPUT ON
SET FEEDBACK OFF
SET LINESIZE 150
COLUMN table_name FORMAT A10
COLUMN operation  FORMAT A9
COLUMN row_key    FORMAT A18
COLUMN status     FORMAT A7
COLUMN reason     FORMAT A32
COLUMN at_time    FORMAT A8

DECLARE
  PROCEDURE try (p_label VARCHAR2, p_sql VARCHAR2) IS
  BEGIN
    EXECUTE IMMEDIATE p_sql;
    DBMS_OUTPUT.PUT_LINE(RPAD(p_label, 26) || 'OK, ' || SQL%ROWCOUNT || ' row(s)');
  EXCEPTION
    WHEN OTHERS THEN
      DBMS_OUTPUT.PUT_LINE(RPAD(p_label, 26) || SQLERRM);
  END try;

  PROCEDURE run_all (p_title VARCHAR2) IS
  BEGIN
    DBMS_OUTPUT.PUT_LINE('===== ' || p_title || '  -> ' || fn_dml_allowed(pkg_clock.now));
    try('update route 101',  'UPDATE route  SET fare_rwf  = fare_rwf  WHERE route_no = 101');
    try('update one bus',    'UPDATE bus    SET plate_no  = plate_no  WHERE ROWNUM = 1');
    try('update ALL drivers','UPDATE driver SET full_name = full_name');
    ROLLBACK;
  END run_all;
BEGIN
  pkg_clock.g_override := NULL;
  run_all('1. TODAY (real date)');

  pkg_clock.g_override := TO_DATE('2026-12-25 10:00', 'YYYY-MM-DD HH24:MI');
  run_all('2. HOLIDAY 25-Dec-2026');

  pkg_clock.g_override := TO_DATE('2026-12-19 10:00', 'YYYY-MM-DD HH24:MI');
  run_all('3. SATURDAY 19-Dec-2026');

  pkg_clock.g_override := NULL;           -- back to the real clock
END;
/

PROMPT
PROMPT ===== audit_log: every attempt, kept although all changes were rolled back
SELECT audit_id, table_name, operation, row_key, status, reason,
       TO_CHAR(action_at, 'HH24:MI:SS') AS at_time
FROM   audit_log
WHERE  row_key <> 'TEST-ROLLBACK'
ORDER  BY audit_id;

SET FEEDBACK ON

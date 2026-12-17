/* =====================================================================
   Student : DUSHIMIMANA GASANA Aristide      ID : 28399     Group : B
   File    : plsql/tests/06_holiday_audit_test.sql         (Phase VI)
   Purpose : 1) the rule on different days
             2) the AUTONOMOUS audit row survives a ROLLBACK
   ===================================================================== */
SET SERVEROUTPUT ON
SET LINESIZE 150
COLUMN day_tested FORMAT A22
COLUMN answer     FORMAT A40
COLUMN reason     FORMAT A40

PROMPT ===== 1. The rule on different days
SELECT TO_CHAR(d, 'DY DD-MON-YYYY', 'NLS_DATE_LANGUAGE=ENGLISH') AS day_tested,
       fn_dml_allowed(d)                                         AS answer
FROM  (SELECT SYSDATE           AS d FROM dual UNION ALL
       SELECT DATE '2026-12-19'      FROM dual UNION ALL
       SELECT DATE '2026-12-25'      FROM dual UNION ALL
       SELECT DATE '2026-12-26'      FROM dual UNION ALL
       SELECT DATE '2027-01-04'      FROM dual)
ORDER BY d;

PROMPT ===== 2. Autonomous transaction: audit row kept after ROLLBACK
BEGIN
  pr_log_audit('ROUTE', 'UPDATE', 'TEST-ROLLBACK', 'DENIED', 'autonomous test');
  ROLLBACK;   -- undoes the caller's work, NOT the audit row
END;
/
SELECT audit_id, table_name, operation, row_key, status, reason
FROM   audit_log
WHERE  row_key = 'TEST-ROLLBACK';

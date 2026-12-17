/* =====================================================================
   Student : DUSHIMIMANA GASANA Aristide      ID : 28399     Group : B
   Project : BusSeat - Kigali Bus Card and Boarding System
   PDB     : b_28399_aristide_busseat_db
   File    : queries/audit_log_queries.sql                 (Phase VII)
   Purpose : Questions a manager asks the audit log (written by the
             Phase VI triggers through the autonomous pr_log_audit).
   ===================================================================== */
SET LINESIZE 160
SET PAGESIZE 100
COLUMN table_name FORMAT A10
COLUMN operation  FORMAT A9
COLUMN db_user    FORMAT A15
COLUMN status     FORMAT A7
COLUMN reason     FORMAT A34
COLUMN row_key    FORMAT A16
COLUMN day        FORMAT A11
COLUMN at_time    FORMAT A17

PROMPT ===== Q1  Attempts per table: allowed vs denied
SELECT table_name,
       SUM(CASE WHEN status = 'ALLOWED' THEN 1 ELSE 0 END) AS allowed,
       SUM(CASE WHEN status = 'DENIED'  THEN 1 ELSE 0 END) AS denied,
       COUNT(*)                                            AS total
FROM   audit_log
GROUP  BY table_name
ORDER  BY table_name;

PROMPT ===== Q2  Denied attempts per user per day
SELECT db_user, TO_CHAR(action_at, 'DD-MON-YYYY') AS day, COUNT(*) AS denied
FROM   audit_log
WHERE  status = 'DENIED'
GROUP  BY db_user, TO_CHAR(action_at, 'DD-MON-YYYY')
ORDER  BY day, db_user;

PROMPT ===== Q3  Why changes were denied
SELECT reason, COUNT(*) AS times
FROM   audit_log
WHERE  status = 'DENIED'
GROUP  BY reason
ORDER  BY times DESC;

PROMPT ===== Q4  The 10 most recent events
SELECT audit_id, table_name, operation, row_key, db_user, status,
       TO_CHAR(action_at, 'DD-MON HH24:MI:SS') AS at_time
FROM   audit_log
ORDER  BY audit_id DESC
FETCH FIRST 10 ROWS ONLY;

PROMPT ===== Q5  Share of attempts that were denied
SELECT COUNT(*)                                                       AS attempts,
       SUM(CASE WHEN status = 'DENIED' THEN 1 ELSE 0 END)             AS denied,
       ROUND(100 * AVG(CASE WHEN status = 'DENIED' THEN 1 ELSE 0 END), 1) AS pct_denied
FROM   audit_log;

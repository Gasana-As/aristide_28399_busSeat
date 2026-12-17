/* =====================================================================
   Student : DUSHIMIMANA GASANA Aristide      ID : 28399     Group : B
   Project : BusSeat - Kigali Bus Card and Boarding System
   PDB     : b_28399_aristide_busseat_db
   File    : plsql/performance/02_trace_results.sql        (Phase VI)
   Purpose : Read the results of 01_trace_session.sql INSIDE Oracle.
             (tkprof.exe was blocked by Windows Smart App Control on
             this laptop, so the same figures TKPROF prints are read
             from V$SQL, DBMS_XPLAN and the trace file itself.)
     1. V$SQL          - executions, blocks read, time  (= TKPROF totals)
     2. DBMS_XPLAN     - the real plan used             (= TKPROF Row Source)
     3. trace file     - proof the trace was written, read with SQL
   ===================================================================== */
SET LINESIZE 200
SET PAGESIZE 100
SET FEEDBACK OFF
SET VERIFY OFF

COLUMN test          FORMAT A16
COLUMN sql_text      FORMAT A45
COLUMN executions    FORMAT 99999   HEADING EXECS
COLUMN buffer_gets   FORMAT 9999999 HEADING BLOCKS_READ
COLUMN gets_per_exec FORMAT 99999   HEADING BLOCKS_PER_EXEC
COLUMN elapsed_ms    FORMAT 99999.9 HEADING ELAPSED_MS
COLUMN ms_per_exec   FORMAT 999.999 HEADING MS_PER_EXEC

PROMPT ===== 1. The two queries compared (like the TKPROF totals)
SELECT CASE WHEN sql_text LIKE '%+ 0%' THEN 'B  full scan' ELSE 'A  index' END AS test,
       SUBSTR(sql_text, 1, 45)                    AS sql_text,
       executions,
       buffer_gets,
       ROUND(buffer_gets / NULLIF(executions,0))   AS gets_per_exec,
       ROUND(elapsed_time / 1000, 1)               AS elapsed_ms,
       ROUND(elapsed_time / 1000 / NULLIF(executions,0), 3) AS ms_per_exec
FROM   v$sql
WHERE  UPPER(sql_text) LIKE 'SELECT COUNT(*) FROM TAP WHERE CARD_ID%'
ORDER  BY test;

PROMPT
PROMPT ===== 2a. Plan of A (index)
COLUMN sid_a NEW_VALUE v_sql_a NOPRINT
SELECT MIN(sql_id) AS sid_a FROM v$sql
WHERE  UPPER(sql_text) LIKE 'SELECT COUNT(*) FROM TAP WHERE CARD_ID = %';
SELECT plan_table_output FROM TABLE(DBMS_XPLAN.DISPLAY_CURSOR('&v_sql_a', NULL, 'BASIC +ROWS'));

PROMPT ===== 2b. Plan of B (full scan)
COLUMN sid_b NEW_VALUE v_sql_b NOPRINT
SELECT MIN(sql_id) AS sid_b FROM v$sql
WHERE  UPPER(sql_text) LIKE 'SELECT COUNT(*) FROM TAP WHERE CARD_ID + 0%';
SELECT plan_table_output FROM TABLE(DBMS_XPLAN.DISPLAY_CURSOR('&v_sql_b', NULL, 'BASIC +ROWS'));

PROMPT ===== 3. The trace file, read with SQL (first lines about our two queries)
COLUMN trace_filename FORMAT A40
COLUMN line_number    FORMAT 99999
COLUMN payload        FORMAT A110
SELECT trace_filename, line_number, SUBSTR(payload, 1, 110) AS payload
FROM   v$diag_trace_file_contents
WHERE  trace_filename LIKE '%BUSSEAT_28399%'
AND    UPPER(payload) LIKE '%FROM TAP WHERE CARD_ID%'
ORDER  BY line_number
FETCH FIRST 4 ROWS ONLY;

SET FEEDBACK ON

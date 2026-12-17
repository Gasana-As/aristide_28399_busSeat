/* =====================================================================
   Student : DUSHIMIMANA GASANA Aristide      ID : 28399     Group : B
   Project : BusSeat - Kigali Bus Card and Boarding System
   PDB     : b_28399_aristide_busseat_db
   File    : plsql/performance/01_trace_session.sql        (Phase VI)
   Purpose : SQL TRACE + TKPROF - measure, don't guess.
     The same question "how many taps did this card make?" is asked
     100 times in two ways:
       A  WHERE card_id = :id        -> uses index idx_tap_card_id
       B  WHERE card_id + 0 = :id    -> "+ 0" hides the column from the
                                        index, so Oracle reads the WHOLE
                                        tap table (41,000+ rows) each time
     Then the analytics package refresh is traced as a real workload.
     TKPROF turns the raw trace file into a readable report.
   ===================================================================== */
SET SERVEROUTPUT ON
SET FEEDBACK OFF

-- name tag added to the trace file name, so it is easy to find
ALTER SESSION SET tracefile_identifier = 'BUSSEAT_28399';
ALTER SESSION SET timed_statistics = TRUE;
ALTER SESSION SET sql_trace = TRUE;

DECLARE
  l_card_id bus_card.card_id%TYPE;
  l_n       PLS_INTEGER;
  l_rows    PLS_INTEGER;
BEGIN
  SELECT card_id INTO l_card_id FROM bus_card WHERE card_number = 'TG1479208041';

  FOR i IN 1 .. 100 LOOP          -- A: with the index
    SELECT COUNT(*) INTO l_n
    FROM   tap WHERE card_id = l_card_id;
  END LOOP;

  FOR i IN 1 .. 100 LOOP          -- B: index switched off by "+ 0"
    SELECT COUNT(*) INTO l_n
    FROM   tap WHERE card_id + 0 = l_card_id;
  END LOOP;

  pkg_busseat_analytics.pr_refresh_stats(l_rows);   -- real workload
  DBMS_OUTPUT.PUT_LINE('Card ' || l_card_id || ' has ' || l_n
                       || ' taps; workload traced.');
END;
/

ALTER SESSION SET sql_trace = FALSE;

-- where Oracle wrote the trace file
COLUMN trace_file FORMAT A110
COLUMN trace_file NEW_VALUE v_trc
SELECT value AS trace_file FROM v$diag_info WHERE name = 'Default Trace File';

PROMPT
PROMPT ==================================================================
PROMPT Now open a Windows COMMAND PROMPT (cmd) and run these 2 lines:
PROMPT
PROMPT mkdir C:\Users\HP\Documents\aristide_28399_busSeat\docs\performance
PROMPT tkprof "&v_trc" C:\Users\HP\Documents\aristide_28399_busSeat\docs\performance\tkprof_busseat.txt sys=no sort=exeela,fchela
PROMPT ==================================================================
SET FEEDBACK ON

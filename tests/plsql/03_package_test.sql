/* =====================================================================
   Student : DUSHIMIMANA GASANA Aristide      ID : 28399     Group : B
   File    : tests/plsql/03_package_test.sql               (Phase V)
   Purpose : Run the package and show the risk results.
   ===================================================================== */
SET SERVEROUTPUT ON
SET FEEDBACK OFF

DECLARE
  l_rows PLS_INTEGER;
BEGIN
  pkg_busseat_analytics.pr_refresh_stats(l_rows);
  DBMS_OUTPUT.PUT_LINE('Rows inserted by FORALL: ' || l_rows
     || '  at ' || TO_CHAR(pkg_busseat_analytics.g_last_refresh, 'HH24:MI:SS'));
  DBMS_OUTPUT.PUT_LINE('--- 5 riskiest slots');
  pkg_busseat_analytics.pr_show_risky(5);
END;
/

PROMPT --- totals must match the database
SELECT COUNT(*) AS slots, SUM(trips) AS trips, SUM(passengers) AS passengers
FROM   route_hour_stats;

PROMPT --- slots per risk level
SELECT risk_level, COUNT(*) AS slots
FROM   route_hour_stats GROUP BY risk_level ORDER BY MIN(risk_score) DESC;

PROMPT --- invalid input: p_top = 0 must be refused
BEGIN
  pkg_busseat_analytics.pr_show_risky(0);
EXCEPTION WHEN OTHERS THEN DBMS_OUTPUT.PUT_LINE(SQLERRM);
END;
/
SET FEEDBACK ON

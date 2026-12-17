/* =====================================================================
   Student : DUSHIMIMANA GASANA Aristide      ID : 28399     Group : B
   File    : plsql/tests/08_roles_test.sql                 (Phase VI)
   Run as  : aristide_admin (the script logs in as the clerk, then the
             analyst, and ends logged in as aristide_admin again)
   Purpose : Show what each role CAN and CANNOT do.
             The CANNOT lines MUST end in an error - that is the proof.
   ===================================================================== */
SET SERVEROUTPUT ON
SET FEEDBACK ON
SET VERIFY OFF
SET LINESIZE 150

-- remember an agent centre id for the clerk (the clerk cannot read tables)
COLUMN c NEW_VALUE v_center NOPRINT
SELECT MIN(center_id) AS c FROM agent_center;

PROMPT
PROMPT ############################## CLERK ##############################
CONNECT clerk_28399/clerk@localhost:1521/b_28399_aristide_busseat_db
SHOW USER

PROMPT ----- C1 CAN: top up a card through the procedure
DECLARE
  l_bal NUMBER;
BEGIN
  aristide_admin.pr_top_up_card('TG1479208041', &v_center, 'MTN MoMo', 500, l_bal);
  DBMS_OUTPUT.PUT_LINE('Top-up done, new balance ' || l_bal);
END;
/

PROMPT ----- C2 CAN: read one card balance through the function
SELECT aristide_admin.fn_card_balance('TG1479208041') AS balance FROM dual;

PROMPT ----- C3 CANNOT: read the card table directly (expect ORA-00942)
SELECT COUNT(*) FROM aristide_admin.bus_card;

PROMPT ----- C4 CANNOT: give a card free money with UPDATE (expect ORA-00942)
UPDATE aristide_admin.bus_card SET balance_rwf = 1000000 WHERE card_number = 'TG1479208041';

PROMPT ----- C5 CANNOT: read the analysts' reports (expect ORA-00942)
SELECT COUNT(*) FROM aristide_admin.route_hour_stats;

PROMPT
PROMPT ############################## ANALYST ##############################
CONNECT analyst_28399/analyst@localhost:1521/b_28399_aristide_busseat_db
SHOW USER

PROMPT ----- A1 CAN: read the risk stats
SELECT risk_level, COUNT(*) AS slots
FROM   aristide_admin.route_hour_stats GROUP BY risk_level ORDER BY 2 DESC;

PROMPT ----- A2 CAN: run the analytics package
EXEC aristide_admin.pkg_busseat_analytics.pr_show_risky(3)

PROMPT ----- A3 CANNOT: delete report rows (expect ORA-01031 insufficient privileges)
DELETE FROM aristide_admin.route_hour_stats;

PROMPT ----- A4 CANNOT: put money on a card (expect PLS-00201 / ORA-06550)
DECLARE
  l_bal NUMBER;
BEGIN
  aristide_admin.pr_top_up_card('TG1479208041', &v_center, 'MTN MoMo', 500, l_bal);
END;
/

PROMPT ----- A5 CANNOT: use the test clock to cheat the weekday rule (expect PLS-00201)
EXEC aristide_admin.pkg_clock.g_override := SYSDATE

PROMPT
PROMPT ############################## back to the owner ##############################
CONNECT aristide_admin/aristide@localhost:1521/b_28399_aristide_busseat_db
SHOW USER

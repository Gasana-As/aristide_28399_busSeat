/* =====================================================================
   Student : DUSHIMIMANA GASANA Aristide      ID : 28399     Group : B
   Project : BusSeat - Kigali Bus Card and Boarding System
   PDB     : b_28399_aristide_busseat_db
   File    : plsql/security/04_sql_injection_demo.sql      (Phase VI)
   Purpose : SQL INJECTION - the danger and the fix.
     fn_card_lookup_unsafe : glues the typed text INTO the SQL string
     fn_card_lookup_safe   : passes the text as a BIND VARIABLE (:card)
   A clerk types a card number on the counter screen. If a dishonest
   user types   x' OR '1'='1   instead:
     unsafe -> the WHERE becomes always TRUE: every card and the
               money on all of them is revealed
     safe   -> Oracle looks for a card literally named  x' OR '1'='1
               and finds none
   At the end the unsafe function is DROPPED: it exists only for this
   demo and is never granted to anybody.
   ===================================================================== */
SET SERVEROUTPUT ON
SET FEEDBACK OFF
SET LINESIZE 150
COLUMN typed_text FORMAT A20
COLUMN unsafe     FORMAT A45
COLUMN safe       FORMAT A45

------------------------------------------------------------ UNSAFE
CREATE OR REPLACE FUNCTION fn_card_lookup_unsafe (p_card IN VARCHAR2)
RETURN VARCHAR2
IS
  l_sql   VARCHAR2(400);
  l_cards NUMBER;
  l_money NUMBER;
BEGIN
  -- DANGER: the user's text becomes part of the SQL command
  l_sql := 'SELECT COUNT(*), NVL(SUM(balance_rwf),0) FROM bus_card '
        || 'WHERE card_number = ''' || p_card || '''';
  EXECUTE IMMEDIATE l_sql INTO l_cards, l_money;
  RETURN l_cards || ' card(s), ' || l_money || ' RWF';
EXCEPTION
  WHEN OTHERS THEN RETURN 'ERROR ' || SUBSTR(SQLERRM, 1, 30);
END fn_card_lookup_unsafe;
/
SHOW ERRORS

------------------------------------------------------------ SAFE
CREATE OR REPLACE FUNCTION fn_card_lookup_safe (p_card IN VARCHAR2)
RETURN VARCHAR2
IS
  l_cards NUMBER;
  l_money NUMBER;
BEGIN
  -- SAFE: the text is only a VALUE (:card), never part of the command
  EXECUTE IMMEDIATE
    'SELECT COUNT(*), NVL(SUM(balance_rwf),0) FROM bus_card WHERE card_number = :card'
    INTO l_cards, l_money
    USING p_card;
  RETURN l_cards || ' card(s), ' || l_money || ' RWF';
END fn_card_lookup_safe;
/
SHOW ERRORS

------------------------------------------------------------ the demo
PROMPT
PROMPT ===== Same input given to both functions (row 1 honest, row 2 attack)
SELECT typed_text,
       fn_card_lookup_unsafe(typed_text) AS unsafe,
       fn_card_lookup_safe(typed_text)   AS safe
FROM  (SELECT 'TG1479208041'      AS typed_text FROM dual UNION ALL
       SELECT 'x'' OR ''1''=''1'  FROM dual);

PROMPT
PROMPT ===== What the UNSAFE function really sent to Oracle:
PROMPT SELECT COUNT(*), ... FROM bus_card WHERE card_number = 'x' OR '1'='1'
PROMPT ('1'='1' is always TRUE, so EVERY card matches)

------------------------------------------------------------ clean up
DROP FUNCTION fn_card_lookup_unsafe;
PROMPT
PROMPT Unsafe function dropped. Only the safe (bind variable) version stays.
SET FEEDBACK ON

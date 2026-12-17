/* =====================================================================
   Student : DUSHIMIMANA GASANA Aristide      ID : 28399     Group : B
   Project : BusSeat - Kigali Bus Card and Boarding System
   PDB     : b_28399_aristide_busseat_db
   File    : plsql/functions/01_fn_card_balance.sql        (Phase V)
   Type    : LOOKUP function
   Purpose : Money on a card, found by the number printed on it.
   Used in : pr_board_bus, fn_can_board, the agent centre screens.
   Errors  : -20011 card number unknown
   ===================================================================== */
CREATE OR REPLACE FUNCTION fn_card_balance (
  p_card_number IN bus_card.card_number%TYPE
) RETURN bus_card.balance_rwf%TYPE
IS
  l_balance bus_card.balance_rwf%TYPE;
BEGIN
  SELECT balance_rwf
  INTO   l_balance
  FROM   bus_card
  WHERE  card_number = UPPER(TRIM(p_card_number));

  RETURN l_balance;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(-20011,
      'Card ' || p_card_number || ' does not exist.');
END fn_card_balance;
/
SHOW ERRORS

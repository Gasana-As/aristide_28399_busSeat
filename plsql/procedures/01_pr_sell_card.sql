/* =====================================================================
   Student : DUSHIMIMANA GASANA Aristide      ID : 28399     Group : B
   Project : BusSeat - Kigali Bus Card and Boarding System
   PDB     : b_28399_aristide_busseat_db
   File    : plsql/procedures/01_pr_sell_card.sql          (Phase V)
   Purpose : An agent centre sells a NEW bus card (500 RWF).
             Inserts the card (balance 0, ACTIVE) and the sale.
   Params  : IN  card number, age group, centre id
             OUT new card id
   Errors  : -20021 card number already sold
             -20022 agent centre unknown
             -20023 card number format wrong (must be TG + 10 digits)
   ===================================================================== */
CREATE OR REPLACE PROCEDURE pr_sell_card (
  p_card_number IN  bus_card.card_number%TYPE,
  p_age_group   IN  bus_card.age_group%TYPE,
  p_center_id   IN  agent_center.center_id%TYPE,
  p_card_id     OUT bus_card.card_id%TYPE
)
IS
  l_number bus_card.card_number%TYPE := UPPER(TRIM(p_card_number));
  l_count  PLS_INTEGER;
BEGIN
  IF NOT REGEXP_LIKE(l_number, '^TG[0-9]{10}$') THEN
    RAISE_APPLICATION_ERROR(-20023,
      'Card number ' || p_card_number || ' must be TG followed by 10 digits.');
  END IF;

  SELECT COUNT(*) INTO l_count FROM agent_center WHERE center_id = p_center_id;
  IF l_count = 0 THEN
    RAISE_APPLICATION_ERROR(-20022, 'Agent centre ' || p_center_id || ' does not exist.');
  END IF;

  INSERT INTO bus_card (card_number, age_group, balance_rwf, card_status)
  VALUES (l_number, p_age_group, 0, 'ACTIVE')
  RETURNING card_id INTO p_card_id;

  INSERT INTO card_sale (card_id, center_id, sold_at, price_rwf)
  VALUES (p_card_id, p_center_id, SYSDATE, 500);

  COMMIT;
EXCEPTION
  WHEN DUP_VAL_ON_INDEX THEN
    ROLLBACK;
    RAISE_APPLICATION_ERROR(-20021, 'Card ' || l_number || ' was already sold.');
END pr_sell_card;
/
SHOW ERRORS

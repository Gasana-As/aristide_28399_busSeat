/* =====================================================================
   Student : DUSHIMIMANA GASANA Aristide      ID : 28399     Group : B
   Project : BusSeat - Kigali Bus Card and Boarding System
   PDB     : b_28399_aristide_busseat_db
   File    : plsql/procedures/02_pr_top_up_card.sql        (Phase V)
   Purpose : Put money on a card at an agent centre, paid by
             MTN MoMo, Airtel Money, BK or Cash.
             Records the top-up and raises the card balance.
   Params  : IN  card number, centre id, channel name, amount
             OUT new balance
   Errors  : -20011 card unknown
             -20022 agent centre unknown
             -20024 payment channel unknown
             -20025 amount outside 100 - 100,000 RWF
             -20026 card not ACTIVE (blocked or lost)
   ===================================================================== */
CREATE OR REPLACE PROCEDURE pr_top_up_card (
  p_card_number IN  bus_card.card_number%TYPE,
  p_center_id   IN  agent_center.center_id%TYPE,
  p_channel     IN  payment_channel.channel_name%TYPE,
  p_amount      IN  card_topup.amount_rwf%TYPE,
  p_new_balance OUT bus_card.balance_rwf%TYPE
)
IS
  l_card_id    bus_card.card_id%TYPE;
  l_status     bus_card.card_status%TYPE;
  l_channel_id payment_channel.channel_id%TYPE;
  l_count      PLS_INTEGER;
BEGIN
  IF p_amount IS NULL OR p_amount NOT BETWEEN 100 AND 100000 THEN
    RAISE_APPLICATION_ERROR(-20025, 'Top-up must be between 100 and 100,000 RWF.');
  END IF;

  -- lock the card row so two top-ups at the same moment cannot clash
  BEGIN
    SELECT card_id, card_status INTO l_card_id, l_status
    FROM   bus_card
    WHERE  card_number = UPPER(TRIM(p_card_number))
    FOR UPDATE;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RAISE_APPLICATION_ERROR(-20011, 'Card ' || p_card_number || ' does not exist.');
  END;

  IF l_status <> 'ACTIVE' THEN
    RAISE_APPLICATION_ERROR(-20026, 'Card ' || p_card_number || ' is ' || l_status || '.');
  END IF;

  SELECT COUNT(*) INTO l_count FROM agent_center WHERE center_id = p_center_id;
  IF l_count = 0 THEN
    RAISE_APPLICATION_ERROR(-20022, 'Agent centre ' || p_center_id || ' does not exist.');
  END IF;

  BEGIN
    SELECT channel_id INTO l_channel_id
    FROM   payment_channel
    WHERE  UPPER(channel_name) = UPPER(TRIM(p_channel));
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RAISE_APPLICATION_ERROR(-20024, 'Payment channel ' || p_channel || ' does not exist.');
  END;

  INSERT INTO card_topup (card_id, center_id, channel_id, amount_rwf, topup_at)
  VALUES (l_card_id, p_center_id, l_channel_id, p_amount, SYSDATE);

  UPDATE bus_card
  SET    balance_rwf = balance_rwf + p_amount
  WHERE  card_id = l_card_id
  RETURNING balance_rwf INTO p_new_balance;

  COMMIT;
EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK;
    RAISE;
END pr_top_up_card;
/
SHOW ERRORS

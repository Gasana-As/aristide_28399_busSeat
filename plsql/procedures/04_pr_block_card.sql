/* =====================================================================
   Student : DUSHIMIMANA GASANA Aristide      ID : 28399     Group : B
   Project : BusSeat - Kigali Bus Card and Boarding System
   PDB     : b_28399_aristide_busseat_db
   File    : plsql/procedures/04_pr_block_card.sql         (Phase V)
   Purpose : Change a card's status: a passenger reports it LOST, the
             operator BLOCKS it, or it is made ACTIVE again.
   Params  : IN     card number
             IN OUT status: you send the NEW status,
                    you get back 'OLD -> NEW' (e.g. 'ACTIVE -> BLOCKED')
   Errors  : -20011 card unknown
             -20028 status not ACTIVE / BLOCKED / LOST
             -20029 card already has that status
   ===================================================================== */
CREATE OR REPLACE PROCEDURE pr_block_card (
  p_card_number IN     bus_card.card_number%TYPE,
  p_status      IN OUT VARCHAR2
)
IS
  l_new bus_card.card_status%TYPE := UPPER(TRIM(p_status));
  l_old bus_card.card_status%TYPE;
BEGIN
  IF l_new NOT IN ('ACTIVE', 'BLOCKED', 'LOST') THEN
    RAISE_APPLICATION_ERROR(-20028,
      'Status ' || p_status || ' is not allowed (ACTIVE, BLOCKED or LOST).');
  END IF;

  BEGIN
    SELECT card_status INTO l_old
    FROM   bus_card
    WHERE  card_number = UPPER(TRIM(p_card_number))
    FOR UPDATE;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RAISE_APPLICATION_ERROR(-20011, 'Card ' || p_card_number || ' does not exist.');
  END;

  IF l_old = l_new THEN
    RAISE_APPLICATION_ERROR(-20029, 'Card ' || p_card_number || ' is already ' || l_new || '.');
  END IF;

  UPDATE bus_card
  SET    card_status = l_new
  WHERE  card_number = UPPER(TRIM(p_card_number));

  COMMIT;
  p_status := l_old || ' -> ' || l_new;   -- the OUT part of IN OUT
END pr_block_card;
/
SHOW ERRORS

/* =====================================================================
   Student : DUSHIMIMANA GASANA Aristide      ID : 28399     Group : B
   Project : BusSeat - Kigali Bus Card and Boarding System
   PDB     : b_28399_aristide_busseat_db
   File    : database/dml/04_clean.sql                  (Phase IV - Task 8)
   Run as  : aristide_admin, after the staging load
   Purpose : Clean COPIES of the staging tables (STG_TAPS and STG_TOPUPS
             stay exactly as loaded). Each step writes how many rows it
             changed into STG_CLEAN_LOG. Nothing is deleted for good:
             removed rows go to STG_TAP_REJECTS with the reason.

   Problem from the dataset card            -> step
     hidden spaces / Windows line ends      -> 1  trim
     60 stop names like 'downtown '         -> 2  one spelling per stop
     35 bus types 'bus' / 'COASTER'         -> 3  one spelling per type
     40 fares stored as 'RWF 330'           -> 4  keep the number only
     payment modes as free text             -> 5  codes BUS_CARD / MOMO_QR
     20 channels 'momo', 'MoMo', 'Airtel'   -> 6  one name per channel
     25 boardings without a time            -> 7  time of the trip's first tap
     30 duplicated boardings                -> 8  keep first, reject copies
     dates and numbers stored as text       -> 9  convert to DATE / NUMBER
   ===================================================================== */

SET ECHO ON
SET SERVEROUTPUT ON SIZE UNLIMITED
SPOOL C:\Users\HP\Documents\aristide_28399_busSeat\screenshots\phase4_clean_output.txt

-- ---------------------------------------------------------------------
-- 0) Work tables (dropped first so the script can run again)
-- ---------------------------------------------------------------------
DROP TABLE IF EXISTS stg_taps_clean   PURGE;
DROP TABLE IF EXISTS stg_topups_clean PURGE;
DROP TABLE IF EXISTS stg_tap_rejects  PURGE;
DROP TABLE IF EXISTS stg_clean_log    PURGE;

-- copy of the raw text + typed columns filled in step 9
CREATE TABLE stg_taps_clean TABLESPACE busseat_data AS
SELECT s.*,
       CAST(NULL AS DATE)        AS tap_at,
       CAST(NULL AS NUMBER(12))  AS tap_no,
       CAST(NULL AS NUMBER(10))  AS trip_num,
       CAST(NULL AS NUMBER(3))   AS capacity_num,
       CAST(NULL AS NUMBER(5,1)) AS distance_num,
       CAST(NULL AS NUMBER(6))   AS fare_num
FROM   stg_taps s;

CREATE TABLE stg_topups_clean TABLESPACE busseat_data AS
SELECT s.*,
       CAST(NULL AS DATE)        AS topup_at,
       CAST(NULL AS NUMBER(10))  AS topup_no,
       CAST(NULL AS NUMBER(7))   AS amount_num,
       CAST(NULL AS NUMBER(5))   AS price_num
FROM   stg_topups s;

-- removed rows are kept here with the reason (nothing is lost)
CREATE TABLE stg_tap_rejects TABLESPACE busseat_data AS
SELECT s.*, CAST(NULL AS VARCHAR2(60)) AS reject_reason
FROM   stg_taps_clean s
WHERE  1 = 0;

CREATE TABLE stg_clean_log (
  step_no       NUMBER(2),
  step_name     VARCHAR2(70),
  rows_changed  NUMBER,
  logged_at     DATE DEFAULT SYSDATE
) TABLESPACE busseat_data;

-- ---------------------------------------------------------------------
-- 1..9) Cleaning steps
-- ---------------------------------------------------------------------
DECLARE
  l_rows  NUMBER;
  l_bad   NUMBER;

  PROCEDURE log_step (p_no NUMBER, p_name VARCHAR2, p_rows NUMBER) IS
  BEGIN
    INSERT INTO stg_clean_log (step_no, step_name, rows_changed)
    VALUES (p_no, p_name, p_rows);
    DBMS_OUTPUT.PUT_LINE('Step ' || p_no || ' - ' || RPAD(p_name, 50) ||
                         ': ' || p_rows || ' rows changed');
  END log_step;
BEGIN
  -- Step 1: remove spaces at both ends and hidden carriage returns
  UPDATE stg_taps_clean
  SET    from_stop    = TRIM(REPLACE(from_stop,    CHR(13))),
         to_stop      = TRIM(REPLACE(to_stop,      CHR(13))),
         bus_type     = TRIM(REPLACE(bus_type,     CHR(13))),
         fare_rwf     = TRIM(REPLACE(fare_rwf,     CHR(13))),
         payment_mode = TRIM(REPLACE(payment_mode, CHR(13)))
  WHERE  from_stop    <> TRIM(REPLACE(from_stop,    CHR(13)))
     OR  to_stop      <> TRIM(REPLACE(to_stop,      CHR(13)))
     OR  bus_type     <> TRIM(REPLACE(bus_type,     CHR(13)))
     OR  fare_rwf     <> TRIM(REPLACE(fare_rwf,     CHR(13)))
     OR  payment_mode <> TRIM(REPLACE(payment_mode, CHR(13)));
  l_rows := SQL%ROWCOUNT;
  UPDATE stg_topups_clean
  SET    channel        = TRIM(REPLACE(channel,        CHR(13))),
         card_price_rwf = TRIM(REPLACE(card_price_rwf, CHR(13)))
  WHERE  channel        <> TRIM(REPLACE(channel,        CHR(13)))
     OR  card_price_rwf <> TRIM(REPLACE(card_price_rwf, CHR(13)));
  log_step(1, 'Trim spaces and carriage returns', l_rows + SQL%ROWCOUNT);

  -- Step 2: 'downtown' -> 'Downtown' (one spelling per stop)
  UPDATE stg_taps_clean
  SET    from_stop = INITCAP(from_stop)
  WHERE  from_stop <> INITCAP(from_stop);
  log_step(2, 'Stop names to one spelling (Initcap)', SQL%ROWCOUNT);

  -- Step 3: 'bus' -> 'Bus', 'COASTER' -> 'Coaster'
  UPDATE stg_taps_clean
  SET    bus_type = INITCAP(bus_type)
  WHERE  bus_type <> INITCAP(bus_type);
  log_step(3, 'Bus types to one spelling (Initcap)', SQL%ROWCOUNT);

  -- Step 4: 'RWF 330' -> '330'
  UPDATE stg_taps_clean
  SET    fare_rwf = TRIM(REPLACE(UPPER(fare_rwf), 'RWF'))
  WHERE  UPPER(fare_rwf) LIKE 'RWF%';
  log_step(4, 'Fare text RWF 330 -> 330', SQL%ROWCOUNT);

  -- Step 5: payment modes to the codes allowed by ck_tap_payment_mode
  UPDATE stg_taps_clean
  SET    payment_mode = CASE payment_mode
                          WHEN 'Bus card'      THEN 'BUS_CARD'
                          WHEN 'MTN MoMo (QR)' THEN 'MOMO_QR'
                          ELSE payment_mode END;
  log_step(5, 'Payment modes to codes BUS_CARD / MOMO_QR', SQL%ROWCOUNT);

  -- Step 6: one name per payment channel
  UPDATE stg_topups_clean
  SET    channel = CASE WHEN UPPER(channel) = 'MOMO'   THEN 'MTN MoMo'
                        WHEN UPPER(channel) = 'AIRTEL' THEN 'Airtel Money'
                        ELSE channel END
  WHERE  UPPER(channel) IN ('MOMO', 'AIRTEL');
  log_step(6, 'Channels momo/MoMo/Airtel -> MTN MoMo/Airtel Money',
           SQL%ROWCOUNT);

  -- Step 7: a boarding without a time gets the time of the first tap of
  -- the same trip (passengers board within 3 minutes of departure)
  UPDATE stg_taps_clean c
  SET    tap_datetime = (SELECT MIN(x.tap_datetime)
                         FROM   stg_taps_clean x
                         WHERE  x.trip_no = c.trip_no
                         AND    x.tap_datetime IS NOT NULL)
  WHERE  c.tap_datetime IS NULL;
  log_step(7, 'Empty tap time -> first tap time of the trip', SQL%ROWCOUNT);

  -- Step 8: the same tap_id twice = a duplicate. Keep the first copy in
  -- file order (smallest src_line); move the others to the reject table.
  INSERT INTO stg_tap_rejects
  SELECT c.*, 'DUPLICATE TAP_ID'
  FROM   stg_taps_clean c
  WHERE  c.ROWID IN (SELECT rid FROM (
                       SELECT ROWID AS rid,
                              ROW_NUMBER() OVER (PARTITION BY tap_id
                                                 ORDER BY src_line) AS copy_no
                       FROM   stg_taps_clean)
                     WHERE copy_no > 1);
  DELETE FROM stg_taps_clean
  WHERE  ROWID IN (SELECT rid FROM (
                     SELECT ROWID AS rid,
                            ROW_NUMBER() OVER (PARTITION BY tap_id
                                               ORDER BY src_line) AS copy_no
                     FROM   stg_taps_clean)
                   WHERE copy_no > 1);
  log_step(8, 'Duplicate taps removed (kept in STG_TAP_REJECTS)', SQL%ROWCOUNT);

  -- Step 9: text -> real types. First count values that would fail;
  -- stop if there are any, so they can be looked at.
  SELECT COUNT(*) INTO l_bad
  FROM   stg_taps_clean
  WHERE  VALIDATE_CONVERSION(tap_datetime AS DATE, 'YYYY-MM-DD HH24:MI:SS') = 0
     OR  VALIDATE_CONVERSION(tap_id      AS NUMBER) = 0
     OR  VALIDATE_CONVERSION(trip_no     AS NUMBER) = 0
     OR  VALIDATE_CONVERSION(capacity    AS NUMBER) = 0
     OR  VALIDATE_CONVERSION(distance_km AS NUMBER) = 0
     OR  VALIDATE_CONVERSION(fare_rwf    AS NUMBER) = 0;
  SELECT l_bad + COUNT(*) INTO l_bad
  FROM   stg_topups_clean
  WHERE  VALIDATE_CONVERSION(topup_datetime AS DATE, 'YYYY-MM-DD HH24:MI') = 0
     OR  VALIDATE_CONVERSION(topup_id   AS NUMBER) = 0
     OR  VALIDATE_CONVERSION(amount_rwf AS NUMBER) = 0;
  IF l_bad > 0 THEN
    RAISE_APPLICATION_ERROR(-20900, l_bad ||
      ' rows cannot be converted. Look at them before going on.');
  END IF;

  UPDATE stg_taps_clean
  SET    tap_at       = TO_DATE(tap_datetime, 'YYYY-MM-DD HH24:MI:SS'),
         tap_no       = TO_NUMBER(tap_id),
         trip_num     = TO_NUMBER(trip_no),
         capacity_num = TO_NUMBER(capacity),
         distance_num = TO_NUMBER(distance_km),
         fare_num     = TO_NUMBER(fare_rwf);
  l_rows := SQL%ROWCOUNT;
  UPDATE stg_topups_clean
  SET    topup_at   = TO_DATE(topup_datetime, 'YYYY-MM-DD HH24:MI'),
         topup_no   = TO_NUMBER(topup_id),
         amount_num = TO_NUMBER(amount_rwf),
         price_num  = TO_NUMBER(card_price_rwf DEFAULT NULL ON CONVERSION ERROR);
  log_step(9, 'Text converted to DATE and NUMBER', l_rows + SQL%ROWCOUNT);

  COMMIT;
END;
/

-- ---------------------------------------------------------------------
-- Results
-- ---------------------------------------------------------------------
SET LINESIZE 200
COLUMN step_name FORMAT A52
SELECT step_no, step_name, rows_changed FROM stg_clean_log ORDER BY step_no;
-- Expected (from the dataset card):
--   1 trim .............. 60 (the trailing space of 'downtown ' etc.)
--   2 stops ............. 60     3 bus types ....... 35
--   4 fares ............. 40     5 payment modes ... 41650
--   6 channels .......... 20     7 empty times ..... 25
--   8 duplicates ........ 30     9 converted ....... 41620 + 2661 = 44281

-- Rows after cleaning. Expected: 41620 taps, 30 rejected, 2661 top-ups
SELECT (SELECT COUNT(*) FROM stg_taps)         AS raw_taps,
       (SELECT COUNT(*) FROM stg_taps_clean)   AS clean_taps,
       (SELECT COUNT(*) FROM stg_tap_rejects)  AS rejected_taps,
       (SELECT COUNT(*) FROM stg_topups_clean) AS clean_topups
FROM dual;

-- The 5 problems are gone. Expected: all 0
SELECT 'stop lower case + space' AS problem, COUNT(*) AS rows_left
FROM   stg_taps_clean WHERE from_stop <> INITCAP(TRIM(from_stop))
UNION ALL
SELECT 'fare stored as RWF text', COUNT(*) FROM stg_taps_clean WHERE fare_rwf LIKE 'RWF%'
UNION ALL
SELECT 'empty tap time',          COUNT(*) FROM stg_taps_clean WHERE tap_at IS NULL
UNION ALL
SELECT 'bus_type wrong case',     COUNT(*) FROM stg_taps_clean WHERE bus_type IN ('bus', 'COASTER')
UNION ALL
SELECT 'channel spelling',        COUNT(*) FROM stg_topups_clean
                                  WHERE channel IN ('momo', 'MoMo', 'Airtel')
UNION ALL
SELECT 'duplicate tap_id',        COUNT(*) - COUNT(DISTINCT tap_no) FROM stg_taps_clean;

-- Distinct values now (expected: 4 start stops, 2 bus types, 4 channels)
SELECT 'start stops' AS what, COUNT(DISTINCT from_stop) AS distinct_values FROM stg_taps_clean
UNION ALL SELECT 'bus types', COUNT(DISTINCT bus_type) FROM stg_taps_clean
UNION ALL SELECT 'channels',  COUNT(DISTINCT channel)  FROM stg_topups_clean;

SPOOL OFF

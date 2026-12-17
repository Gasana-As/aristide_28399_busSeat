-- Student: DUSHIMIMANA GASANA Aristide | ID 28399 | Group B | BusSeat
-- SQL*Loader control file: loads the raw top-ups CSV into STG_TOPUPS.
-- SKIP=1 jumps over the header line. RECNUM stores the record number.
-- Run from the repository folder (Windows Command Prompt).
OPTIONS (SKIP=1, ERRORS=0)
LOAD DATA
CHARACTERSET UTF8
INFILE 'data\raw\kigali_card_topups_SIMULATED.csv'
TRUNCATE
INTO TABLE stg_topups
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
TRAILING NULLCOLS
(
  src_line             RECNUM,
  topup_id             CHAR(100),
  topup_datetime       CHAR(100),
  card_number          CHAR(100),
  agent_center         CHAR(100),
  center_district      CHAR(100),
  channel              CHAR(100),
  amount_rwf           CHAR(100),
  card_sold_here       CHAR(100),
  card_price_rwf       CHAR(100)
)

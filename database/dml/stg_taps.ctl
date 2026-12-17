-- Student: DUSHIMIMANA GASANA Aristide | ID 28399 | Group B | BusSeat
-- SQL*Loader control file: loads the raw taps CSV into STG_TAPS (all text).
-- SKIP=1 jumps over the header line. RECNUM stores the record number.
-- Run from the repository folder (Windows Command Prompt).
OPTIONS (SKIP=1, ERRORS=0)
LOAD DATA
CHARACTERSET UTF8
INFILE 'data\raw\kigali_bus_taps_SIMULATED.csv'
TRUNCATE
INTO TABLE stg_taps
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
TRAILING NULLCOLS
(
  src_line             RECNUM,
  tap_id               CHAR(100),
  trip_no              CHAR(100),
  tap_datetime         CHAR(100),
  card_number          CHAR(100),
  passenger_age_group  CHAR(100),
  operator             CHAR(100),
  bus_plate            CHAR(100),
  bus_type             CHAR(100),
  capacity             CHAR(100),
  driver_code          CHAR(100),
  driver_name          CHAR(100),
  route_no             CHAR(100),
  from_stop            CHAR(100),
  to_stop              CHAR(100),
  from_district        CHAR(100),
  to_district          CHAR(100),
  distance_km          CHAR(100),
  fare_rwf             CHAR(100),
  payment_mode         CHAR(100)
)

/* =====================================================================
   Student : DUSHIMIMANA GASANA Aristide      ID : 28399     Group : B
   Project : BusSeat - Kigali Bus Card and Boarding System
   PDB     : b_28399_aristide_busseat_db
   File    : database/dml/03_staging_tables.sql        (Phase IV - Task 7)
   Run as  : aristide_admin (SQL*Plus)
   Purpose : Two staging tables that receive the raw CSV files exactly as
             they are. Every column is text (VARCHAR2), so no row is
             refused while loading; types are fixed later in cleaning.
             SRC_LINE keeps the record number in the file, so we know
             which copy of a duplicate came first.
   Next    : load the CSV files with SQL*Loader (stg_taps.ctl and
             stg_topups.ctl), then run the checks at the bottom.
   ===================================================================== */

SET ECHO ON

DROP TABLE IF EXISTS stg_taps   PURGE;
DROP TABLE IF EXISTS stg_topups PURGE;

-- One column per field of kigali_bus_taps_SIMULATED.csv (19 fields)
CREATE TABLE stg_taps (
  src_line             NUMBER,
  tap_id               VARCHAR2(100),
  trip_no              VARCHAR2(100),
  tap_datetime         VARCHAR2(100),
  card_number          VARCHAR2(100),
  passenger_age_group  VARCHAR2(100),
  operator             VARCHAR2(100),
  bus_plate            VARCHAR2(100),
  bus_type             VARCHAR2(100),
  capacity             VARCHAR2(100),
  driver_code          VARCHAR2(100),
  driver_name          VARCHAR2(100),
  route_no             VARCHAR2(100),
  from_stop            VARCHAR2(100),
  to_stop              VARCHAR2(100),
  from_district        VARCHAR2(100),
  to_district          VARCHAR2(100),
  distance_km          VARCHAR2(100),
  fare_rwf             VARCHAR2(100),
  payment_mode         VARCHAR2(100)
) TABLESPACE busseat_data;

-- One column per field of kigali_card_topups_SIMULATED.csv (9 fields)
CREATE TABLE stg_topups (
  src_line             NUMBER,
  topup_id             VARCHAR2(100),
  topup_datetime       VARCHAR2(100),
  card_number          VARCHAR2(100),
  agent_center         VARCHAR2(100),
  center_district      VARCHAR2(100),
  channel              VARCHAR2(100),
  amount_rwf           VARCHAR2(100),
  card_sold_here       VARCHAR2(100),
  card_price_rwf       VARCHAR2(100)
) TABLESPACE busseat_data;

PROMPT >>> Staging tables created. Now load the two CSV files with
PROMPT >>> SQL*Loader (see the commands in the instructions), then run
PROMPT >>> database/dml/03b_staging_checks.sql

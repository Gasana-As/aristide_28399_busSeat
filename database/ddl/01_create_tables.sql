/* =====================================================================
   Student : DUSHIMIMANA GASANA Aristide      ID : 28399     Group : B
   Project : BusSeat - Kigali Bus Card and Boarding System
   PDB     : b_28399_aristide_busseat_db
   File    : database/ddl/01_create_tables.sql       (Phase IV - Task 3)
   Run as  : aristide_admin in the PDB (SQL*Plus)
   Purpose : Create the sequences and the 14 tables of the data
             dictionary, parent tables first. Here each table gets its
             PRIMARY KEY, NOT NULL and DEFAULT rules. UNIQUE, CHECK and
             FOREIGN KEY rules are added in 02_constraints.sql.
   Naming  : every constraint has a name (no SYS_C... names):
             pk_<table>, nn_<table>_<column>
   Re-run  : DROP ... IF EXISTS (Oracle 23ai/26ai) lets the script run
             again from a clean start.
   ===================================================================== */

SET ECHO ON

-- ---------------------------------------------------------------------
-- 0) Remove old objects (children first, then parents)
-- ---------------------------------------------------------------------
DROP TABLE IF EXISTS tap             CASCADE CONSTRAINTS PURGE;
DROP TABLE IF EXISTS card_topup      CASCADE CONSTRAINTS PURGE;
DROP TABLE IF EXISTS card_sale       CASCADE CONSTRAINTS PURGE;
DROP TABLE IF EXISTS trip            CASCADE CONSTRAINTS PURGE;
DROP TABLE IF EXISTS bus_card        CASCADE CONSTRAINTS PURGE;
DROP TABLE IF EXISTS bus             CASCADE CONSTRAINTS PURGE;
DROP TABLE IF EXISTS driver          CASCADE CONSTRAINTS PURGE;
DROP TABLE IF EXISTS route           CASCADE CONSTRAINTS PURGE;
DROP TABLE IF EXISTS agent_center    CASCADE CONSTRAINTS PURGE;
DROP TABLE IF EXISTS stop            CASCADE CONSTRAINTS PURGE;
DROP TABLE IF EXISTS payment_channel CASCADE CONSTRAINTS PURGE;
DROP TABLE IF EXISTS bus_type        CASCADE CONSTRAINTS PURGE;
DROP TABLE IF EXISTS operator        CASCADE CONSTRAINTS PURGE;
DROP TABLE IF EXISTS district        CASCADE CONSTRAINTS PURGE;

DROP SEQUENCE IF EXISTS seq_district;
DROP SEQUENCE IF EXISTS seq_stop;
DROP SEQUENCE IF EXISTS seq_route;
DROP SEQUENCE IF EXISTS seq_operator;
DROP SEQUENCE IF EXISTS seq_bus_type;
DROP SEQUENCE IF EXISTS seq_bus;
DROP SEQUENCE IF EXISTS seq_driver;
DROP SEQUENCE IF EXISTS seq_trip;
DROP SEQUENCE IF EXISTS seq_bus_card;
DROP SEQUENCE IF EXISTS seq_tap;
DROP SEQUENCE IF EXISTS seq_payment_channel;
DROP SEQUENCE IF EXISTS seq_agent_center;
DROP SEQUENCE IF EXISTS seq_card_topup;
DROP SEQUENCE IF EXISTS seq_card_sale;

-- ---------------------------------------------------------------------
-- 1) Sequences: they give the surrogate primary keys.
--    DEFAULT seq.NEXTVAL is used instead of IDENTITY columns because an
--    identity column adds a hidden NOT NULL constraint with a SYS_C name.
-- ---------------------------------------------------------------------
CREATE SEQUENCE seq_district        START WITH 1 NOCACHE;
CREATE SEQUENCE seq_stop            START WITH 1 NOCACHE;
CREATE SEQUENCE seq_route           START WITH 1 NOCACHE;
CREATE SEQUENCE seq_operator        START WITH 1 NOCACHE;
CREATE SEQUENCE seq_bus_type        START WITH 1 NOCACHE;
CREATE SEQUENCE seq_bus             START WITH 1 NOCACHE;
CREATE SEQUENCE seq_driver          START WITH 1 NOCACHE;
CREATE SEQUENCE seq_trip            START WITH 1 CACHE 20;
CREATE SEQUENCE seq_bus_card        START WITH 1 CACHE 20;
-- tap and top-up keep the ids of the raw files, so new rows start above them
CREATE SEQUENCE seq_tap             START WITH 100001 CACHE 100;
CREATE SEQUENCE seq_payment_channel START WITH 1 NOCACHE;
CREATE SEQUENCE seq_agent_center    START WITH 1 NOCACHE;
CREATE SEQUENCE seq_card_topup      START WITH 100001 CACHE 20;
CREATE SEQUENCE seq_card_sale       START WITH 1 CACHE 20;

-- ---------------------------------------------------------------------
-- 2) Parent tables (no foreign keys)
-- ---------------------------------------------------------------------
CREATE TABLE district (
  district_id    NUMBER(4)    DEFAULT seq_district.NEXTVAL,
  district_name  VARCHAR2(40) CONSTRAINT nn_district_district_name NOT NULL,
  CONSTRAINT pk_district PRIMARY KEY (district_id) USING INDEX TABLESPACE busseat_idx
) TABLESPACE busseat_data;

CREATE TABLE operator (
  operator_id    NUMBER(4)    DEFAULT seq_operator.NEXTVAL,
  operator_name  VARCHAR2(60) CONSTRAINT nn_operator_operator_name NOT NULL,
  CONSTRAINT pk_operator PRIMARY KEY (operator_id) USING INDEX TABLESPACE busseat_idx
) TABLESPACE busseat_data;

CREATE TABLE bus_type (
  bus_type_id    NUMBER(4)    DEFAULT seq_bus_type.NEXTVAL,
  type_name      VARCHAR2(20) CONSTRAINT nn_bus_type_type_name NOT NULL,
  capacity       NUMBER(3)    CONSTRAINT nn_bus_type_capacity NOT NULL,
  CONSTRAINT pk_bus_type PRIMARY KEY (bus_type_id) USING INDEX TABLESPACE busseat_idx
) TABLESPACE busseat_data;

CREATE TABLE payment_channel (
  channel_id     NUMBER(4)    DEFAULT seq_payment_channel.NEXTVAL,
  channel_name   VARCHAR2(20) CONSTRAINT nn_payment_channel_channel_name NOT NULL,
  CONSTRAINT pk_payment_channel PRIMARY KEY (channel_id) USING INDEX TABLESPACE busseat_idx
) TABLESPACE busseat_data;

CREATE TABLE bus_card (
  card_id        NUMBER(8)    DEFAULT seq_bus_card.NEXTVAL,
  card_number    VARCHAR2(12) CONSTRAINT nn_bus_card_card_number NOT NULL,
  age_group      VARCHAR2(5)  CONSTRAINT nn_bus_card_age_group NOT NULL,
  balance_rwf    NUMBER(8)    DEFAULT 0
                              CONSTRAINT nn_bus_card_balance_rwf NOT NULL,
  card_status    VARCHAR2(10) DEFAULT 'ACTIVE'
                              CONSTRAINT nn_bus_card_card_status NOT NULL,
  CONSTRAINT pk_bus_card PRIMARY KEY (card_id) USING INDEX TABLESPACE busseat_idx
) TABLESPACE busseat_data;

-- ---------------------------------------------------------------------
-- 3) Tables that depend on the parents above
-- ---------------------------------------------------------------------
CREATE TABLE stop (
  stop_id        NUMBER(6)    DEFAULT seq_stop.NEXTVAL,
  stop_name      VARCHAR2(60) CONSTRAINT nn_stop_stop_name NOT NULL,
  district_id    NUMBER(4)    CONSTRAINT nn_stop_district_id NOT NULL,
  CONSTRAINT pk_stop PRIMARY KEY (stop_id) USING INDEX TABLESPACE busseat_idx
) TABLESPACE busseat_data;

CREATE TABLE agent_center (
  center_id      NUMBER(4)    DEFAULT seq_agent_center.NEXTVAL,
  center_name    VARCHAR2(60) CONSTRAINT nn_agent_center_center_name NOT NULL,
  district_id    NUMBER(4)    CONSTRAINT nn_agent_center_district_id NOT NULL,
  CONSTRAINT pk_agent_center PRIMARY KEY (center_id) USING INDEX TABLESPACE busseat_idx
) TABLESPACE busseat_data;

CREATE TABLE route (
  route_id       NUMBER(6)    DEFAULT seq_route.NEXTVAL,
  route_no       VARCHAR2(10) CONSTRAINT nn_route_route_no NOT NULL,
  from_stop_id   NUMBER(6)    CONSTRAINT nn_route_from_stop_id NOT NULL,
  to_stop_id     NUMBER(6)    CONSTRAINT nn_route_to_stop_id NOT NULL,
  distance_km    NUMBER(5,1)  CONSTRAINT nn_route_distance_km NOT NULL,
  fare_rwf       NUMBER(6)    CONSTRAINT nn_route_fare_rwf NOT NULL,
  CONSTRAINT pk_route PRIMARY KEY (route_id) USING INDEX TABLESPACE busseat_idx
) TABLESPACE busseat_data;

CREATE TABLE bus (
  bus_id         NUMBER(6)    DEFAULT seq_bus.NEXTVAL,
  plate_no       VARCHAR2(12) CONSTRAINT nn_bus_plate_no NOT NULL,
  bus_type_id    NUMBER(4)    CONSTRAINT nn_bus_bus_type_id NOT NULL,
  operator_id    NUMBER(4)    CONSTRAINT nn_bus_operator_id NOT NULL,
  CONSTRAINT pk_bus PRIMARY KEY (bus_id) USING INDEX TABLESPACE busseat_idx
) TABLESPACE busseat_data;

CREATE TABLE driver (
  driver_id      NUMBER(6)    DEFAULT seq_driver.NEXTVAL,
  driver_code    VARCHAR2(10) CONSTRAINT nn_driver_driver_code NOT NULL,
  full_name      VARCHAR2(80) CONSTRAINT nn_driver_full_name NOT NULL,
  operator_id    NUMBER(4)    CONSTRAINT nn_driver_operator_id NOT NULL,
  CONSTRAINT pk_driver PRIMARY KEY (driver_id) USING INDEX TABLESPACE busseat_idx
) TABLESPACE busseat_data;

-- driver_id may be NULL: ON DELETE SET NULL (see 02_constraints.sql)
CREATE TABLE trip (
  trip_id        NUMBER(10)   DEFAULT seq_trip.NEXTVAL,
  source_trip_no NUMBER(10),
  route_id       NUMBER(6)    CONSTRAINT nn_trip_route_id NOT NULL,
  bus_id         NUMBER(6)    CONSTRAINT nn_trip_bus_id NOT NULL,
  driver_id      NUMBER(6),
  departure_at   DATE         CONSTRAINT nn_trip_departure_at NOT NULL,
  CONSTRAINT pk_trip PRIMARY KEY (trip_id) USING INDEX TABLESPACE busseat_idx
) TABLESPACE busseat_data;

-- ---------------------------------------------------------------------
-- 4) Junction and transaction tables
-- ---------------------------------------------------------------------
-- card_id may be NULL: a MoMo QR boarding has no card
CREATE TABLE tap (
  tap_id         NUMBER(12)   DEFAULT seq_tap.NEXTVAL,
  trip_id        NUMBER(10)   CONSTRAINT nn_tap_trip_id NOT NULL,
  card_id        NUMBER(8),
  tap_at         DATE         DEFAULT SYSDATE
                              CONSTRAINT nn_tap_tap_at NOT NULL,
  fare_paid_rwf  NUMBER(6)    CONSTRAINT nn_tap_fare_paid_rwf NOT NULL,
  payment_mode   VARCHAR2(10) CONSTRAINT nn_tap_payment_mode NOT NULL,
  CONSTRAINT pk_tap PRIMARY KEY (tap_id) USING INDEX TABLESPACE busseat_idx
) TABLESPACE busseat_data;

CREATE TABLE card_topup (
  topup_id       NUMBER(10)   DEFAULT seq_card_topup.NEXTVAL,
  card_id        NUMBER(8)    CONSTRAINT nn_card_topup_card_id NOT NULL,
  center_id      NUMBER(4)    CONSTRAINT nn_card_topup_center_id NOT NULL,
  channel_id     NUMBER(4)    CONSTRAINT nn_card_topup_channel_id NOT NULL,
  amount_rwf     NUMBER(7)    CONSTRAINT nn_card_topup_amount_rwf NOT NULL,
  topup_at       DATE         DEFAULT SYSDATE
                              CONSTRAINT nn_card_topup_topup_at NOT NULL,
  CONSTRAINT pk_card_topup PRIMARY KEY (topup_id) USING INDEX TABLESPACE busseat_idx
) TABLESPACE busseat_data;

CREATE TABLE card_sale (
  sale_id        NUMBER(8)    DEFAULT seq_card_sale.NEXTVAL,
  card_id        NUMBER(8)    CONSTRAINT nn_card_sale_card_id NOT NULL,
  center_id      NUMBER(4)    CONSTRAINT nn_card_sale_center_id NOT NULL,
  sold_at        DATE         DEFAULT SYSDATE
                              CONSTRAINT nn_card_sale_sold_at NOT NULL,
  price_rwf      NUMBER(5)    DEFAULT 500
                              CONSTRAINT nn_card_sale_price_rwf NOT NULL,
  CONSTRAINT pk_card_sale PRIMARY KEY (sale_id) USING INDEX TABLESPACE busseat_idx
) TABLESPACE busseat_data;

-- ---------------------------------------------------------------------
-- 5) Check: 14 tables, all in BUSSEAT_DATA
-- ---------------------------------------------------------------------
COLUMN table_name      FORMAT A20
COLUMN tablespace_name FORMAT A15
SELECT table_name, tablespace_name
FROM   user_tables
ORDER  BY table_name;

SELECT COUNT(*) AS tables_created FROM user_tables;

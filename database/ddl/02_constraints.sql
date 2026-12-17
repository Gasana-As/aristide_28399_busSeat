/* =====================================================================
   Student : DUSHIMIMANA GASANA Aristide      ID : 28399     Group : B
   Project : BusSeat - Kigali Bus Card and Boarding System
   PDB     : b_28399_aristide_busseat_db
   File    : database/ddl/02_constraints.sql   (Phase IV - Tasks 3 and 4)
   Run as  : aristide_admin, after 01_create_tables.sql
   Purpose : Add the UNIQUE, CHECK and FOREIGN KEY constraints of the data
             dictionary. All are named, ENABLED and VALIDATED (Oracle's
             default when they are added). The script ends by listing the
             status of every constraint.

   Delete rules (Task 4):
     fk_tap_trip      ON DELETE CASCADE  - a boarding means nothing
                                           without its trip
     fk_trip_driver   ON DELETE SET NULL - trip history stays when a
                                           driver record is removed
     all others       NO ACTION          - history and money records must
                                           never disappear
   ===================================================================== */

SET ECHO ON

-- ------------------------------ DISTRICT -----------------------------
ALTER TABLE district ADD CONSTRAINT uq_district_district_name
  UNIQUE (district_name) USING INDEX TABLESPACE busseat_idx;

-- ------------------------------ OPERATOR -----------------------------
ALTER TABLE operator ADD CONSTRAINT uq_operator_operator_name
  UNIQUE (operator_name) USING INDEX TABLESPACE busseat_idx;

-- ------------------------------ BUS_TYPE -----------------------------
ALTER TABLE bus_type ADD CONSTRAINT uq_bus_type_type_name
  UNIQUE (type_name) USING INDEX TABLESPACE busseat_idx;
ALTER TABLE bus_type ADD CONSTRAINT ck_bus_type_capacity
  CHECK (capacity BETWEEN 1 AND 100);

-- --------------------------- PAYMENT_CHANNEL -------------------------
ALTER TABLE payment_channel ADD CONSTRAINT uq_payment_channel_channel_name
  UNIQUE (channel_name) USING INDEX TABLESPACE busseat_idx;

-- ------------------------------ BUS_CARD -----------------------------
ALTER TABLE bus_card ADD CONSTRAINT uq_bus_card_card_number
  UNIQUE (card_number) USING INDEX TABLESPACE busseat_idx;
-- card number = TG followed by 10 digits, e.g. TG1479208041
ALTER TABLE bus_card ADD CONSTRAINT ck_bus_card_card_number
  CHECK (REGEXP_LIKE(card_number, '^TG[0-9]{10}$'));
ALTER TABLE bus_card ADD CONSTRAINT ck_bus_card_age_group
  CHECK (age_group IN ('18-24', '25-34', '35-44', '45-59', '60+'));
ALTER TABLE bus_card ADD CONSTRAINT ck_bus_card_balance_rwf
  CHECK (balance_rwf >= 0);
ALTER TABLE bus_card ADD CONSTRAINT ck_bus_card_card_status
  CHECK (card_status IN ('ACTIVE', 'BLOCKED', 'LOST'));

-- -------------------------------- STOP -------------------------------
ALTER TABLE stop ADD CONSTRAINT uq_stop_stop_name
  UNIQUE (stop_name) USING INDEX TABLESPACE busseat_idx;
-- no spaces at the start or end (stops "downtown " duplicates)
ALTER TABLE stop ADD CONSTRAINT ck_stop_stop_name
  CHECK (stop_name = TRIM(stop_name));
ALTER TABLE stop ADD CONSTRAINT fk_stop_district
  FOREIGN KEY (district_id) REFERENCES district (district_id);

-- ---------------------------- AGENT_CENTER ---------------------------
ALTER TABLE agent_center ADD CONSTRAINT uq_agent_center_center_name
  UNIQUE (center_name) USING INDEX TABLESPACE busseat_idx;
ALTER TABLE agent_center ADD CONSTRAINT fk_agent_center_district
  FOREIGN KEY (district_id) REFERENCES district (district_id);

-- ------------------------------- ROUTE -------------------------------
ALTER TABLE route ADD CONSTRAINT uq_route_route_no
  UNIQUE (route_no) USING INDEX TABLESPACE busseat_idx;
ALTER TABLE route ADD CONSTRAINT ck_route_stops_differ
  CHECK (from_stop_id <> to_stop_id);
ALTER TABLE route ADD CONSTRAINT ck_route_distance_km
  CHECK (distance_km > 0);
ALTER TABLE route ADD CONSTRAINT ck_route_fare_rwf
  CHECK (fare_rwf > 0);
ALTER TABLE route ADD CONSTRAINT fk_route_stop_from
  FOREIGN KEY (from_stop_id) REFERENCES stop (stop_id);
ALTER TABLE route ADD CONSTRAINT fk_route_stop_to
  FOREIGN KEY (to_stop_id) REFERENCES stop (stop_id);

-- -------------------------------- BUS --------------------------------
ALTER TABLE bus ADD CONSTRAINT uq_bus_plate_no
  UNIQUE (plate_no) USING INDEX TABLESPACE busseat_idx;
-- Rwandan plate format, e.g. RAC 175 R
ALTER TABLE bus ADD CONSTRAINT ck_bus_plate_no
  CHECK (REGEXP_LIKE(plate_no, '^RA[A-Z] [0-9]{3} [A-Z]$'));
ALTER TABLE bus ADD CONSTRAINT fk_bus_bus_type
  FOREIGN KEY (bus_type_id) REFERENCES bus_type (bus_type_id);
ALTER TABLE bus ADD CONSTRAINT fk_bus_operator
  FOREIGN KEY (operator_id) REFERENCES operator (operator_id);

-- ------------------------------- DRIVER ------------------------------
ALTER TABLE driver ADD CONSTRAINT uq_driver_driver_code
  UNIQUE (driver_code) USING INDEX TABLESPACE busseat_idx;
ALTER TABLE driver ADD CONSTRAINT fk_driver_operator
  FOREIGN KEY (operator_id) REFERENCES operator (operator_id);

-- -------------------------------- TRIP -------------------------------
ALTER TABLE trip ADD CONSTRAINT uq_trip_source_trip_no
  UNIQUE (source_trip_no) USING INDEX TABLESPACE busseat_idx;
ALTER TABLE trip ADD CONSTRAINT fk_trip_route
  FOREIGN KEY (route_id) REFERENCES route (route_id);
ALTER TABLE trip ADD CONSTRAINT fk_trip_bus
  FOREIGN KEY (bus_id) REFERENCES bus (bus_id);
ALTER TABLE trip ADD CONSTRAINT fk_trip_driver
  FOREIGN KEY (driver_id) REFERENCES driver (driver_id) ON DELETE SET NULL;

-- -------------------------------- TAP --------------------------------
ALTER TABLE tap ADD CONSTRAINT ck_tap_fare_paid_rwf
  CHECK (fare_paid_rwf > 0);
ALTER TABLE tap ADD CONSTRAINT ck_tap_payment_mode
  CHECK (payment_mode IN ('BUS_CARD', 'MOMO_QR'));
-- a card boarding must name the card; a MoMo QR boarding has none
ALTER TABLE tap ADD CONSTRAINT ck_tap_card_matches_mode
  CHECK (   (payment_mode = 'BUS_CARD' AND card_id IS NOT NULL)
         OR (payment_mode = 'MOMO_QR'  AND card_id IS NULL));
ALTER TABLE tap ADD CONSTRAINT fk_tap_trip
  FOREIGN KEY (trip_id) REFERENCES trip (trip_id) ON DELETE CASCADE;
ALTER TABLE tap ADD CONSTRAINT fk_tap_bus_card
  FOREIGN KEY (card_id) REFERENCES bus_card (card_id);

-- ----------------------------- CARD_TOPUP ----------------------------
ALTER TABLE card_topup ADD CONSTRAINT ck_card_topup_amount_rwf
  CHECK (amount_rwf BETWEEN 100 AND 100000);
ALTER TABLE card_topup ADD CONSTRAINT fk_card_topup_bus_card
  FOREIGN KEY (card_id) REFERENCES bus_card (card_id);
ALTER TABLE card_topup ADD CONSTRAINT fk_card_topup_agent_center
  FOREIGN KEY (center_id) REFERENCES agent_center (center_id);
ALTER TABLE card_topup ADD CONSTRAINT fk_card_topup_payment_channel
  FOREIGN KEY (channel_id) REFERENCES payment_channel (channel_id);

-- ------------------------------ CARD_SALE ----------------------------
-- a card is sold only once
ALTER TABLE card_sale ADD CONSTRAINT uq_card_sale_card_id
  UNIQUE (card_id) USING INDEX TABLESPACE busseat_idx;
ALTER TABLE card_sale ADD CONSTRAINT ck_card_sale_price_rwf
  CHECK (price_rwf >= 0);
ALTER TABLE card_sale ADD CONSTRAINT fk_card_sale_bus_card
  FOREIGN KEY (card_id) REFERENCES bus_card (card_id);
ALTER TABLE card_sale ADD CONSTRAINT fk_card_sale_agent_center
  FOREIGN KEY (center_id) REFERENCES agent_center (center_id);

-- ---------------------------------------------------------------------
-- Status of every constraint. Expected: all ENABLED / VALIDATED.
-- ---------------------------------------------------------------------
SET LINESIZE 200
SET PAGESIZE 200
COLUMN table_name      FORMAT A16
COLUMN constraint_name FORMAT A34
COLUMN type            FORMAT A11
COLUMN delete_rule     FORMAT A10
SELECT table_name,
       constraint_name,
       DECODE(constraint_type, 'P', 'PRIMARY KEY', 'R', 'FOREIGN KEY',
              'U', 'UNIQUE',
              'C', CASE WHEN constraint_name LIKE 'NN%'
                        THEN 'NOT NULL' ELSE 'CHECK' END) AS type,
       status,
       validated,
       delete_rule
FROM   user_constraints
ORDER  BY table_name, constraint_type, constraint_name;

-- Totals by type
SELECT DECODE(constraint_type, 'P', 'PRIMARY KEY', 'R', 'FOREIGN KEY',
              'U', 'UNIQUE', 'C', 'CHECK / NOT NULL') AS type,
       COUNT(*) AS how_many
FROM   user_constraints
GROUP  BY constraint_type
ORDER  BY 1;

-- Any system-named constraint left? Expected: no rows selected
SELECT table_name, constraint_name
FROM   user_constraints
WHERE  constraint_name LIKE 'SYS\_C%' ESCAPE '\';

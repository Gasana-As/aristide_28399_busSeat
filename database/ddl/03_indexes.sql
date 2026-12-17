/* =====================================================================
   Student : DUSHIMIMANA GASANA Aristide      ID : 28399     Group : B
   Project : BusSeat - Kigali Bus Card and Boarding System
   PDB     : b_28399_aristide_busseat_db
   File    : database/ddl/03_indexes.sql                  (Phase IV - Task 5)
   Run as  : aristide_admin, AFTER the data is loaded, so the execution
             plans use real numbers of rows.
   Purpose : 1) index every foreign key that no other index covers
             2) a composite and a function-based index for real searches
             3) compare one execution plan before and after an index
             All indexes go to the BUSSEAT_IDX tablespace.

   Foreign keys already covered by a UNIQUE index (no extra index):
     card_sale.card_id -> uq_card_sale_card_id
   ===================================================================== */

SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100
SPOOL C:\Users\HP\Documents\aristide_28399_busSeat\screenshots\phase4_indexes_output.txt

-- Fresh statistics so the optimizer knows the real row counts
EXEC DBMS_STATS.GATHER_SCHEMA_STATS(USER);

-- ---------------------------------------------------------------------
-- 1) Plan BEFORE: "which trips left on 5 November 2026?"
--    TRUNC(departure_at) hides the column, so no normal index can help.
-- ---------------------------------------------------------------------
EXPLAIN PLAN SET STATEMENT_ID = 'BEFORE_IDX' FOR
  SELECT trip_id, route_id, departure_at
  FROM   trip
  WHERE  TRUNC(departure_at) = DATE '2026-11-05';

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY(NULL, 'BEFORE_IDX', 'BASIC +ROWS +COST'));
-- Expected: TABLE ACCESS FULL on TRIP (all 2,075 rows read)

-- ---------------------------------------------------------------------
-- 2) Foreign-key indexes (fast joins, and no full-table lock when a
--    parent row is deleted or its key changes)
-- ---------------------------------------------------------------------
CREATE INDEX idx_stop_district_id          ON stop (district_id)         TABLESPACE busseat_idx;
CREATE INDEX idx_agent_center_district_id  ON agent_center (district_id) TABLESPACE busseat_idx;
CREATE INDEX idx_route_from_stop_id        ON route (from_stop_id)       TABLESPACE busseat_idx;
CREATE INDEX idx_route_to_stop_id          ON route (to_stop_id)         TABLESPACE busseat_idx;
CREATE INDEX idx_bus_bus_type_id           ON bus (bus_type_id)          TABLESPACE busseat_idx;
CREATE INDEX idx_bus_operator_id           ON bus (operator_id)          TABLESPACE busseat_idx;
CREATE INDEX idx_driver_operator_id        ON driver (operator_id)       TABLESPACE busseat_idx;
CREATE INDEX idx_trip_bus_id               ON trip (bus_id)              TABLESPACE busseat_idx;
CREATE INDEX idx_trip_driver_id            ON trip (driver_id)           TABLESPACE busseat_idx;
CREATE INDEX idx_tap_trip_id               ON tap (trip_id)              TABLESPACE busseat_idx;
CREATE INDEX idx_tap_card_id               ON tap (card_id)              TABLESPACE busseat_idx;
CREATE INDEX idx_card_topup_center_id      ON card_topup (center_id)     TABLESPACE busseat_idx;
CREATE INDEX idx_card_topup_channel_id     ON card_topup (channel_id)    TABLESPACE busseat_idx;
CREATE INDEX idx_card_sale_center_id       ON card_sale (center_id)      TABLESPACE busseat_idx;

-- COMPOSITE: "trips of route X between two dates" (reports, risk)
-- It also covers the foreign key trip.route_id (route_id is first).
CREATE INDEX idx_trip_route_departure
  ON trip (route_id, departure_at) TABLESPACE busseat_idx;

-- COMPOSITE: "top-up history of one card, newest first"
-- It also covers the foreign key card_topup.card_id.
CREATE INDEX idx_card_topup_card_time
  ON card_topup (card_id, topup_at) TABLESPACE busseat_idx;

-- FUNCTION-BASED: search trips by calendar day
CREATE INDEX idx_trip_departure_day
  ON trip (TRUNC(departure_at)) TABLESPACE busseat_idx;

EXEC DBMS_STATS.GATHER_TABLE_STATS(USER, 'TRIP', cascade => TRUE);

-- ---------------------------------------------------------------------
-- 3) Plan AFTER (same query)
-- ---------------------------------------------------------------------
EXPLAIN PLAN SET STATEMENT_ID = 'AFTER_IDX' FOR
  SELECT trip_id, route_id, departure_at
  FROM   trip
  WHERE  TRUNC(departure_at) = DATE '2026-11-05';

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY(NULL, 'AFTER_IDX', 'BASIC +ROWS +COST'));
-- Expected: INDEX RANGE SCAN on IDX_TRIP_DEPARTURE_DAY, lower cost

-- ---------------------------------------------------------------------
-- 4) All my indexes and their tablespace (expect BUSSEAT_IDX)
-- ---------------------------------------------------------------------
COLUMN index_name      FORMAT A32
COLUMN table_name      FORMAT A16
COLUMN index_type      FORMAT A22
COLUMN tablespace_name FORMAT A12
SELECT index_name, table_name, index_type, uniqueness, tablespace_name
FROM   user_indexes
WHERE  table_name NOT LIKE 'STG%'
ORDER  BY table_name, index_name;

SPOOL OFF

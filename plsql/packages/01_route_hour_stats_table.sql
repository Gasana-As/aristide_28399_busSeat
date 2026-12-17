/* =====================================================================
   Student : DUSHIMIMANA GASANA Aristide      ID : 28399     Group : B
   Project : BusSeat - Kigali Bus Card and Boarding System
   PDB     : b_28399_aristide_busseat_db
   File    : plsql/packages/01_route_hour_stats_table.sql   (Phase V)
   Purpose : Table filled by pkg_busseat_analytics.pr_refresh_stats:
             one row per route and departure hour, with the
             low-occupancy RISK SCORE (the project's innovation).
   ===================================================================== */
DROP TABLE IF EXISTS route_hour_stats PURGE;
DROP SEQUENCE IF EXISTS seq_route_hour_stat;

CREATE SEQUENCE seq_route_hour_stat START WITH 1 INCREMENT BY 1 NOCACHE;

CREATE TABLE route_hour_stats (
  stat_id           NUMBER(10)   DEFAULT seq_route_hour_stat.NEXTVAL
                                 CONSTRAINT pk_route_hour_stats PRIMARY KEY,
  route_id          NUMBER(10)   CONSTRAINT nn_rhs_route NOT NULL
                                 CONSTRAINT fk_rhs_route REFERENCES route (route_id),
  hour_of_day       NUMBER(2)    CONSTRAINT nn_rhs_hour NOT NULL
                                 CONSTRAINT ck_rhs_hour CHECK (hour_of_day BETWEEN 0 AND 23),
  trips             NUMBER(6)    CONSTRAINT nn_rhs_trips NOT NULL,
  passengers        NUMBER(8)    CONSTRAINT nn_rhs_passengers NOT NULL,
  avg_occupancy_pct NUMBER(5,2)  CONSTRAINT nn_rhs_occ NOT NULL,
  risk_score        NUMBER(5,1)  CONSTRAINT ck_rhs_risk CHECK (risk_score BETWEEN 0 AND 100),
  risk_level        VARCHAR2(6)  CONSTRAINT ck_rhs_level CHECK (risk_level IN ('LOW','MEDIUM','HIGH')),
  computed_at       DATE         DEFAULT SYSDATE CONSTRAINT nn_rhs_computed NOT NULL,
  CONSTRAINT uq_rhs_route_hour UNIQUE (route_id, hour_of_day)
) TABLESPACE busseat_data;

COMMENT ON TABLE route_hour_stats IS
  'Route x departure hour summary and low-occupancy risk (Phase V package)';

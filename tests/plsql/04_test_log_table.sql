/* =====================================================================
   Student : DUSHIMIMANA GASANA Aristide      ID : 28399     Group : B
   Project : BusSeat - Kigali Bus Card and Boarding System
   PDB     : b_28399_aristide_busseat_db
   File    : tests/plsql/04_test_log_table.sql             (Phase V)
   Purpose : Every test result is saved here (proof for the examiner).
   ===================================================================== */
DROP TABLE IF EXISTS plsql_test_log PURGE;
DROP SEQUENCE IF EXISTS seq_plsql_test_log;

CREATE SEQUENCE seq_plsql_test_log START WITH 1 INCREMENT BY 1 NOCACHE;

CREATE TABLE plsql_test_log (
  log_id     NUMBER(10)     DEFAULT seq_plsql_test_log.NEXTVAL
                            CONSTRAINT pk_plsql_test_log PRIMARY KEY,
  run_no     NUMBER(5)      CONSTRAINT nn_ptl_run NOT NULL,
  test_code  VARCHAR2(5)    CONSTRAINT nn_ptl_code NOT NULL,
  category   VARCHAR2(7)    CONSTRAINT ck_ptl_category
                            CHECK (category IN ('NORMAL','EDGE','INVALID')),
  test_name  VARCHAR2(80)   CONSTRAINT nn_ptl_name NOT NULL,
  expected   VARCHAR2(60),
  actual     VARCHAR2(60),
  result     VARCHAR2(4)    CONSTRAINT ck_ptl_result CHECK (result IN ('PASS','FAIL')),
  run_at     DATE           DEFAULT SYSDATE CONSTRAINT nn_ptl_run_at NOT NULL
) TABLESPACE busseat_data;

COMMENT ON TABLE plsql_test_log IS 'Phase V test results: normal, edge and invalid cases';

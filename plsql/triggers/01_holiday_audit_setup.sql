/* =====================================================================
   Student : DUSHIMIMANA GASANA Aristide      ID : 28399     Group : B
   Project : BusSeat - Kigali Bus Card and Boarding System
   PDB     : b_28399_aristide_busseat_db
   File    : plsql/triggers/01_holiday_audit_setup.sql     (Phase VI)
   Purpose : Base for the business rule
     "Staff may NOT change the network data (routes, buses, drivers)
      on WEEKDAYS (Mon-Fri) or on PUBLIC HOLIDAYS. Changes are made
      at the weekend, when no office work depends on them."
     Passenger operations (tap, top-up, card sale) stay open every day:
     buses run seven days a week.
   Creates :
     public_holiday  - Rwanda public holidays (upcoming months)
     audit_log       - every attempted change, ALLOWED or DENIED
     fn_dml_allowed  - says if a change is allowed at a given moment
     pr_log_audit    - AUTONOMOUS TRANSACTION: the audit row is kept
                       even when the change itself is rolled back
   ===================================================================== */
DROP TABLE IF EXISTS audit_log PURGE;
DROP TABLE IF EXISTS public_holiday PURGE;
DROP SEQUENCE IF EXISTS seq_audit_log;

------------------------------------------------------------ holidays
CREATE TABLE public_holiday (
  holiday_date DATE          CONSTRAINT pk_public_holiday PRIMARY KEY,
  holiday_name VARCHAR2(60)  CONSTRAINT nn_holiday_name NOT NULL,
  CONSTRAINT ck_holiday_no_time CHECK (holiday_date = TRUNC(holiday_date))
) TABLESPACE busseat_data;

INSERT INTO public_holiday VALUES (DATE '2026-12-25', 'Christmas Day');
INSERT INTO public_holiday VALUES (DATE '2026-12-26', 'Boxing Day');
INSERT INTO public_holiday VALUES (DATE '2027-01-01', 'New Year''s Day');
INSERT INTO public_holiday VALUES (DATE '2027-01-02', 'Day after New Year');
INSERT INTO public_holiday VALUES (DATE '2027-02-01', 'National Heroes'' Day');
COMMIT;

------------------------------------------------------------ audit log
CREATE SEQUENCE seq_audit_log START WITH 1 INCREMENT BY 1 NOCACHE;

CREATE TABLE audit_log (
  audit_id    NUMBER(10)     DEFAULT seq_audit_log.NEXTVAL
                             CONSTRAINT pk_audit_log PRIMARY KEY,
  table_name  VARCHAR2(30)   CONSTRAINT nn_audit_table NOT NULL,
  operation   VARCHAR2(6)    CONSTRAINT ck_audit_operation
                             CHECK (operation IN ('INSERT','UPDATE','DELETE')),
  row_key     VARCHAR2(60),
  db_user     VARCHAR2(128)  DEFAULT USER    CONSTRAINT nn_audit_user NOT NULL,
  action_at   DATE           DEFAULT SYSDATE CONSTRAINT nn_audit_at NOT NULL,
  status      VARCHAR2(7)    CONSTRAINT ck_audit_status
                             CHECK (status IN ('ALLOWED','DENIED')),
  reason      VARCHAR2(100)
) TABLESPACE busseat_data;

COMMENT ON TABLE audit_log IS 'Every attempted change on route, bus, driver (Phase VI triggers)';

------------------------------------------------------------ the rule
CREATE OR REPLACE FUNCTION fn_dml_allowed (
  p_when IN DATE DEFAULT SYSDATE
) RETURN VARCHAR2
IS
  l_name public_holiday.holiday_name%TYPE;
  l_day  VARCHAR2(3) := TO_CHAR(p_when, 'DY', 'NLS_DATE_LANGUAGE=ENGLISH');
BEGIN
  -- a holiday blocks even when it falls at the weekend
  BEGIN
    SELECT holiday_name INTO l_name
    FROM   public_holiday
    WHERE  holiday_date = TRUNC(p_when);
    RETURN 'DENIED - HOLIDAY ' || l_name;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN NULL;
  END;

  IF l_day IN ('SAT', 'SUN') THEN
    RETURN 'ALLOWED';
  END IF;
  RETURN 'DENIED - WEEKDAY ' || l_day;
END fn_dml_allowed;
/
SHOW ERRORS

------------------------------------------------------------ audit writer
CREATE OR REPLACE PROCEDURE pr_log_audit (
  p_table   IN audit_log.table_name%TYPE,
  p_op      IN audit_log.operation%TYPE,
  p_key     IN audit_log.row_key%TYPE,
  p_status  IN audit_log.status%TYPE,
  p_reason  IN audit_log.reason%TYPE
)
IS
  PRAGMA AUTONOMOUS_TRANSACTION;   -- own transaction: commits alone
BEGIN
  INSERT INTO audit_log (table_name, operation, row_key, status, reason)
  VALUES (p_table, p_op, p_key, p_status, SUBSTR(p_reason, 1, 100));
  COMMIT;
END pr_log_audit;
/
SHOW ERRORS

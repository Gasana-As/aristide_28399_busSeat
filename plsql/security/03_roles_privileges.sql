/* =====================================================================
   Student : DUSHIMIMANA GASANA Aristide      ID : 28399     Group : B
   Project : BusSeat - Kigali Bus Card and Boarding System
   PDB     : b_28399_aristide_busseat_db
   File    : plsql/security/03_roles_privileges.sql        (Phase VI)
   Run as  : aristide_admin (has DBA from Phase III)
   Purpose : LEAST PRIVILEGE - each person gets only what the job needs.
     busseat_clerk   (agent-centre clerk)
        may  : sell cards, top up cards, read a card balance
        may NOT: read or change any table directly
               -> a clerk cannot type "UPDATE bus_card SET balance..."
     busseat_analyst (planning office)
        may  : read the report views, the risk stats, run the
               analytics package
        may NOT: change data, call the money procedures
   Lab users (lab passwords, as allowed by the course rule):
     clerk_28399   / clerk
     analyst_28399 / analyst
   ===================================================================== */
SET SERVEROUTPUT ON

-- drop old copies so the script can be run again
BEGIN
  FOR x IN (SELECT 'DROP USER ' || username || ' CASCADE' AS cmd
            FROM   dba_users WHERE username IN ('CLERK_28399','ANALYST_28399')
            UNION ALL
            SELECT 'DROP ROLE ' || role
            FROM   dba_roles WHERE role IN ('BUSSEAT_CLERK','BUSSEAT_ANALYST'))
  LOOP
    EXECUTE IMMEDIATE x.cmd;
  END LOOP;
END;
/

------------------------------------------------------------ roles
CREATE ROLE busseat_clerk;
CREATE ROLE busseat_analyst;

GRANT CREATE SESSION TO busseat_clerk;
GRANT CREATE SESSION TO busseat_analyst;

-- clerk: only the procedures (they run with the OWNER's rights,
-- so the clerk never needs a privilege on the tables themselves)
GRANT EXECUTE ON pr_sell_card    TO busseat_clerk;
GRANT EXECUTE ON pr_top_up_card  TO busseat_clerk;
GRANT EXECUTE ON fn_card_balance TO busseat_clerk;
GRANT EXECUTE ON fn_can_board    TO busseat_clerk;

-- analyst: read-only reports + the analytics package
GRANT SELECT  ON vw_daily_route_sales  TO busseat_analyst;
GRANT SELECT  ON vw_trip_occupancy     TO busseat_analyst;
GRANT SELECT  ON vw_route_list         TO busseat_analyst;
GRANT SELECT  ON route_hour_stats      TO busseat_analyst;
GRANT EXECUTE ON pkg_busseat_analytics TO busseat_analyst;

------------------------------------------------------------ users
CREATE USER clerk_28399   IDENTIFIED BY clerk
  DEFAULT TABLESPACE busseat_data QUOTA 0 ON busseat_data;
CREATE USER analyst_28399 IDENTIFIED BY analyst
  DEFAULT TABLESPACE busseat_data QUOTA 0 ON busseat_data;

GRANT busseat_clerk   TO clerk_28399;
GRANT busseat_analyst TO analyst_28399;

------------------------------------------------------------ what was given
COLUMN grantee    FORMAT A16
COLUMN privilege  FORMAT A9
COLUMN table_name FORMAT A24
PROMPT ===== Privileges given by aristide_admin
SELECT grantee, privilege, table_name
FROM   user_tab_privs_made
WHERE  grantee IN ('BUSSEAT_CLERK','BUSSEAT_ANALYST')
ORDER  BY grantee, table_name;

COLUMN username     FORMAT A15
COLUMN granted_role FORMAT A16
PROMPT ===== Which user has which role
SELECT grantee AS username, granted_role
FROM   dba_role_privs
WHERE  grantee IN ('CLERK_28399','ANALYST_28399');

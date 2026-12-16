/* =====================================================================
   Student : DUSHIMIMANA GASANA Aristide      ID : 28399     Group : B
   Project : BusSeat - Intercity Bus Ride Occupancy & Ticketing System
   PDB     : b_28399_aristide_busseat_db
   File    : database/setup/02_create_user.sql   (Phase III - Tasks 2 and 5)
   Run as  : SYS AS SYSDBA (from the root, the script switches container)
   Purpose : Give the PDB admin user the DBA role and configure the
             EM Express HTTPS port for this PDB.
   Note    : aristide_admin was created by the ADMIN USER clause in 01.
             Oracle gives that user only the PDB_DBA role, so here we add
             the DBA role required by the exam.
   ===================================================================== */

SET ECHO ON
SET SERVEROUTPUT ON

ALTER SESSION SET CONTAINER = b_28399_aristide_busseat_db;
SHOW CON_NAME

-- Task 2: privileges for the admin user
GRANT DBA TO aristide_admin;
GRANT CREATE SESSION TO aristide_admin;
-- Needed later (Phase VI) to read the trace file name
GRANT SELECT ON v_$diag_info TO aristide_admin;

-- Check the user and its roles
COLUMN username FORMAT A20
COLUMN granted_role FORMAT A20
SELECT username, account_status, created
FROM   dba_users
WHERE  username = 'ARISTIDE_ADMIN';

SELECT grantee, granted_role
FROM   dba_role_privs
WHERE  grantee = 'ARISTIDE_ADMIN'
ORDER  BY granted_role;

-- Task 5: monitoring tool.
-- My laptop runs Oracle AI Database 26ai Free. Oracle removed EM Express
-- from 23ai onward, so port 5599 cannot be used for it. The same checks
-- (PDB status, tablespaces, users) are done in SQL Developer instead:
--   View > DBA > add the connection > Container Database / Storage.
-- (Port 55xx from the exam: 55 + last two digits of 28399 = 5599.)

-- Test the connection as the new user (screenshot this):
CONNECT aristide_admin/"&&admin_password"@localhost:1521/b_28399_aristide_busseat_db
SHOW USER
SHOW CON_NAME

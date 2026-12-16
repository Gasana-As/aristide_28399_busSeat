/* =====================================================================
   Student : DUSHIMIMANA GASANA Aristide      ID : 28399     Group : B
   Project : BusSeat - Intercity Bus Ride Occupancy & Ticketing System
   PDB     : b_28399_aristide_busseat_db
   File    : database/setup/05_verify.sql               (Phase III - Task 6)
   Run as  : aristide_admin connected to the PDB
             CONNECT aristide_admin/aristide@localhost:1521/b_28399_aristide_busseat_db
   Purpose : Prove every Phase III item. The output is spooled to a file
             that goes into screenshots/.
   ===================================================================== */

SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100
HOST mkdir C:\Users\HP\Documents\aristide_28399_busSeat\screenshots
SPOOL C:\Users\HP\Documents\aristide_28399_busSeat\screenshots\phase3_verify_output.txt

-- 0) Who and where am I, and when (the date proves the run is mine)
SELECT SYS_CONTEXT('USERENV','CON_NAME')     AS pdb_name,
       SYS_CONTEXT('USERENV','SESSION_USER') AS username,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_at
FROM   dual;

-- 1) The PDB exists and is open (READ WRITE)
COLUMN name FORMAT A35
SELECT name, open_mode, TO_CHAR(open_time,'YYYY-MM-DD HH24:MI') AS opened
FROM   v$pdbs;

-- 2) Default and temporary tablespace of the admin user
COLUMN default_tablespace   FORMAT A20
COLUMN temporary_tablespace FORMAT A20
SELECT username, default_tablespace, temporary_tablespace
FROM   dba_users
WHERE  username = 'ARISTIDE_ADMIN';

-- Quotas: expect -1 (= UNLIMITED) on BUSSEAT_DATA and BUSSEAT_IDX
SELECT tablespace_name, max_bytes
FROM   dba_ts_quotas
WHERE  username = 'ARISTIDE_ADMIN';

-- 3) Each tablespace: size, autoextend, maximum size
COLUMN tablespace_name FORMAT A15
COLUMN file_name       FORMAT A70
SELECT tablespace_name,
       file_name,
       ROUND(bytes/1024/1024)    AS size_mb,
       autoextensible,
       increment_by * (SELECT TO_NUMBER(value) FROM v$parameter
                       WHERE name = 'db_block_size') / 1024 / 1024 AS next_mb,
       ROUND(maxbytes/1024/1024) AS max_mb
FROM   dba_data_files
WHERE  tablespace_name LIKE 'BUSSEAT%'
UNION ALL
SELECT tablespace_name,
       file_name,
       ROUND(bytes/1024/1024),
       autoextensible,
       increment_by * (SELECT TO_NUMBER(value) FROM v$parameter
                       WHERE name = 'db_block_size') / 1024 / 1024,
       ROUND(maxbytes/1024/1024)
FROM   dba_temp_files
WHERE  tablespace_name LIKE 'BUSSEAT%'
ORDER  BY 1;
-- Expected: DATA 100 MB / YES / 10 / 1024, IDX 50 / YES / 10 / 500,
--           TEMP 50 / YES / 10 / 500

-- 4) Archive log mode of the database (it is a CDB-wide setting)
SELECT name, log_mode FROM v$database;

-- 5) Database version (26ai Free: EM Express no longer exists, see 02)
SELECT banner_full FROM v$version;

SPOOL OFF

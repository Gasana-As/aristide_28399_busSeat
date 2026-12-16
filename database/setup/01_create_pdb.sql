/* =====================================================================
   Student : DUSHIMIMANA GASANA Aristide      ID : 28399     Group : B
   Project : BusSeat - Intercity Bus Ride Occupancy & Ticketing System
   PDB     : b_28399_aristide_busseat_db
   File    : database/setup/01_create_pdb.sql        (Phase III - Task 1)
   Run as  : SYS AS SYSDBA, connected to the root container (CDB$ROOT)
             sqlplus / as sysdba   then   @database/setup/01_create_pdb.sql
   Purpose : Create the pluggable database, open it, and save its state
             so it opens by itself after a restart.
   ===================================================================== */

SET ECHO ON
SET SERVEROUTPUT ON
SET LINESIZE 200
COLUMN name FORMAT A90

-- We must be in the root container to create a PDB.
SHOW CON_NAME

-- Step 1: look at where the seed PDB (PDB$SEED, con_id 2) keeps its files.
--         The new PDB is made by copying these files to a new folder.
SELECT con_id, name FROM v$datafile WHERE con_id = 2;

-- Step 2: set the two folders.
--   seed_dir = the folder you saw in Step 1 (copy it exactly, with the
--              final backslash).
--   pdb_dir  = a NEW folder for this PDB. Create it first in Windows
--              Explorer (or mkdir) so Oracle can write into it.
--   On Linux use forward slashes, e.g. /opt/oracle/oradata/XE/BUSSEAT/
DEFINE seed_dir = 'C:\APP\ORACLE\PRODUCT\21C\ORADATA\XE\PDBSEED\'
DEFINE pdb_dir  = 'C:\APP\ORACLE\PRODUCT\21C\ORADATA\XE\BUSSEAT\'

-- Step 3: create the PDB. The ADMIN USER clause is required by Oracle;
--         it creates aristide_admin inside the new PDB.
--         The password is asked for at run time so it is never stored
--         in GitHub (lab rule: the password is the first name).
CREATE PLUGGABLE DATABASE b_28399_aristide_busseat_db
  ADMIN USER aristide_admin IDENTIFIED BY "&&admin_password"
  FILE_NAME_CONVERT = ('&seed_dir', '&pdb_dir');

-- Step 4: open it, then save the state so it re-opens after a restart.
ALTER PLUGGABLE DATABASE b_28399_aristide_busseat_db OPEN;
ALTER PLUGGABLE DATABASE b_28399_aristide_busseat_db SAVE STATE;

-- Step 5: check. Expected: B_28399_ARISTIDE_BUSSEAT_DB   READ WRITE
COLUMN pdb_name FORMAT A35
SELECT name AS pdb_name, open_mode FROM v$pdbs ORDER BY con_id;
SELECT con_name, instance_name, state
FROM   dba_pdb_saved_states;

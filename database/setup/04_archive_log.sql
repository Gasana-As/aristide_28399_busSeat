/* =====================================================================
   Student : DUSHIMIMANA GASANA Aristide      ID : 28399     Group : B
   Project : BusSeat - Intercity Bus Ride Occupancy & Ticketing System
   PDB     : b_28399_aristide_busseat_db
   File    : database/setup/04_archive_log.sql          (Phase III - Task 4)
   Run as  : SYS AS SYSDBA in the root container, ON MY OWN LAPTOP ONLY
             (never change archive log mode on the shared lab server)

   WHY ARCHIVE LOGGING CANNOT BE ENABLED FOR ONE PDB:
   -- All PDBs in a CDB share ONE set of online redo log files, written by
   -- one LGWR process for the whole instance. Archiving copies those
   -- shared redo files, so it can only be switched on or off for the
   -- whole container database (CDB), not for a single PDB.
   -- The change also needs the CDB in MOUNT state, which closes every PDB.
   ===================================================================== */

SET ECHO ON

-- 1) Current mode (run this in the CDB root; it shows the CDB setting)
ARCHIVE LOG LIST
SELECT name, log_mode FROM v$database;

-- 2) Enable ARCHIVELOG mode (local installation only).
--    This restarts the whole database: every PDB goes down for a moment.
SHUTDOWN IMMEDIATE
STARTUP MOUNT
ALTER DATABASE ARCHIVELOG;
ALTER DATABASE OPEN;

-- PDBs whose state was saved (ours, from 01) open again by themselves.
-- If one stays MOUNTED, open them all:
ALTER PLUGGABLE DATABASE ALL OPEN;

-- 3) Check again. Expected: LOG_MODE = ARCHIVELOG
ARCHIVE LOG LIST
SELECT name, log_mode FROM v$database;
SELECT name, open_mode FROM v$pdbs;

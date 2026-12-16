/* =====================================================================
   Student : DUSHIMIMANA GASANA Aristide      ID : 28399     Group : B
   Project : BusSeat - Intercity Bus Ride Occupancy & Ticketing System
   PDB     : b_28399_aristide_busseat_db
   File    : database/setup/03_tablespaces.sql          (Phase III - Task 3)
   Run as  : SYS AS SYSDBA (the script switches into the PDB)
   Purpose : Create the data, index and temporary tablespaces and make
             them the defaults of aristide_admin.
   ===================================================================== */

SET ECHO ON

ALTER SESSION SET CONTAINER = b_28399_aristide_busseat_db;

-- Same folder you used as pdb_dir in 01_create_pdb.sql (final backslash
-- included). The dot after &pdb_dir ends the variable name.
DEFINE pdb_dir = 'C:\APP\HP\PRODUCT\26AI\ORADATA\FREE\BUSSEAT\'

-- Data tablespace: holds all tables
CREATE TABLESPACE busseat_data
  DATAFILE '&pdb_dir.busseat_data01.dbf'
  SIZE 100M AUTOEXTEND ON NEXT 10M MAXSIZE 1G;

-- Index tablespace: indexes are kept apart from table data
CREATE TABLESPACE busseat_idx
  DATAFILE '&pdb_dir.busseat_idx01.dbf'
  SIZE 50M AUTOEXTEND ON NEXT 10M MAXSIZE 500M;

-- Temporary tablespace: used for sorting (ORDER BY, GROUP BY, index builds)
CREATE TEMPORARY TABLESPACE busseat_temp
  TEMPFILE '&pdb_dir.busseat_temp01.dbf'
  SIZE 50M AUTOEXTEND ON NEXT 10M MAXSIZE 500M;

-- Make them the defaults of the admin user, with unlimited quota
ALTER USER aristide_admin
  DEFAULT TABLESPACE   busseat_data
  TEMPORARY TABLESPACE busseat_temp
  QUOTA UNLIMITED ON busseat_data
  QUOTA UNLIMITED ON busseat_idx;

-- Quick check
COLUMN tablespace_name FORMAT A20
SELECT tablespace_name, contents, status
FROM   dba_tablespaces
WHERE  tablespace_name LIKE 'BUSSEAT%';

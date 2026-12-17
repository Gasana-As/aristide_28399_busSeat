/* =====================================================================
   Student : DUSHIMIMANA GASANA Aristide      ID : 28399     Group : B
   Project : BusSeat - Kigali Bus Card and Boarding System
   PDB     : b_28399_aristide_busseat_db
   File    : database/dml/03b_staging_checks.sql       (Phase IV - Task 7)
   Run as  : aristide_admin, after the two SQL*Loader loads
   Purpose : Prove that every raw record arrived in staging, unchanged.
   ===================================================================== */

SET LINESIZE 200
SET PAGESIZE 100

-- Row counts. Expected: 41650 taps and 2661 top-ups (= lines in the CSV
-- files minus the header line)
SELECT 'STG_TAPS'   AS staging_table, COUNT(*) AS rows_loaded FROM stg_taps
UNION ALL
SELECT 'STG_TOPUPS', COUNT(*) FROM stg_topups;

-- First 3 records of each file, as stored (raw text)
COLUMN tap_datetime FORMAT A20
COLUMN from_stop    FORMAT A12
COLUMN fare_rwf     FORMAT A8
SELECT src_line, tap_id, trip_no, tap_datetime, card_number, bus_plate,
       from_stop, fare_rwf, payment_mode
FROM   stg_taps ORDER BY src_line FETCH FIRST 3 ROWS ONLY;

SELECT src_line, topup_id, topup_datetime, card_number, agent_center, channel,
       amount_rwf
FROM   stg_topups ORDER BY src_line FETCH FIRST 3 ROWS ONLY;

-- The quality problems of the dataset card are still there (nothing is
-- cleaned yet). Expected: 60, 40, 25, 35, 20
SELECT 'stop lower case + space' AS problem, COUNT(*) AS rows_found
FROM   stg_taps WHERE from_stop <> INITCAP(TRIM(from_stop))
UNION ALL
SELECT 'fare stored as RWF text', COUNT(*) FROM stg_taps WHERE fare_rwf LIKE 'RWF%'
UNION ALL
SELECT 'empty tap time',          COUNT(*) FROM stg_taps WHERE tap_datetime IS NULL
UNION ALL
SELECT 'bus_type wrong case',     COUNT(*) FROM stg_taps WHERE bus_type IN ('bus', 'COASTER')
UNION ALL
SELECT 'channel spelling',        COUNT(*) FROM stg_topups
                                  WHERE channel IN ('momo', 'MoMo', 'Airtel');

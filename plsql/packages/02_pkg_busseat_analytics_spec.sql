/* =====================================================================
   Student : DUSHIMIMANA GASANA Aristide      ID : 28399     Group : B
   Project : BusSeat - Kigali Bus Card and Boarding System
   PDB     : b_28399_aristide_busseat_db
   File    : plsql/packages/02_pkg_busseat_analytics_spec.sql (Phase V)
   Purpose : PACKAGE SPECIFICATION = what other code may call.
   Innovation: LOW-OCCUPANCY RISK SCORE per route and hour.
     risk_score = 100 - average % full of the trips in that slot
       HIGH   score >= 70  (buses less than 30% full: candidate to
                            cut, merge or move the bus to a busy slot)
       MEDIUM score 40 - 69.9
       LOW    score < 40   (buses well used)
   ===================================================================== */
CREATE OR REPLACE PACKAGE pkg_busseat_analytics
IS
  c_high_from   CONSTANT NUMBER := 70;
  c_medium_from CONSTANT NUMBER := 40;

  -- set by pr_refresh_stats, readable by anyone in the session
  g_last_refresh DATE;

  FUNCTION fn_risk_score (p_avg_occupancy_pct IN NUMBER) RETURN NUMBER;
  FUNCTION fn_risk_level (p_risk_score IN NUMBER)        RETURN VARCHAR2;

  -- rebuilds route_hour_stats (explicit cursor + BULK COLLECT + FORALL)
  PROCEDURE pr_refresh_stats (p_rows OUT PLS_INTEGER);

  -- prints the p_top riskiest route/hour slots
  PROCEDURE pr_show_risky (p_top IN PLS_INTEGER DEFAULT 5);
END pkg_busseat_analytics;
/
SHOW ERRORS

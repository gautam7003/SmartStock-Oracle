-- ============================================================================
-- SCRIPT: 00_master_deploy.sql
-- PROJECT: SmartStock - Oracle Inventory Management System
-- PURPOSE: Master Automation Script to Execute the Entire System in Correct Order
-- COMPATIBILITY: Oracle Database 19c / 21c / 23ai
-- ============================================================================

PROMPT ============================================================================
PROMPT STARTING SMARTSTOCK ENTERPRISE ORACLE INVENTORY DEPLOYMENT
PROMPT ============================================================================

SET DEFINE OFF;
SET FEEDBACK ON;
SET ECHO OFF;
SET SERVEROUTPUT ON SIZE UNLIMITED;

PROMPT [1/7] Executing Tables DDL (01_create_tables.sql)...
@@database/01_create_tables.sql

PROMPT [2/7] Applying Constraints & Relationships (02_constraints.sql)...
@@database/02_constraints.sql

PROMPT [3/7] Creating Database Sequences (03_sequences.sql)...
@@database/03_sequences.sql

PROMPT [4/7] Generating Performance Indexes (04_indexes.sql)...
@@database/04_indexes.sql

PROMPT [5/7] Compiling PL/SQL Architecture (Procedures, Functions, Triggers, Packages)...
@@plsql/triggers.sql
@@plsql/procedures.sql
@@plsql/functions.sql
@@plsql/cursors.sql
@@plsql/packages.sql

PROMPT [6/7] Creating Analytical Views (reports.sql)...
@@views/reports.sql

PROMPT [7/7] Loading Realistic Benchmark Dataset (05_sample_data.sql)...
@@database/05_sample_data.sql

PROMPT Re-compiling all schema dependencies...
EXEC DBMS_UTILITY.COMPILE_SCHEMA(USER, FALSE);

PROMPT ============================================================================
PROMPT SMARTSTOCK DEPLOYMENT COMPLETE! VERIFYING DATABASE OBJECT STATUS...
PROMPT ============================================================================

SELECT object_type, status, COUNT(*) AS object_count
FROM user_objects
GROUP BY object_type, status
ORDER BY object_type;

PROMPT Running Automated Health Check & Low Stock Alert...
EXEC GENERATE_LOW_STOCK_REPORT;

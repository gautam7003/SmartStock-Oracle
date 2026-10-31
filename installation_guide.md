# SMARTSTOCK - ORACLE INSTALLATION & SETUP GUIDE (WINDOWS)

This guide provides step-by-step instructions to install, configure, compile, and run the **SmartStock – Oracle-Based Inventory Management System** on Windows using **Oracle Database 23ai Free / 21c / 19c** and **Oracle SQL Developer**.

---

## 1. PREREQUISITES & ENVIRONMENT SETUP

### A. Download & Install Oracle Database (23ai Free or 19c/21c)
1. Download **Oracle Database 23ai Free for Windows** from the official Oracle Technology Network portal.
2. Run `setup.exe` as Administrator.
3. Specify your Oracle Base and administrative passwords for `SYS` and `SYSTEM` (keep note of this password).
4. Verify that the Pluggable Database `FREEPDB1` (or `ORCLPDB`) is active.

### B. Download & Install Oracle SQL Developer
1. Download Oracle SQL Developer (bundled with JDK 17/21).
2. Extract the ZIP folder to `C:\Program Files\sqldeveloper` and launch `sqldeveloper.exe`.

---

## 2. CREATING THE APPLICATION SCHEMA

Open SQL Developer or SQL*Plus, connect as `SYS` or `SYSTEM` with `SYSDBA` privileges, and execute:

```sql
-- Switch to Pluggable Database (if using Oracle 19c/21c/23ai multitenant)
ALTER SESSION SET CONTAINER = FREEPDB1;

-- Create dedicated SmartStock database user
CREATE USER smartstock_admin IDENTIFIED BY SmartStock2026#;

-- Grant required tablespace quota
ALTER USER smartstock_admin DEFAULT TABLESPACE USERS QUOTA UNLIMITED ON USERS;

-- Grant standard developmental and administrative privileges
GRANT CREATE SESSION TO smartstock_admin;
GRANT CREATE TABLE TO smartstock_admin;
GRANT CREATE VIEW TO smartstock_admin;
GRANT CREATE SEQUENCE TO smartstock_admin;
GRANT CREATE PROCEDURE TO smartstock_admin;
GRANT CREATE TRIGGER TO smartstock_admin;
GRANT CREATE TYPE TO smartstock_admin;

COMMIT;
```

---

## 3. CONNECTING VIA ORACLE SQL DEVELOPER

1. In SQL Developer, click the **+ (New Connection)** button.
2. Configure connection settings:
   - **Connection Name**: `SmartStock_Admin`
   - **Username**: `smartstock_admin`
   - **Password**: `SmartStock2026#`
   - **Connection Type**: `Basic`
   - **Hostname**: `localhost`
   - **Port**: `1521`
   - **Service Name**: `FREEPDB1` (or `ORCLPDB` / `xe`)
3. Click **Test** (should indicate *Success*), then click **Connect**.

---

## 4. DEPLOYING THE SMARTSTOCK DATABASE

You can deploy the system either via the **Automated Master Script** or by executing scripts individually in sequential order.

### OPTION A: ONE-CLICK AUTOMATED DEPLOYMENT (Recommended)

In Oracle SQL Developer SQL Worksheet (connected as `smartstock_admin`), set the working directory and run:

```sql
-- Run master orchestrator
@@00_master_deploy.sql
```

---

### OPTION B: STEP-BY-STEP MANUAL DEPLOYMENT ORDER

Execute the SQL scripts in this exact order to satisfy relational dependencies:

1. **Tables & Physical Structures**:
   ```sql
   @@database/01_create_tables.sql
   ```
2. **Constraints (PKs, FKs, Checks, Uniques)**:
   ```sql
   @@database/02_constraints.sql
   ```
3. **Primary Key Sequences**:
   ```sql
   @@database/03_sequences.sql
   ```
4. **Performance Indexes**:
   ```sql
   @@database/04_indexes.sql
   ```
5. **PL/SQL Triggers**:
   ```sql
   @@plsql/triggers.sql
   ```
6. **PL/SQL Stored Procedures & Types**:
   ```sql
   @@plsql/procedures.sql
   ```
7. **PL/SQL Stored Functions**:
   ```sql
   @@plsql/functions.sql
   ```
8. **Cursor Demonstrations**:
   ```sql
   @@plsql/cursors.sql
   ```
9. **PL/SQL Packages (PKG_SMARTSTOCK)**:
   ```sql
   @@plsql/packages.sql
   ```
10. **Analytical & Reporting Views**:
    ```sql
    @@views/reports.sql
    ```
11. **Sample Seed Data (Masters & Transactions)**:
    ```sql
    @@database/05_sample_data.sql
    ```

---

## 5. RUNNING THE VERIFICATION & TEST SUITE

To verify that all 15 core business constraints, concurrency locks, triggers, and procedures operate correctly:

```sql
SET SERVEROUTPUT ON SIZE UNLIMITED;
@@testing/test_cases.sql
```

**Expected Result:**
```text
========================================================================================
              SMARTSTOCK ORACLE INVENTORY SYSTEM - TEST HARNESS EXECUTION               
========================================================================================
[PASS] Test 01: Category Insertion                  -> Created Category ID: ...
[PASS] Test 02: Supplier Insertion                  -> Created Supplier ID: ...
[PASS] Test 03: Product Insertion                   -> Created Product ID: ...
[PASS] Test 04: Purchase Creation & Stock Inc       -> PO #... created.
[PASS] Test 05: Sale Creation & Stock Dec           -> SO #... created.
[PASS] Test 06: Insufficient Stock Rejection        -> Correctly rejected (-20025)
...
[PASS] Test 15: Duplicate Product Validation        -> Constraint rejected duplicate
========================================================================================
TEST SUITE COMPLETE: Total Executed: 15 | PASSED: 15 | FAILED: 0
========================================================================================
```

---

## 6. EXECUTING COMMON OPERATIONS & REPORTS

### A. Run Low-Stock Alert Report
```sql
SET SERVEROUTPUT ON;
EXEC GENERATE_LOW_STOCK_REPORT;
```

### B. Query Low Stock Products View
```sql
SELECT * FROM VW_LOW_STOCK_PRODUCTS;
```

### C. Check Product Inventory Valuation
```sql
SELECT * FROM VW_PRODUCT_INVENTORY WHERE INVENTORY_HEALTH_STATUS != 'OPTIMAL';
```

### D. Run Cursor Demonstrations
```sql
SET SERVEROUTPUT ON;
EXEC DEMO_EXPLICIT_CURSOR_INVENTORY;
EXEC DEMO_CURSOR_FOR_LOOP_LOW_STOCK;
EXEC DEMO_PARAMETERIZED_CURSOR_SUPPLIER(1);
```

### E. Run Package APIs
```sql
-- Check live stock balance via PKG_SMARTSTOCK
SELECT PKG_SMARTSTOCK.GET_STOCK_BALANCE(1) AS PROBOOK_STOCK FROM DUAL;

-- Check inventory valuation in INR
SELECT PKG_SMARTSTOCK.GET_TOTAL_STOCK_VALUE('RETAIL') AS TOTAL_RETAIL_VALUE FROM DUAL;
```

---

## 7. TROUBLESHOOTING COMMON ORACLE ERRORS

1. **ORA-00942: table or view does not exist**:
   - Ensure scripts are run in the specified sequential order. Run `01_create_tables.sql` before `02_constraints.sql`.
2. **ORA-02291: integrity constraint violated - parent key not found**:
   - Sample data or transaction insert references a non-existent `PRODUCT_ID`, `SUPPLIER_ID`, or `CATEGORY_ID`. Ensure parent records exist first.
3. **ORA-00001: unique constraint violated**:
   - You tried to insert a duplicate `PRODUCT_NAME`, `CATEGORY_NAME`, or duplicate `PRODUCT_ID` into `INVENTORY`.
4. **ORA-20025: INSUFFICIENT STOCK**:
   - Business rule working as designed! The sales request exceeded physical stock on-hand.
5. **SP2-0310: unable to open file**:
   - In SQL Developer or SQL*Plus, verify your working directory using `HOST cd` or open the script directly from SQL Developer's File $\rightarrow$ Open menu.

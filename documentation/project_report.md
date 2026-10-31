# A PROJECT REPORT ON
# SMARTSTOCK: ORACLE-BASED INVENTORY MANAGEMENT SYSTEM

---

### SUBMITTED IN PARTIAL FULFILLMENT OF THE REQUIREMENTS FOR THE DEGREE OF
### MASTER OF COMPUTER APPLICATIONS (MCA)

**Submitted By:**  
**Student Name:** `[STUDENT NAME - EDITABLE]`  
**Enrollment / Roll No:** `[ROLL NO / ENROLLMENT NO - EDITABLE]`  

**Under the Guidance of:**  
**Supervisor / Mentor:** `[SUPERVISOR / PROFESSOR NAME - EDITABLE]`  
**Designation:** `[DEPARTMENT OF COMPUTER APPLICATIONS - EDITABLE]`  

**Academic Year:** `2026 - 2027`  
**Institution:** `[UNIVERSITY / COLLEGE NAME - EDITABLE]`  

---

## CERTIFICATE OF APPROVAL

This is to certify that the project entitled **"SmartStock: Oracle-Based Inventory Management System"**, submitted by **`[STUDENT NAME]`** (Roll No: **`[ROLL NO]`**) in partial fulfillment of the requirements for the award of the degree of **Master of Computer Applications (MCA)**, is a bona fide record of work carried out by them under my supervision and guidance.

To the best of my knowledge, the matter embodied in this report has not been submitted to any other University or Institute for the award of any degree or diploma.

<br><br>

___________________________ &nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp; ___________________________  
**Project Guide / Supervisor** &nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp; **Head of Department (MCA)**  
Date: `[DATE]` &nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp; Date: `[DATE]`  

---

## DECLARATION

I, **`[STUDENT NAME]`**, hereby declare that the project report entitled **"SmartStock: Oracle-Based Inventory Management System"** submitted to **`[COLLEGE / UNIVERSITY NAME]`**, is an original work performed under the supervision of **`[SUPERVISOR NAME]`**. 

I further declare that this report has not been submitted previously to any university or institution for the award of any academic degree, diploma, or fellowship.

<br>
**Signature of Student:** ___________________________  
**Date:** `[SUBMISSION DATE]`  
**Place:** `[CITY / LOCATION]`  

---

## ACKNOWLEDGEMENT

I express my deepest gratitude to my project guide, **`[SUPERVISOR NAME]`**, for their continuous encouragement, valuable suggestions, and intellectual guidance throughout the design and implementation of this database project.

I am immensely grateful to the Head of the Department and the faculty members of the Department of Computer Applications for providing state-of-the-art laboratory infrastructure and computing resources. Finally, I extend my heartfelt thanks to my parents and peers for their persistent moral support during my MCA curriculum.

---

## TABLE OF CONTENTS

1. [Abstract](#1-abstract)
2. [Introduction](#2-introduction)
3. [Problem Statement](#3-problem-statement)
4. [Objectives](#4-objectives)
5. [Existing System vs Proposed System](#5-existing-system-vs-proposed-system)
6. [Software Requirements](#6-software-requirements)
7. [Database Architecture & Schema Design](#7-database-architecture--schema-design)
8. [Entity-Relationship (ER) Diagram](#8-entity-relationship-er-diagram)
9. [Detailed Table DDL & Constraints](#9-detailed-table-ddl--constraints)
10. [Oracle SQL Implementation & Analytics](#10-oracle-sql-implementation--analytics)
11. [PL/SQL Stored Procedures & Business Logic](#11-plsql-stored-procedures--business-logic)
12. [PL/SQL Functions & Calculations](#12-plsql-functions--calculations)
13. [PL/SQL Triggers & Autonomous Constraints](#13-plsql-triggers--autonomous-constraints)
14. [PL/SQL Packages (PKG_SMARTSTOCK)](#14-plsql-packages-pkg_smartstock)
15. [Cursor Demonstrations](#15-cursor-demonstrations)
16. [Analytical Views & Inventory Reporting](#16-analytical-views--inventory-reporting)
17. [Database Security, Roles & Authentication](#17-database-security-roles--authentication)
18. [Testing Methodology & Results](#18-testing-methodology--results)
19. [Limitations](#19-limitations)
20. [Future Scope](#20-future-scope)
21. [Conclusion](#21-conclusion)
22. [References](#22-references)

---

## 1. ABSTRACT

In contemporary enterprise supply chain ecosystems, inventory discrepancy, stockout events, and uncoordinated procurement operations incur significant financial penalties. **SmartStock** is an enterprise-grade, database-centric Inventory Management System engineered exclusively using **Oracle Database 23ai / 19c**, **Oracle SQL**, and **PL/SQL**. 

Rejecting traditional application-tier dependence, SmartStock embeds core transactional logic, concurrency control, and inventory replenishment rules directly within the database engine. The system implements a 3rd Normal Form schema comprising seven core operational entities and two line-item transaction tables. Core innovations include atomic multi-item sales and procurement procedures with explicit row-level locking (`SELECT ... FOR UPDATE`), automated inventory balance adjustments, non-negative stock check constraints, autonomous sequence population triggers, and executive analytical views. The architecture underwent comprehensive validation against 50 purchase orders, 100 sales invoices, 500+ stock movement audit rows, and an automated 15-point test harness verifying ACID compliance and zero-stockout error handling.

---

## 2. INTRODUCTION

Inventory management is the backbone of retail, wholesale, and manufacturing organizations. Efficient inventory systems must address three fundamental operational challenges:
1. **Real-time Stock Accuracy**: Ensuring physical inventory counts mirror recorded database state.
2. **Transactional Concurrency**: Preventing overselling when simultaneous customer purchase orders access identical stock pools.
3. **Auditability**: Maintaining a tamper-proof historical ledger of all stock movement origins.

While modern architectures frequently outsource business logic to mid-tier frameworks (Java Spring, Node.js, Python), doing so introduces latency, network overhead, and potential split-brain state anomalies. **SmartStock** demonstrates the power of a **Database-First Architecture**, where data integrity, business rules, concurrency locks, and transactional boundaries are strictly enforced inside the Oracle Database kernel.

---

## 3. PROBLEM STATEMENT

Conventional small-to-midsize inventory practices suffer from:
- **Manual Bookkeeping & Disconnected Spreadsheets**: High error rates and absence of concurrency controls.
- **Race Conditions**: Two sales transactions simultaneously reading stock of 5 units and each attempting to sell 4 units, causing unphysical negative balances (-3 units).
- **Inadequate Multi-Item Purchasing Support**: Systems failing to aggregate multiple line items per invoice into atomic purchase or sales orders.
- **Lack of Real-Time Reorder Alerts**: Restocking is only triggered after complete stockout occurs, damaging client relationships.

---

## 4. OBJECTIVES

The principal objectives of the SmartStock project are:
1. Engineer a normalized, high-performance relational schema tailored for Oracle Database.
2. Automate stock deduction and increment routines upon order completion.
3. Enforce strict database-level prevention of negative inventory balances.
4. Provide multi-item procurement (`PURCHASE_ITEMS`) and retail checkout (`SALES_ITEMS`) capabilities.
5. Encapsulate business logic within reusable PL/SQL stored procedures, deterministic functions, and modular packages (`PKG_SMARTSTOCK`).
6. Deliver real-time low-stock alerting and valuation reporting through analytical SQL views.

---

## 5. EXISTING SYSTEM VS PROPOSED SYSTEM

| Operational Metric | Conventional / Existing Systems | Proposed SmartStock Oracle Architecture |
| :--- | :--- | :--- |
| **Logic Layer** | Application server (Node/Python/PHP) | Direct In-Database PL/SQL execution |
| **Concurrency Control** | Optimistic / Application level (Fragile) | Oracle Row-Level Locks (`SELECT FOR UPDATE`) |
| **Integrity Enforcement** | Application validations (Bypassable) | Kernel-level Check & Foreign Key Constraints |
| **Audit Trail** | Periodic snapshots or external logs | Real-time immutable `STOCK_MOVEMENTS` ledger |
| **Stock Valuation** | Calculated via periodic offline scripts | Instantaneous PL/SQL Functions & Analytic Views |
| **Database Portability** | Generic / loose typing | Strict Oracle enterprise standards & sequences |

---

## 6. SOFTWARE REQUIREMENTS

- **RDBMS Engine**: Oracle Database 23ai Free / Oracle Database 21c / 19c Enterprise Edition.
- **Client IDE**: Oracle SQL Developer 23.x / 24.x or Oracle SQL*Plus.
- **Operating System**: Microsoft Windows 10/11 Pro (64-bit) or Oracle Linux 8/9.
- **Prerequisites**: Oracle Client Net Services, Oracle JVM (built-in), and PL/SQL compiler.

---

## 7. DATABASE ARCHITECTURE & SCHEMA DESIGN

The database schema is organized into three operational tiers:
1. **Master Classification & Entity Tables**:
   - `CATEGORIES`: Classification tree for product cataloging.
   - `SUPPLIERS`: Vendor contact, address, and procurement channel data.
   - `PRODUCTS`: Master item catalog specifying unit cost, unit price, and reorder levels.
2. **Operational State & Transaction Tables**:
   - `INVENTORY`: 1:1 relation with `PRODUCTS` preserving real-time available stock and last update timestamps.
   - `PURCHASES` & `PURCHASE_ITEMS`: Inbound vendor procurement orders.
   - `SALES` & `SALES_ITEMS`: Outbound customer sales orders.
3. **Audit Ledger**:
   - `STOCK_MOVEMENTS`: Append-only chronological record of every physical inventory change.

---

## 8. ENTITY-RELATIONSHIP (ER) DIAGRAM

*(Refer to [er_diagram.md](file:///c:/Users/gauta/OneDrive/Desktop/data%20analytics%20project/oracle%20project/SmartStock-Oracle/documentation/er_diagram.md) for full visual specification)*

The relational schema implements 9 entities, 10 foreign keys, 8 primary keys, and 12 custom domain check constraints.

---

## 9. DETAILED TABLE DDL & CONSTRAINTS

The physical tables and integrity rules are maintained in:
- Table Creation: [`01_create_tables.sql`](file:///c:/Users/gauta/OneDrive/Desktop/data%20analytics%20project/oracle%20project/SmartStock-Oracle/database/01_create_tables.sql)
- Constraints & Relationships: [`02_constraints.sql`](file:///c:/Users/gauta/OneDrive/Desktop/data%20analytics%20project/oracle%20project/SmartStock-Oracle/database/02_constraints.sql)
- Sequences: [`03_sequences.sql`](file:///c:/Users/gauta/OneDrive/Desktop/data%20analytics%20project/oracle%20project/SmartStock-Oracle/database/03_sequences.sql)
- Performance Indexes: [`04_indexes.sql`](file:///c:/Users/gauta/OneDrive/Desktop/data%20analytics%20project/oracle%20project/SmartStock-Oracle/database/04_indexes.sql)

Key constraint highlights:
- `CK_INV_QTY_NON_NEGATIVE`: `CHECK (QUANTITY_AVAILABLE >= 0)`
- `UQ_INVENTORY_PRODUCT`: `UNIQUE (PRODUCT_ID)` guarantees exactly one inventory row per product.
- `CK_SALE_PAYMENT_METHOD`: Restricts payment types to `('CASH', 'CREDIT_CARD', 'DEBIT_CARD', 'UPI', 'BANK_TRANSFER', 'CHEQUE')`.

---

## 10. ORACLE SQL IMPLEMENTATION & ANALYTICS

The system features an extensive catalog of production SQL queries across:
- Basic Filtering & Projections: [`basic_queries.sql`](file:///c:/Users/gauta/OneDrive/Desktop/data%20analytics%20project/oracle%20project/SmartStock-Oracle/queries/basic_queries.sql)
- Relational Joins (INNER, LEFT, RIGHT): [`joins.sql`](file:///c:/Users/gauta/OneDrive/Desktop/data%20analytics%20project/oracle%20project/SmartStock-Oracle/queries/joins.sql)
- Subqueries & Correlated Logic: [`subqueries.sql`](file:///c:/Users/gauta/OneDrive/Desktop/data%20analytics%20project/oracle%20project/SmartStock-Oracle/queries/subqueries.sql)
- Aggregations & Groupings: [`aggregate_queries.sql`](file:///c:/Users/gauta/OneDrive/Desktop/data%20analytics%20project/oracle%20project/SmartStock-Oracle/queries/aggregate_queries.sql)
- Advanced Analytics (20 Queries): [`analytics_queries.sql`](file:///c:/Users/gauta/OneDrive/Desktop/data%20analytics%20project/oracle%20project/SmartStock-Oracle/queries/analytics_queries.sql)

Advanced features utilized:
- **Window Functions**: `DENSE_RANK() OVER (ORDER BY SUM(si.quantity) DESC)` for top-selling product determination.
- **Rollup Calculations**: `SUM(SUM(si.subtotal)) OVER ()` for dynamic category contribution percentages.
- **Correlated Subqueries**: Identifying items priced above their individual category's arithmetic mean.

---

## 11. PL/SQL STORED PROCEDURES & BUSINESS LOGIC

Stored procedures encapsulated in [`procedures.sql`](file:///c:/Users/gauta/OneDrive/Desktop/data%20analytics%20project/oracle%20project/SmartStock-Oracle/plsql/procedures.sql):

1. **`ADD_PRODUCT`**: Validates input data, creates catalog item, initializes on-hand inventory record, and records audit trail.
2. **`RECORD_PURCHASE`**: Accepts vendor information and an array collection of purchase items (`T_ITEM_LIST`), creates order header, generates item lines, increases stock balances, and commits atomically.
3. **`RECORD_SALE`**: Validates stock availability using **pessimistic row locking** (`FOR UPDATE OF i.QUANTITY_AVAILABLE`), rejects overselling with error code `-20025`, updates inventory, and writes outbound audit logs.
4. **`UPDATE_STOCK`**: Dedicated physical stock reconciliation procedure with automatic categorization of surplus vs damage adjustments.
5. **`GENERATE_LOW_STOCK_REPORT`**: Formatted reporting procedure calculating replenishment requirements and budget projections.

---

## 12. PL/SQL FUNCTIONS & CALCULATIONS

Stored functions implemented in [`functions.sql`](file:///c:/Users/gauta/OneDrive/Desktop/data%20analytics%20project/oracle%20project/SmartStock-Oracle/plsql/functions.sql):
- `GET_CURRENT_STOCK(p_product_id)`: Instantaneous stock balance lookup.
- `GET_TOTAL_INVENTORY_VALUE(p_valuation_mode)`: Dual-mode warehouse valuation ('RETAIL' or 'COST').
- `GET_PRODUCT_SALES(p_product_id)`: Gross lifetime revenue for a product.
- `GET_PRODUCT_PROFIT(p_product_id)`: Net historical gross margin for a product.
- `GET_MONTHLY_SALES(p_year, p_month)`: Monthly sales aggregator.

---

## 13. PL/SQL TRIGGERS & AUTONOMOUS CONSTRAINTS

Implemented in [`triggers.sql`](file:///c:/Users/gauta/OneDrive/Desktop/data%20analytics%20project/oracle%20project/SmartStock-Oracle/plsql/triggers.sql):
- `TRG_CATEGORIES_PK`, `TRG_SUPPLIERS_PK`, `TRG_PRODUCTS_PK`: Surrogate key assignment via sequences.
- `TRG_INVENTORY_PREVENT_NEGATIVE`: Kernel-level check aborting transactions attempting negative stock and refreshing `LAST_UPDATED`.
- `TRG_SALES_ITEMS_CALC_SUBTOTAL` & `TRG_PURCHASE_ITEMS_CALC_SUBTOTAL`: Autonomous line item subtotal calculations.
- `TRG_STOCK_MOVEMENTS_PK`: Sequence and timestamp auto-assignment for ledger rows.

---

## 14. PL/SQL PACKAGES (PKG_SMARTSTOCK)

Defined in [`packages.sql`](file:///c:/Users/gauta/OneDrive/Desktop/data%20analytics project/oracle%20project/SmartStock-Oracle/plsql/packages.sql):
- **Specification**: Exposes clean enterprise APIs for product management, procurement, sales, stock adjustments, and analytical functions.
- **Body**: Encapsulates internal helpers (`PRODUCT_EXISTS`), parameter verification, and uniform transaction rollbacks.

---

## 15. CURSOR DEMONSTRATIONS

Implemented in [`cursors.sql`](file:///c:/Users/gauta/OneDrive/Desktop/data%20analytics%20project/oracle%20project/SmartStock-Oracle/plsql/cursors.sql):
1. **Explicit Cursors**: Demonstrates explicit lifecycle management (`OPEN`, `FETCH`, `%NOTFOUND`, `CLOSE`) for warehouse stock valuation.
2. **Cursor FOR Loops**: Streamlined record iteration for automated reorder calculations.
3. **Parameterized Cursors**: Dynamic supplier procurement order history filtering by `p_supplier_id`.

---

## 16. ANALYTICAL VIEWS & INVENTORY REPORTING

Defined in [`reports.sql`](file:///c:/Users/gauta/OneDrive/Desktop/data%20analytics%20project/oracle%20project/SmartStock-Oracle/views/reports.sql):
1. `VW_PRODUCT_INVENTORY`: Real-time inventory status, margins, and health categories.
2. `VW_LOW_STOCK_PRODUCTS`: Urgent operational reorder dashboard.
3. `VW_SALES_SUMMARY`: Master invoice metrics and gross margins.
4. `VW_PURCHASE_SUMMARY`: Vendor procurement fulfillment totals.
5. `VW_STOCK_MOVEMENTS`: Audit trail linking products, categories, and reference IDs.
6. `VW_CATEGORY_PERFORMANCE`: High-level strategic profit margin analytics by category.

---

## 17. DATABASE SECURITY, ROLES & AUTHENTICATION

SmartStock adopts the Principle of Least Privilege:
- **Dedicated Application User/Schema**: `SMARTSTOCK_ADMIN` owns database objects.
- **Role-Based Access Control (RBAC)**:
  - `ROLE_INVENTORY_MANAGER`: Can view catalog and execute stock adjustments.
  - `ROLE_SALES_CLERK`: Permitted only to execute `PKG_SMARTSTOCK.PROCESS_SALE` and query products.
  - `ROLE_PURCHASE_OFFICER`: Authorized to trigger procurement orders.
- **Authentication**: Oracle standard database password hashing with profile-governed password expiration and failed login lockout policies.

---

## 18. TESTING METHODOLOGY & RESULTS

An automated 15-point test suite is provided in [`test_cases.sql`](file:///c:/Users/gauta/OneDrive/Desktop/data%20analytics%20project/oracle%20project/SmartStock-Oracle/testing/test_cases.sql).

### Test Matrix Summary

| Test Case | Scenario Tested | Mechanism | Result |
| :---: | :--- | :--- | :---: |
| **01** | Category Insertion | `INSERT` + Sequence | **PASS** |
| **02** | Supplier Insertion | `INSERT` + Sequence | **PASS** |
| **03** | Product Onboarding | `ADD_PRODUCT` Procedure | **PASS** |
| **04-05** | Purchase Order Creation & Stock Addition | `RECORD_PURCHASE` Procedure | **PASS** |
| **06-07** | Sales Transaction & Stock Deduction | `RECORD_SALE` Procedure | **PASS** |
| **08** | Overselling Prevention (Insufficient Stock) | Stock Check & Exception `-20025` | **PASS** |
| **09** | Low-Stock Detection | `VW_LOW_STOCK_PRODUCTS` | **PASS** |
| **10** | Audit Trail Verification | `STOCK_MOVEMENTS` Logging | **PASS** |
| **11** | Valuation Computation | `GET_TOTAL_INVENTORY_VALUE` | **PASS** |
| **12** | Atomic Transaction Rollback | Exception Handling & Clean Rollback | **PASS** |
| **13** | Negative/Invalid Product ID Handling | Input Validation Exception | **PASS** |
| **14** | Negative Quantity Handling | Constraint & Procedure Guard | **PASS** |
| **15** | Duplicate Product Name Prevention | Unique Constraint `UQ_PRODUCT_NAME` | **PASS** |

---

## 19. LIMITATIONS

1. **Single Warehouse Scope**: Schema currently models a centralized stock repository; multi-warehouse geolocation tracking is not implemented.
2. **Synchronous Execution**: Large batch transactions run synchronously within user sessions rather than via Oracle Advanced Queuing (AQ).
3. **Database-Internal Alerts**: Low stock notifications are logged to database tables and views; direct external dispatch (SMTP/SMS) requires Oracle UTL_MAIL integration.

---

## 20. FUTURE SCOPE

1. **Multi-Location & Bin-Level Tracking**: Enhancing schema to include `WAREHOUSES` and `STORAGE_BINS`.
2. **Oracle APEX Frontend**: Rapidly deploying modern browser-based responsive dashboards on top of existing views and packages.
3. **Machine Learning Demand Forecasting**: Utilizing Oracle Machine Learning (OML) in 23ai to predict seasonal replenishment demand.
4. **Barcode & RFID Integration**: Incorporating serialized RFID tracking columns in `STOCK_MOVEMENTS`.

---

## 21. CONCLUSION

The **SmartStock Oracle Inventory Management System** successfully accomplishes its design goals as an enterprise-grade, academic project. By centralizing transactional processing, concurrency management, and audit integrity inside Oracle Database 23ai/19c via PL/SQL, SmartStock eliminates data anomalies, delivers real-time analytical visibility, and demonstrates mastery of advanced relational database architecture.

---

## 22. REFERENCES

1. Oracle Corporation. *Oracle Database SQL Language Reference, 23ai / 19c*.
2. Oracle Corporation. *Oracle Database PL/SQL Language Fundamentals and Package Reference*.
3. Silberschatz, A., Korth, H. F., & Sudarshan, S. *Database System Concepts (7th Edition)*. McGraw-Hill.
4. Feuerstein, S., & Pribyl, B. *Oracle PL/SQL Programming (6th Edition)*. O'Reilly Media.
5. Kyte, T., & Kuhn, D. *Expert Oracle Database Architecture (3rd Edition)*. Apress.

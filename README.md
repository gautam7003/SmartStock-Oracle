# SmartStock – Oracle-Based Inventory Management System

[![Oracle Database](https://img.shields.io/badge/Oracle-Database%2023ai%20%7C%2019c%20%7C%2021c-red.svg)](https://www.oracle.com/database/)
[![PL/SQL](https://img.shields.io/badge/Language-PL%2FSQL-orange.svg)](https://www.oracle.com/database/technologies/appdev/plsql.html)
[![Academic Project](https://img.shields.io/badge/Degree-MCA%20Postgraduate-blue.svg)](documentation/project_report.md)
[![Build Status](https://img.shields.io/badge/Test%20Suite-15%2F15%20Passed-brightgreen.svg)](testing/test_cases.sql)

**SmartStock** is a complete, enterprise-grade, postgraduate-level inventory management and supply chain auditing system built **exclusively using Oracle Database, Oracle SQL, and PL/SQL**.

---

## 🌟 KEY SYSTEM HIGHLIGHTS

- **Strict Database-Centric Architecture**: No external application dependencies (no Python, Java, React, PHP). All transactional boundaries, validations, and concurrency rules live inside the Oracle Database kernel.
- **Concurrency & ACID Protection**: Atomic multi-item purchasing and sales transactions with pessimistic row-level locking (`SELECT ... FOR UPDATE OF i.QUANTITY_AVAILABLE`) preventing race conditions and negative inventory.
- **Multi-Item Detail Tables**: `PURCHASE_ITEMS` and `SALES_ITEMS` detail tables support multi-product shopping carts and split supplier fulfillments.
- **Audit Ledger**: Append-only `STOCK_MOVEMENTS` tracks every physical inventory modification with reference transaction IDs and contextual reasons.
- **Real-Time Low Stock Alerts**: Instant alerting mechanism and database views for products crossing below replenishment thresholds.
- **Rich Sample Dataset**: Pre-populated with 8 categories, 10 suppliers, 30 products, 50 purchase orders (200 line items), 100 sales invoices (300 line items), and 502 stock movement audit rows.
- **Enterprise PL/SQL Package**: `PKG_SMARTSTOCK` exposes clean APIs for product onboarding, purchasing, sales processing, and analytics.
- **Academic Project Documentation**: Comprehensive MCA postgraduate project report, Mermaid ER diagram, and installation guides.

---

## 📁 DIRECTORY STRUCTURE

```text
SmartStock-Oracle/
│
├── 00_master_deploy.sql        # One-click complete deployment orchestrator
├── README.md                   # Project overview & architectural guide
├── installation_guide.md       # Windows setup & Oracle troubleshooting guide
│
├── database/
│   ├── 01_create_tables.sql    # DDL for 7 main tables + 2 detail tables
│   ├── 02_constraints.sql      # Primary keys, foreign keys, unique & checks
│   ├── 03_sequences.sql        # Oracle sequences for surrogate ID generation
│   ├── 04_indexes.sql          # B-Tree performance optimization indexes
│   └── 05_sample_data.sql      # Benchmark dataset (1000+ relational records)
│
├── queries/
│   ├── basic_queries.sql       # Projections, filters, and ordering
│   ├── joins.sql               # INNER, LEFT, and RIGHT joins
│   ├── subqueries.sql          # Single-row, multi-row, correlated & EXISTS
│   ├── aggregate_queries.sql   # SUM, AVG, COUNT, GROUP BY, and HAVING
│   └── analytics_queries.sql   # All 20 required analytical & window queries
│
├── plsql/
│   ├── procedures.sql          # Stored procedures (ADD_PRODUCT, RECORD_PURCHASE, etc.)
│   ├── functions.sql           # Deterministic & reporting functions
│   ├── triggers.sql            # Sequence auto-fill, integrity & subtotal triggers
│   ├── cursors.sql             # Explicit, cursor FOR loop, and parameterized cursors
│   └── packages.sql            # PKG_SMARTSTOCK specification and package body
│
├── views/
│   └── reports.sql             # 6 Analytical database views for dashboards
│
├── testing/
│   └── test_cases.sql          # Automated 15-scenario validation harness
│
└── documentation/
    ├── project_report.md       # Full MCA academic project report outline
    ├── er_diagram.md           # Mermaid ER diagram & relational notes
    └── screenshots/            # Directory for viva & report visual proofs
```

---

## ⚡ QUICK START (DEPLOYMENT)

### 1. Connect to Oracle Database via Oracle SQL Developer
Connect with user `smartstock_admin` (or create schema using instructions in [installation_guide.md](installation_guide.md)).

### 2. Run Master Script
Execute the master deployment script in SQL Developer Worksheet:
```sql
@@00_master_deploy.sql
```

### 3. Run Automated 15-Point Test Suite
```sql
SET SERVEROUTPUT ON SIZE UNLIMITED;
@@testing/test_cases.sql
```

---

## 📊 CORE RELATIONAL TABLES

| Table Name | Description | Key Relationships |
| :--- | :--- | :--- |
| **`CATEGORIES`** | Classification catalog | 1:N with `PRODUCTS` |
| **`SUPPLIERS`** | Vendor master details | 1:N with `PURCHASES` |
| **`PRODUCTS`** | Catalog item specifications | 1:1 with `INVENTORY`, 1:N with line items |
| **`INVENTORY`** | Live physical on-hand stock | 1:1 with `PRODUCTS` (Unique FK) |
| **`PURCHASES`** | Inbound procurement headers | Master header to `PURCHASE_ITEMS` |
| **`PURCHASE_ITEMS`** | Procurement line-item details | Multi-item procurement lines |
| **`SALES`** | Outbound customer sales headers| Master header to `SALES_ITEMS` |
| **`SALES_ITEMS`** | Customer sales line details | Multi-item basket lines |
| **`STOCK_MOVEMENTS`** | Append-only historical audit | Relates to `PRODUCTS` and reference IDs |

---

## 🛠️ PL/SQL COMPONENT MATRIX

### Stored Procedures
- `ADD_PRODUCT`: Onboards product and initializes inventory balance.
- `RECORD_PURCHASE`: Processes multi-item vendor orders, increments stock, and writes movement logs.
- `RECORD_SALE`: Atomically locks rows, validates stock availability, deducts inventory, and records sales.
- `UPDATE_STOCK`: Direct warehouse physical reconciliation with damage/adjustment classification.
- `GENERATE_LOW_STOCK_REPORT`: Console report formatting reorder deficits and procurement budgets.

### Stored Functions
- `GET_CURRENT_STOCK(product_id)`: Instantaneous stock count.
- `GET_TOTAL_INVENTORY_VALUE(mode)`: Valuation via 'RETAIL' or 'COST' basis.
- `GET_PRODUCT_SALES(product_id)`: Total lifetime gross sales revenue.
- `GET_PRODUCT_PROFIT(product_id)`: Net historical gross margin.
- `GET_MONTHLY_SALES(year, month)`: Aggregate sales by calendar month.

### Analytical Views
- `VW_PRODUCT_INVENTORY`: Complete product status, stock health, and margins.
- `VW_LOW_STOCK_PRODUCTS`: Urgent operational restocking dashboard.
- `VW_SALES_SUMMARY`: Multi-item sales invoice performance.
- `VW_PURCHASE_SUMMARY`: Vendor order fulfillment metrics.
- `VW_STOCK_MOVEMENTS`: Complete historical stock audit trail.
- `VW_CATEGORY_PERFORMANCE`: High-level executive profitability analytics.

---

## 🎓 ACADEMIC SUBMISSION READY

The project report in [`documentation/project_report.md`](documentation/project_report.md) adheres to postgraduate academic formatting guidelines with editable placeholders for:
- Student Name & Enrollment Number
- Project Supervisor & Guide
- Department and University details
- Submission dates and approval certificates

---

**Developed for**: MCA Postgraduate Project / Advanced Oracle Database Pair Programming.

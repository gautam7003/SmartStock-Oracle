# SmartStock — Inventory Management on Oracle

**Product case study by [Gautam Mishra](https://www.linkedin.com/in/gautam-mishra-pm/) · MCA (AI & ML), Chandigarh University**

SmartStock is an Oracle Database inventory and supply-chain auditing system. It answers the three questions a store or warehouse team asks every day: *What do we have? What is running low? What moved, and why?*

## The problem

Small retailers and warehouses lose money at both ends of inventory: stock-outs lose sales, and overstock ties up cash. When stock records are updated by hand or in disconnected spreadsheets, two people can sell the same last unit, low-stock items are noticed too late, and there is no reliable trail of how quantities changed.

## Who it is for

- Store/warehouse operators who need trustworthy on-hand quantities
- Purchase teams deciding what to reorder, and from which supplier
- Managers who want category performance and inventory value without manual reports

## What I built

- **Atomic multi-item purchases and sales** — header + line-item tables (`PURCHASES`/`PURCHASE_ITEMS`, `SALES`/`SALES_ITEMS`) so a multi-product order succeeds or fails as one transaction
- **Concurrency protection** — row-level locking (`SELECT ... FOR UPDATE`) to prevent overselling and negative inventory when transactions run at the same time
- **Append-only audit ledger** — `STOCK_MOVEMENTS` records every quantity change with its reference transaction and reason
- **Low-stock alerts** — views and a report procedure surface products below their replenishment threshold, with the reorder deficit
- **Analytics views** — product inventory health and margins, sales/purchase summaries, stock-movement history, and category performance
- **PL/SQL package API** — `PKG_SMARTSTOCK` plus procedures/functions for onboarding products, recording purchases/sales, stock reconciliation, current stock, inventory value, product sales/profit, and monthly sales
- **Sample dataset & tests** — seeded categories, suppliers, products, purchases, sales, and movement history, with a 15-scenario SQL test harness in `testing/test_cases.sql`

## Product decisions

- **Rules live in the database** — validations, locking, and audit writes are enforced in Oracle SQL/PL-SQL, so no client can bypass them and corrupt stock.
- **Never overwrite history** — stock changes are appended to a ledger instead of only updating a quantity, because "why is this number what it is?" is the first question in any dispute.
- **Alerts tied to thresholds** — low-stock reporting is built around replenishment thresholds and deficits, which is the information a purchase decision actually needs.
- **Multi-item from day one** — real orders are baskets, not single products, so the schema models line items rather than forcing one product per transaction.

## Metrics I would track next

No business results are claimed for this project. In a live deployment I would measure:

- Stock-out rate and lost-sale incidents per category
- Inventory accuracy: system quantity vs. physical count at reconciliation
- Days of inventory on hand and overstock value, to spot cash locked in slow movers
- Reorder lead time: time from low-stock alert to purchase received
- Audit completeness: % of quantity changes with a ledger entry and reason

## Learnings

- Inventory is a trust product: correctness under concurrency and a complete audit trail matter more than extra features.
- Designing the data model around real workflows (baskets, split supplier orders, reconciliation) prevents painful rewrites later.
- SQL is a product skill — the analytics views are what turn raw transactions into decisions.

## Tech stack

Oracle Database, Oracle SQL, PL/SQL (procedures, functions, triggers, cursors, packages), with project documentation and an ER diagram in `documentation/`.

## Run it

1. Connect to Oracle Database with Oracle SQL Developer (see `installation_guide.md` for schema setup).
2. Run the master deployment script:

```sql
@@00_master_deploy.sql
```

3. Run the test harness:

```sql
SET SERVEROUTPUT ON SIZE UNLIMITED;
@@testing/test_cases.sql
```

## Repository guide

- `database/` — table DDL, constraints, sequences, indexes, sample data
- `plsql/` — procedures, functions, triggers, cursors, `PKG_SMARTSTOCK` package
- `queries/` — basic, join, subquery, aggregate, and analytics queries
- `views/` — reporting views for dashboards
- `testing/` — validation test cases
- `documentation/` — project report and ER diagram

---

Built by Gautam Mishra — MCA (AI & ML), Chandigarh University · [LinkedIn](https://www.linkedin.com/in/gautam-mishra-pm/)


## Licence

MIT — see [LICENSE](LICENSE).

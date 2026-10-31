# SmartStock - Entity-Relationship (ER) Architecture

The **SmartStock Oracle Inventory Management System** is structured across seven main operational entities and two line-item relational tables. The schema enforces strict 3rd Normal Form (3NF) relational design, foreign key referential integrity, and domain check constraints.

```mermaid
erDiagram
    CATEGORIES ||--o{ PRODUCTS : "classifies"
    PRODUCTS ||--|| INVENTORY : "maintains 1:1 stock"
    PRODUCTS ||--o{ PURCHASE_ITEMS : "procured in"
    PRODUCTS ||--o{ SALES_ITEMS : "sold in"
    PRODUCTS ||--o{ STOCK_MOVEMENTS : "tracks audit in"
    SUPPLIERS ||--o{ PURCHASES : "fulfills"
    PURCHASES ||--|{ PURCHASE_ITEMS : "contains"
    SALES ||--|{ SALES_ITEMS : "contains"

    CATEGORIES {
        NUMBER category_id PK
        VARCHAR2 category_name UK
        VARCHAR2 description
        DATE created_date
    }

    SUPPLIERS {
        NUMBER supplier_id PK
        VARCHAR2 supplier_name
        VARCHAR2 contact_person
        VARCHAR2 phone
        VARCHAR2 email UK
        VARCHAR2 address
        VARCHAR2 city
        DATE created_date
    }

    PRODUCTS {
        NUMBER product_id PK
        VARCHAR2 product_name UK
        NUMBER category_id FK
        NUMBER unit_price
        NUMBER unit_cost
        NUMBER reorder_level
        VARCHAR2 product_status
        DATE created_date
    }

    INVENTORY {
        NUMBER inventory_id PK
        NUMBER product_id FK, UK
        NUMBER quantity_available
        DATE last_updated
    }

    PURCHASES {
        NUMBER purchase_id PK
        NUMBER supplier_id FK
        DATE purchase_date
        NUMBER total_amount
        VARCHAR2 purchase_status
    }

    PURCHASE_ITEMS {
        NUMBER purchase_item_id PK
        NUMBER purchase_id FK
        NUMBER product_id FK
        NUMBER quantity
        NUMBER unit_cost
        NUMBER subtotal
    }

    SALES {
        NUMBER sale_id PK
        VARCHAR2 customer_name
        DATE sale_date
        NUMBER total_amount
        VARCHAR2 payment_method
        VARCHAR2 sale_status
    }

    SALES_ITEMS {
        NUMBER sales_item_id PK
        NUMBER sale_id FK
        NUMBER product_id FK
        NUMBER quantity
        NUMBER unit_price
        NUMBER subtotal
    }

    STOCK_MOVEMENTS {
        NUMBER movement_id PK
        NUMBER product_id FK
        VARCHAR2 movement_type
        NUMBER quantity
        NUMBER reference_id
        DATE movement_date
        VARCHAR2 description
    }
```

## Relational Design Notes

1. **1:1 Cardinality between PRODUCTS and INVENTORY**:
   - Every product record in `PRODUCTS` has exactly one corresponding physical on-hand inventory position in `INVENTORY`.
   - Guaranteed by a Unique Foreign Key constraint (`UQ_INVENTORY_PRODUCT`).
2. **Master-Detail Decomposition**:
   - `PURCHASES` (Header) $\rightarrow$ `PURCHASE_ITEMS` (Lines)
   - `SALES` (Header) $\rightarrow$ `SALES_ITEMS` (Lines)
   - Supports atomic multi-item purchasing and basket checkout orders.
3. **Immutable Audit Trail (`STOCK_MOVEMENTS`)**:
   - Every physical stock addition or deduction is tracked as an append-only ledger transaction with reference identifiers (`PURCHASE_ID`, `SALE_ID`, or adjustment reason).

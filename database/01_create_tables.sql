-- ============================================================================
-- SCRIPT: 01_create_tables.sql
-- PROJECT: SmartStock - Oracle Inventory Management System
-- PURPOSE: Core Relational Table Definitions (DDL)
-- COMPATIBILITY: Oracle Database 19c / 21c / 23ai
-- ============================================================================

-- Clean up existing tables if re-running (Reverse dependency order)
BEGIN
    FOR t IN (SELECT table_name FROM user_tables WHERE table_name IN (
        'STOCK_MOVEMENTS', 'SALES_ITEMS', 'PURCHASE_ITEMS', 
        'SALES', 'PURCHASES', 'INVENTORY', 'PRODUCTS', 'CATEGORIES', 'SUPPLIERS'
    )) LOOP
        EXECUTE IMMEDIATE 'DROP TABLE ' || t.table_name || ' CASCADE CONSTRAINTS PURGE';
    END LOOP;
END;
/

-- ----------------------------------------------------------------------------
-- TABLE 1: CATEGORIES
-- Holds product categorization hierarchy
-- ----------------------------------------------------------------------------
CREATE TABLE CATEGORIES (
    CATEGORY_ID     NUMBER(10),
    CATEGORY_NAME   VARCHAR2(100)       NOT NULL,
    DESCRIPTION     VARCHAR2(500),
    CREATED_DATE    DATE DEFAULT SYSDATE NOT NULL
);

COMMENT ON TABLE  CATEGORIES               IS 'Lookup table for product classifications';
COMMENT ON COLUMN CATEGORIES.CATEGORY_ID   IS 'Surrogate Primary Key';
COMMENT ON COLUMN CATEGORIES.CATEGORY_NAME IS 'Unique descriptive name of category';
COMMENT ON COLUMN CATEGORIES.DESCRIPTION   IS 'Detailed scope of products under category';
COMMENT ON COLUMN CATEGORIES.CREATED_DATE  IS 'Timestamp of category definition';

-- ----------------------------------------------------------------------------
-- TABLE 2: SUPPLIERS
-- Holds authorized vendor & supplier master data
-- ----------------------------------------------------------------------------
CREATE TABLE SUPPLIERS (
    SUPPLIER_ID     NUMBER(10),
    SUPPLIER_NAME   VARCHAR2(150)       NOT NULL,
    CONTACT_PERSON  VARCHAR2(100),
    PHONE           VARCHAR2(25),
    EMAIL           VARCHAR2(100),
    ADDRESS         VARCHAR2(255),
    CITY            VARCHAR2(100),
    CREATED_DATE    DATE DEFAULT SYSDATE NOT NULL
);

COMMENT ON TABLE  SUPPLIERS                IS 'Master repository of procurement vendors';
COMMENT ON COLUMN SUPPLIERS.SUPPLIER_ID    IS 'Surrogate Primary Key';
COMMENT ON COLUMN SUPPLIERS.SUPPLIER_NAME  IS 'Registered corporate name of vendor';
COMMENT ON COLUMN SUPPLIERS.CONTACT_PERSON IS 'Account representative or manager';
COMMENT ON COLUMN SUPPLIERS.PHONE          IS 'Contact telephone or mobile number';
COMMENT ON COLUMN SUPPLIERS.EMAIL          IS 'Official communication email address';
COMMENT ON COLUMN SUPPLIERS.ADDRESS        IS 'Vendor operational address';
COMMENT ON COLUMN SUPPLIERS.CITY           IS 'Base operating city';

-- ----------------------------------------------------------------------------
-- TABLE 3: PRODUCTS
-- Catalog of goods managed within inventory
-- ----------------------------------------------------------------------------
CREATE TABLE PRODUCTS (
    PRODUCT_ID      NUMBER(10),
    PRODUCT_NAME    VARCHAR2(150)       NOT NULL,
    CATEGORY_ID     NUMBER(10)          NOT NULL,
    UNIT_PRICE      NUMBER(12, 2)       NOT NULL,
    UNIT_COST       NUMBER(12, 2)       NOT NULL,
    REORDER_LEVEL   NUMBER(8) DEFAULT 10 NOT NULL,
    PRODUCT_STATUS  VARCHAR2(20) DEFAULT 'ACTIVE' NOT NULL,
    CREATED_DATE    DATE DEFAULT SYSDATE NOT NULL
);

COMMENT ON TABLE  PRODUCTS                IS 'Master product inventory definitions';
COMMENT ON COLUMN PRODUCTS.PRODUCT_ID     IS 'Surrogate Primary Key';
COMMENT ON COLUMN PRODUCTS.PRODUCT_NAME   IS 'Commercial product title';
COMMENT ON COLUMN PRODUCTS.CATEGORY_ID    IS 'FK referencing CATEGORIES table';
COMMENT ON COLUMN PRODUCTS.UNIT_PRICE     IS 'Standard retail selling price';
COMMENT ON COLUMN PRODUCTS.UNIT_COST      IS 'Standard procurement unit acquisition cost';
COMMENT ON COLUMN PRODUCTS.REORDER_LEVEL  IS 'Threshold quantity below which restocking is flagged';
COMMENT ON COLUMN PRODUCTS.PRODUCT_STATUS IS 'Product state: ACTIVE, INACTIVE, DISCONTINUED';

-- ----------------------------------------------------------------------------
-- TABLE 4: INVENTORY
-- Live on-hand stock position per product (1:1 with PRODUCTS)
-- ----------------------------------------------------------------------------
CREATE TABLE INVENTORY (
    INVENTORY_ID       NUMBER(10),
    PRODUCT_ID         NUMBER(10)          NOT NULL,
    QUANTITY_AVAILABLE NUMBER(10) DEFAULT 0 NOT NULL,
    LAST_UPDATED       DATE DEFAULT SYSDATE NOT NULL
);

COMMENT ON TABLE  INVENTORY                    IS 'Live single-point-of-truth stock balance per item';
COMMENT ON COLUMN INVENTORY.INVENTORY_ID       IS 'Surrogate Primary Key';
COMMENT ON COLUMN INVENTORY.PRODUCT_ID         IS 'FK referencing PRODUCTS (Unique 1:1)';
COMMENT ON COLUMN INVENTORY.QUANTITY_AVAILABLE IS 'Current on-hand physical stock quantity';
COMMENT ON COLUMN INVENTORY.LAST_UPDATED       IS 'Audit timestamp of most recent stock adjustment';

-- ----------------------------------------------------------------------------
-- TABLE 5: PURCHASES
-- Procurement header records representing vendor inbound purchase orders
-- ----------------------------------------------------------------------------
CREATE TABLE PURCHASES (
    PURCHASE_ID     NUMBER(10),
    SUPPLIER_ID     NUMBER(10)          NOT NULL,
    PURCHASE_DATE   DATE DEFAULT SYSDATE NOT NULL,
    TOTAL_AMOUNT    NUMBER(14, 2) DEFAULT 0 NOT NULL,
    PURCHASE_STATUS VARCHAR2(20) DEFAULT 'COMPLETED' NOT NULL
);

COMMENT ON TABLE  PURCHASES                 IS 'Inbound purchase order header records';
COMMENT ON COLUMN PURCHASES.PURCHASE_ID     IS 'Surrogate Primary Key';
COMMENT ON COLUMN PURCHASES.SUPPLIER_ID     IS 'FK referencing SUPPLIERS';
COMMENT ON COLUMN PURCHASES.PURCHASE_DATE   IS 'Transaction invoice timestamp';
COMMENT ON COLUMN PURCHASES.TOTAL_AMOUNT    IS 'Calculated aggregate monetary value of purchase order';
COMMENT ON COLUMN PURCHASES.PURCHASE_STATUS IS 'Status: PENDING, COMPLETED, CANCELLED';

-- ----------------------------------------------------------------------------
-- TABLE 6: PURCHASE_ITEMS
-- Procurement line item details for multiple products per purchase
-- ----------------------------------------------------------------------------
CREATE TABLE PURCHASE_ITEMS (
    PURCHASE_ITEM_ID NUMBER(10),
    PURCHASE_ID      NUMBER(10)          NOT NULL,
    PRODUCT_ID       NUMBER(10)          NOT NULL,
    QUANTITY         NUMBER(8)           NOT NULL,
    UNIT_COST        NUMBER(12, 2)       NOT NULL,
    SUBTOTAL         NUMBER(14, 2)       NOT NULL
);

COMMENT ON TABLE  PURCHASE_ITEMS                  IS 'Line-item breakdown of purchase orders';
COMMENT ON COLUMN PURCHASE_ITEMS.PURCHASE_ITEM_ID IS 'Surrogate Primary Key';
COMMENT ON COLUMN PURCHASE_ITEMS.PURCHASE_ID      IS 'FK referencing PURCHASES header';
COMMENT ON COLUMN PURCHASE_ITEMS.PRODUCT_ID       IS 'FK referencing PRODUCTS';
COMMENT ON COLUMN PURCHASE_ITEMS.QUANTITY         IS 'Quantity delivered/ordered';
COMMENT ON COLUMN PURCHASE_ITEMS.UNIT_COST        IS 'Negotiated unit acquisition cost';
COMMENT ON COLUMN PURCHASE_ITEMS.SUBTOTAL         IS 'Computed line price (QUANTITY * UNIT_COST)';

-- ----------------------------------------------------------------------------
-- TABLE 7: SALES
-- Customer outbound sales order header records
-- ----------------------------------------------------------------------------
CREATE TABLE SALES (
    SALE_ID        NUMBER(10),
    CUSTOMER_NAME  VARCHAR2(150)       NOT NULL,
    SALE_DATE      DATE DEFAULT SYSDATE NOT NULL,
    TOTAL_AMOUNT   NUMBER(14, 2) DEFAULT 0 NOT NULL,
    PAYMENT_METHOD VARCHAR2(50) DEFAULT 'CASH' NOT NULL,
    SALE_STATUS    VARCHAR2(20) DEFAULT 'COMPLETED' NOT NULL
);

COMMENT ON TABLE  SALES                IS 'Outbound sales invoice headers';
COMMENT ON COLUMN SALES.SALE_ID        IS 'Surrogate Primary Key';
COMMENT ON COLUMN SALES.CUSTOMER_NAME  IS 'Client or customer identifier/name';
COMMENT ON COLUMN SALES.SALE_DATE      IS 'Transaction execution date';
COMMENT ON COLUMN SALES.TOTAL_AMOUNT   IS 'Grand total billed for the invoice';
COMMENT ON COLUMN SALES.PAYMENT_METHOD IS 'Payment channel: CASH, CREDIT_CARD, UPI, BANK_TRANSFER';
COMMENT ON COLUMN SALES.SALE_STATUS    IS 'Status: PENDING, COMPLETED, CANCELLED';

-- ----------------------------------------------------------------------------
-- TABLE 8: SALES_ITEMS
-- Outbound sales line items (multi-product customer cart)
-- ----------------------------------------------------------------------------
CREATE TABLE SALES_ITEMS (
    SALES_ITEM_ID NUMBER(10),
    SALE_ID       NUMBER(10)          NOT NULL,
    PRODUCT_ID    NUMBER(10)          NOT NULL,
    QUANTITY      NUMBER(8)           NOT NULL,
    UNIT_PRICE    NUMBER(12, 2)       NOT NULL,
    SUBTOTAL      NUMBER(14, 2)       NOT NULL
);

COMMENT ON TABLE  SALES_ITEMS               IS 'Line-item detail of sales invoices';
COMMENT ON COLUMN SALES_ITEMS.SALES_ITEM_ID IS 'Surrogate Primary Key';
COMMENT ON COLUMN SALES_ITEMS.SALE_ID       IS 'FK referencing SALES header';
COMMENT ON COLUMN SALES_ITEMS.PRODUCT_ID    IS 'FK referencing PRODUCTS';
COMMENT ON COLUMN SALES_ITEMS.QUANTITY      IS 'Quantity sold';
COMMENT ON COLUMN SALES_ITEMS.UNIT_PRICE    IS 'Agreed unit retail price at transaction moment';
COMMENT ON COLUMN SALES_ITEMS.SUBTOTAL      IS 'Line subtotal (QUANTITY * UNIT_PRICE)';

-- ----------------------------------------------------------------------------
-- TABLE 9: STOCK_MOVEMENTS
-- Immutable historical audit ledger tracking all inbound/outbound adjustments
-- ----------------------------------------------------------------------------
CREATE TABLE STOCK_MOVEMENTS (
    MOVEMENT_ID   NUMBER(10),
    PRODUCT_ID    NUMBER(10)          NOT NULL,
    MOVEMENT_TYPE VARCHAR2(20)        NOT NULL,
    QUANTITY      NUMBER(8)           NOT NULL,
    REFERENCE_ID  NUMBER(10),
    MOVEMENT_DATE DATE DEFAULT SYSDATE NOT NULL,
    DESCRIPTION   VARCHAR2(255)
);

COMMENT ON TABLE  STOCK_MOVEMENTS               IS 'Append-only audit trail of stock modifications';
COMMENT ON COLUMN STOCK_MOVEMENTS.MOVEMENT_ID   IS 'Surrogate Primary Key';
COMMENT ON COLUMN STOCK_MOVEMENTS.PRODUCT_ID    IS 'FK referencing PRODUCTS';
COMMENT ON COLUMN STOCK_MOVEMENTS.MOVEMENT_TYPE IS 'Movement direction: PURCHASE, SALE, ADJUSTMENT, RETURN';
COMMENT ON COLUMN STOCK_MOVEMENTS.QUANTITY      IS 'Impact quantity (always positive value in movement unit)';
COMMENT ON COLUMN STOCK_MOVEMENTS.REFERENCE_ID  IS 'Associated Purchase_ID, Sale_ID, or Audit ref';
COMMENT ON COLUMN STOCK_MOVEMENTS.MOVEMENT_DATE IS 'Timestamp of physical ledger adjustment';
COMMENT ON COLUMN STOCK_MOVEMENTS.DESCRIPTION   IS 'Contextual justification or origin description';

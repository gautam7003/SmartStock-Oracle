-- ============================================================================
-- SCRIPT: 03_sequences.sql
-- PROJECT: SmartStock - Oracle Inventory Management System
-- PURPOSE: Oracle Sequences for Primary Key surrogate generation
-- COMPATIBILITY: Oracle Database 19c / 21c / 23ai
-- ============================================================================

-- Clean up existing sequences if present
BEGIN
    FOR s IN (SELECT sequence_name FROM user_sequences WHERE sequence_name IN (
        'SEQ_CATEGORY_ID', 'SEQ_SUPPLIER_ID', 'SEQ_PRODUCT_ID', 
        'SEQ_INVENTORY_ID', 'SEQ_PURCHASE_ID', 'SEQ_PURCHASE_ITEM_ID', 
        'SEQ_SALE_ID', 'SEQ_SALES_ITEM_ID', 'SEQ_MOVEMENT_ID'
    )) LOOP
        EXECUTE IMMEDIATE 'DROP SEQUENCE ' || s.sequence_name;
    END LOOP;
END;
/

-- 1. Sequence for CATEGORIES
CREATE SEQUENCE SEQ_CATEGORY_ID
    START WITH 1
    INCREMENT BY 1
    NOCACHE
    NOCYCLE;

-- 2. Sequence for SUPPLIERS
CREATE SEQUENCE SEQ_SUPPLIER_ID
    START WITH 1
    INCREMENT BY 1
    NOCACHE
    NOCYCLE;

-- 3. Sequence for PRODUCTS
CREATE SEQUENCE SEQ_PRODUCT_ID
    START WITH 1
    INCREMENT BY 1
    NOCACHE
    NOCYCLE;

-- 4. Sequence for INVENTORY
CREATE SEQUENCE SEQ_INVENTORY_ID
    START WITH 1
    INCREMENT BY 1
    NOCACHE
    NOCYCLE;

-- 5. Sequence for PURCHASES
CREATE SEQUENCE SEQ_PURCHASE_ID
    START WITH 1001
    INCREMENT BY 1
    NOCACHE
    NOCYCLE;

-- 6. Sequence for PURCHASE_ITEMS
CREATE SEQUENCE SEQ_PURCHASE_ITEM_ID
    START WITH 5001
    INCREMENT BY 1
    NOCACHE
    NOCYCLE;

-- 7. Sequence for SALES
CREATE SEQUENCE SEQ_SALE_ID
    START WITH 2001
    INCREMENT BY 1
    NOCACHE
    NOCYCLE;

-- 8. Sequence for SALES_ITEMS
CREATE SEQUENCE SEQ_SALES_ITEM_ID
    START WITH 6001
    INCREMENT BY 1
    NOCACHE
    NOCYCLE;

-- 9. Sequence for STOCK_MOVEMENTS
CREATE SEQUENCE SEQ_MOVEMENT_ID
    START WITH 10001
    INCREMENT BY 1
    NOCACHE
    NOCYCLE;

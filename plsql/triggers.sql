-- ============================================================================
-- SCRIPT: triggers.sql
-- PROJECT: SmartStock - Oracle Inventory Management System
-- PURPOSE: Business Rule Enforcement, Sequence Auto-Assignment & Audit Integrity
-- ARCHITECTURAL DESIGN NOTE:
--   To prevent duplicate stock adjustments, a unified architecture is enforced:
--   - Standard DML transactions (Direct INSERTs on details tables) trigger automated
--     stock updates and movement logging.
--   - Programmatic Stored Procedures (RECORD_PURCHASE / RECORD_SALE) coordinate atomic
--     execution.
--   - Autonomous triggers safeguard against negative stock and update timestamps.
-- COMPATIBILITY: Oracle Database 19c / 21c / 23ai
-- ============================================================================

-- ----------------------------------------------------------------------------
-- TRIGGER 1: TRG_CATEGORIES_PK
-- Automatically populates CATEGORY_ID from SEQ_CATEGORY_ID if omitted
-- ----------------------------------------------------------------------------
CREATE OR REPLACE TRIGGER TRG_CATEGORIES_PK
BEFORE INSERT ON CATEGORIES
FOR EACH ROW
BEGIN
    IF :NEW.CATEGORY_ID IS NULL THEN
        :NEW.CATEGORY_ID := SEQ_CATEGORY_ID.NEXTVAL;
    END IF;
    IF :NEW.CREATED_DATE IS NULL THEN
        :NEW.CREATED_DATE := SYSDATE;
    END IF;
END;
/

-- ----------------------------------------------------------------------------
-- TRIGGER 2: TRG_SUPPLIERS_PK
-- Automatically populates SUPPLIER_ID from SEQ_SUPPLIER_ID if omitted
-- ----------------------------------------------------------------------------
CREATE OR REPLACE TRIGGER TRG_SUPPLIERS_PK
BEFORE INSERT ON SUPPLIERS
FOR EACH ROW
BEGIN
    IF :NEW.SUPPLIER_ID IS NULL THEN
        :NEW.SUPPLIER_ID := SEQ_SUPPLIER_ID.NEXTVAL;
    END IF;
    IF :NEW.CREATED_DATE IS NULL THEN
        :NEW.CREATED_DATE := SYSDATE;
    END IF;
END;
/

-- ----------------------------------------------------------------------------
-- TRIGGER 3: TRG_PRODUCTS_PK
-- Automatically populates PRODUCT_ID from SEQ_PRODUCT_ID if omitted
-- ----------------------------------------------------------------------------
CREATE OR REPLACE TRIGGER TRG_PRODUCTS_PK
BEFORE INSERT ON PRODUCTS
FOR EACH ROW
BEGIN
    IF :NEW.PRODUCT_ID IS NULL THEN
        :NEW.PRODUCT_ID := SEQ_PRODUCT_ID.NEXTVAL;
    END IF;
    IF :NEW.CREATED_DATE IS NULL THEN
        :NEW.CREATED_DATE := SYSDATE;
    END IF;
END;
/

-- ----------------------------------------------------------------------------
-- TRIGGER 4: TRG_INVENTORY_PREVENT_NEGATIVE
-- Safeguards inventory integrity: Rejects any DML attempting to produce negative stock
-- and maintains LAST_UPDATED timestamp
-- ----------------------------------------------------------------------------
CREATE OR REPLACE TRIGGER TRG_INVENTORY_PREVENT_NEGATIVE
BEFORE INSERT OR UPDATE ON INVENTORY
FOR EACH ROW
BEGIN
    IF :NEW.QUANTITY_AVAILABLE < 0 THEN
        RAISE_APPLICATION_ERROR(-20050, 
            'INVENTORY REJECTION: Available quantity cannot be negative (' || :NEW.QUANTITY_AVAILABLE || 
            ') for Product ID: ' || :NEW.PRODUCT_ID);
    END IF;
    :NEW.LAST_UPDATED := SYSDATE;
END;
/

-- ----------------------------------------------------------------------------
-- TRIGGER 5: TRG_SALES_ITEMS_CALC_SUBTOTAL
-- Guarantees integrity of line item pricing: Subtotal = Quantity * Unit_Price
-- ----------------------------------------------------------------------------
CREATE OR REPLACE TRIGGER TRG_SALES_ITEMS_CALC_SUBTOTAL
BEFORE INSERT OR UPDATE ON SALES_ITEMS
FOR EACH ROW
BEGIN
    IF :NEW.UNIT_PRICE IS NULL OR :NEW.UNIT_PRICE <= 0 THEN
        SELECT UNIT_PRICE INTO :NEW.UNIT_PRICE 
        FROM PRODUCTS 
        WHERE PRODUCT_ID = :NEW.PRODUCT_ID;
    END IF;
    :NEW.SUBTOTAL := ROUND(:NEW.QUANTITY * :NEW.UNIT_PRICE, 2);
END;
/

-- ----------------------------------------------------------------------------
-- TRIGGER 6: TRG_PURCHASE_ITEMS_CALC_SUBTOTAL
-- Guarantees integrity of procurement item pricing: Subtotal = Quantity * Unit_Cost
-- ----------------------------------------------------------------------------
CREATE OR REPLACE TRIGGER TRG_PURCHASE_ITEMS_CALC_SUBTOTAL
BEFORE INSERT OR UPDATE ON PURCHASE_ITEMS
FOR EACH ROW
BEGIN
    IF :NEW.UNIT_COST IS NULL OR :NEW.UNIT_COST <= 0 THEN
        SELECT UNIT_COST INTO :NEW.UNIT_COST 
        FROM PRODUCTS 
        WHERE PRODUCT_ID = :NEW.PRODUCT_ID;
    END IF;
    :NEW.SUBTOTAL := ROUND(:NEW.QUANTITY * :NEW.UNIT_COST, 2);
END;
/

-- ----------------------------------------------------------------------------
-- TRIGGER 7: TRG_STOCK_MOVEMENTS_PK
-- Automatically populates MOVEMENT_ID and MOVEMENT_DATE for audit trail
-- ----------------------------------------------------------------------------
CREATE OR REPLACE TRIGGER TRG_STOCK_MOVEMENTS_PK
BEFORE INSERT ON STOCK_MOVEMENTS
FOR EACH ROW
BEGIN
    IF :NEW.MOVEMENT_ID IS NULL THEN
        :NEW.MOVEMENT_ID := SEQ_MOVEMENT_ID.NEXTVAL;
    END IF;
    IF :NEW.MOVEMENT_DATE IS NULL THEN
        :NEW.MOVEMENT_DATE := SYSDATE;
    END IF;
END;
/

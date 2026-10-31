-- ============================================================================
-- SCRIPT: packages.sql
-- PROJECT: SmartStock - Oracle Inventory Management System
-- PURPOSE: Unified PL/SQL Package (PKG_SMARTSTOCK)
-- CONTENTS:
--   1. Package Specification (Public API definitions)
--   2. Package Body (Implementation & Private Helpers)
-- COMPATIBILITY: Oracle Database 19c / 21c / 23ai
-- ============================================================================

-- ============================================================================
-- 1. PACKAGE SPECIFICATION: PKG_SMARTSTOCK
-- ============================================================================
CREATE OR REPLACE PACKAGE PKG_SMARTSTOCK AS

    -- Public Types
    TYPE T_PROD_SUMMARY_REC IS RECORD (
        product_id         PRODUCTS.PRODUCT_ID%TYPE,
        product_name       PRODUCTS.PRODUCT_NAME%TYPE,
        category_name      CATEGORIES.CATEGORY_NAME%TYPE,
        stock_available    INVENTORY.QUANTITY_AVAILABLE%TYPE,
        reorder_level      PRODUCTS.REORDER_LEVEL%TYPE,
        unit_price         PRODUCTS.UNIT_PRICE%TYPE,
        unit_cost          PRODUCTS.UNIT_COST%TYPE
    );
    TYPE T_PROD_SUMMARY_CUR IS REF CURSOR RETURN T_PROD_SUMMARY_REC;

    -- Product Management Procedures & Functions
    PROCEDURE ADD_NEW_PRODUCT (
        p_name          IN  PRODUCTS.PRODUCT_NAME%TYPE,
        p_cat_id        IN  PRODUCTS.CATEGORY_ID%TYPE,
        p_price         IN  PRODUCTS.UNIT_PRICE%TYPE,
        p_cost          IN  PRODUCTS.UNIT_COST%TYPE,
        p_reorder       IN  PRODUCTS.REORDER_LEVEL%TYPE,
        p_initial_stock IN  NUMBER DEFAULT 0,
        o_prod_id       OUT PRODUCTS.PRODUCT_ID%TYPE
    );

    PROCEDURE UPDATE_PRODUCT_PRICING (
        p_product_id    IN PRODUCTS.PRODUCT_ID%TYPE,
        p_new_price     IN PRODUCTS.UNIT_PRICE%TYPE,
        p_new_cost      IN PRODUCTS.UNIT_COST%TYPE
    );

    -- Procurement Processing
    PROCEDURE PROCESS_PURCHASE (
        p_supplier_id   IN  PURCHASES.SUPPLIER_ID%TYPE,
        p_items         IN  T_ITEM_LIST,
        o_purchase_id   OUT PURCHASES.PURCHASE_ID%TYPE,
        o_total_amount  OUT PURCHASES.TOTAL_AMOUNT%TYPE
    );

    -- Sales Processing
    PROCEDURE PROCESS_SALE (
        p_customer_name IN  SALES.CUSTOMER_NAME%TYPE,
        p_payment_mode  IN  SALES.PAYMENT_METHOD%TYPE,
        p_items         IN  T_ITEM_LIST,
        o_sale_id       OUT SALES.SALE_ID%TYPE,
        o_total_amount  OUT SALES.TOTAL_AMOUNT%TYPE
    );

    -- Stock Management & Auditing
    PROCEDURE ADJUST_STOCK_MANUAL (
        p_product_id    IN INVENTORY.PRODUCT_ID%TYPE,
        p_new_stock     IN INVENTORY.QUANTITY_AVAILABLE%TYPE,
        p_reason        IN VARCHAR2
    );

    -- Inventory & Low Stock Reporting
    PROCEDURE RUN_LOW_STOCK_ALERT;

    FUNCTION GET_STOCK_BALANCE (
        p_product_id    IN PRODUCTS.PRODUCT_ID%TYPE
    ) RETURN NUMBER;

    FUNCTION GET_TOTAL_STOCK_VALUE (
        p_mode          IN VARCHAR2 DEFAULT 'RETAIL'
    ) RETURN NUMBER;

    FUNCTION GET_PRODUCT_PROFITABILITY (
        p_product_id    IN PRODUCTS.PRODUCT_ID%TYPE
    ) RETURN NUMBER;

END PKG_SMARTSTOCK;
/

-- ============================================================================
-- 2. PACKAGE BODY: PKG_SMARTSTOCK
-- ============================================================================
CREATE OR REPLACE PACKAGE BODY PKG_SMARTSTOCK AS

    -- Private Helper: Verify if product exists
    FUNCTION PRODUCT_EXISTS (p_id IN NUMBER) RETURN BOOLEAN IS
        v_count NUMBER;
    BEGIN
        SELECT COUNT(*) INTO v_count FROM PRODUCTS WHERE PRODUCT_ID = p_id;
        RETURN (v_count > 0);
    END PRODUCT_EXISTS;

    -- ------------------------------------------------------------------------
    -- Procedure: ADD_NEW_PRODUCT
    -- ------------------------------------------------------------------------
    PROCEDURE ADD_NEW_PRODUCT (
        p_name          IN  PRODUCTS.PRODUCT_NAME%TYPE,
        p_cat_id        IN  PRODUCTS.CATEGORY_ID%TYPE,
        p_price         IN  PRODUCTS.UNIT_PRICE%TYPE,
        p_cost          IN  PRODUCTS.UNIT_COST%TYPE,
        p_reorder       IN  PRODUCTS.REORDER_LEVEL%TYPE,
        p_initial_stock IN  NUMBER DEFAULT 0,
        o_prod_id       OUT PRODUCTS.PRODUCT_ID%TYPE
    ) IS
    BEGIN
        ADD_PRODUCT(
            p_product_name  => p_name,
            p_category_id   => p_cat_id,
            p_unit_price    => p_price,
            p_unit_cost     => p_cost,
            p_reorder_level => p_reorder,
            p_initial_stock => p_initial_stock,
            o_product_id    => o_prod_id
        );
    END ADD_NEW_PRODUCT;

    -- ------------------------------------------------------------------------
    -- Procedure: UPDATE_PRODUCT_PRICING
    -- ------------------------------------------------------------------------
    PROCEDURE UPDATE_PRODUCT_PRICING (
        p_product_id    IN PRODUCTS.PRODUCT_ID%TYPE,
        p_new_price     IN PRODUCTS.UNIT_PRICE%TYPE,
        p_new_cost      IN PRODUCTS.UNIT_COST%TYPE
    ) IS
    BEGIN
        IF NOT PRODUCT_EXISTS(p_product_id) THEN
            RAISE_APPLICATION_ERROR(-20101, 'Product ID ' || p_product_id || ' does not exist.');
        END IF;

        IF p_new_price < 0 OR p_new_cost < 0 THEN
            RAISE_APPLICATION_ERROR(-20102, 'Price and Cost must be non-negative.');
        END IF;

        UPDATE PRODUCTS
        SET UNIT_PRICE = p_new_price,
            UNIT_COST  = p_new_cost
        WHERE PRODUCT_ID = p_product_id;

        COMMIT;
        DBMS_OUTPUT.PUT_LINE('Pricing updated successfully for Product #' || p_product_id);
    EXCEPTION
        WHEN OTHERS THEN
            ROLLBACK;
            RAISE;
    END UPDATE_PRODUCT_PRICING;

    -- ------------------------------------------------------------------------
    -- Procedure: PROCESS_PURCHASE
    -- ------------------------------------------------------------------------
    PROCEDURE PROCESS_PURCHASE (
        p_supplier_id   IN  PURCHASES.SUPPLIER_ID%TYPE,
        p_items         IN  T_ITEM_LIST,
        o_purchase_id   OUT PURCHASES.PURCHASE_ID%TYPE,
        o_total_amount  OUT PURCHASES.TOTAL_AMOUNT%TYPE
    ) IS
    BEGIN
        RECORD_PURCHASE(
            p_supplier_id  => p_supplier_id,
            p_items        => p_items,
            o_purchase_id  => o_purchase_id,
            o_total_amount => o_total_amount
        );
    END PROCESS_PURCHASE;

    -- ------------------------------------------------------------------------
    -- Procedure: PROCESS_SALE
    -- ------------------------------------------------------------------------
    PROCEDURE PROCESS_SALE (
        p_customer_name IN  SALES.CUSTOMER_NAME%TYPE,
        p_payment_mode  IN  SALES.PAYMENT_METHOD%TYPE,
        p_items         IN  T_ITEM_LIST,
        o_sale_id       OUT SALES.SALE_ID%TYPE,
        o_total_amount  OUT SALES.TOTAL_AMOUNT%TYPE
    ) IS
    BEGIN
        RECORD_SALE(
            p_customer_name  => p_customer_name,
            p_payment_method => p_payment_mode,
            p_items          => p_items,
            o_sale_id        => o_sale_id,
            o_total_amount   => o_total_amount
        );
    END PROCESS_SALE;

    -- ------------------------------------------------------------------------
    -- Procedure: ADJUST_STOCK_MANUAL
    -- ------------------------------------------------------------------------
    PROCEDURE ADJUST_STOCK_MANUAL (
        p_product_id    IN INVENTORY.PRODUCT_ID%TYPE,
        p_new_stock     IN INVENTORY.QUANTITY_AVAILABLE%TYPE,
        p_reason        IN VARCHAR2
    ) IS
    BEGIN
        UPDATE_STOCK(
            p_product_id   => p_product_id,
            p_new_quantity => p_new_stock,
            p_reason       => p_reason
        );
    END ADJUST_STOCK_MANUAL;

    -- ------------------------------------------------------------------------
    -- Procedure: RUN_LOW_STOCK_ALERT
    -- ------------------------------------------------------------------------
    PROCEDURE RUN_LOW_STOCK_ALERT IS
    BEGIN
        GENERATE_LOW_STOCK_REPORT;
    END RUN_LOW_STOCK_ALERT;

    -- ------------------------------------------------------------------------
    -- Function: GET_STOCK_BALANCE
    -- ------------------------------------------------------------------------
    FUNCTION GET_STOCK_BALANCE (
        p_product_id    IN PRODUCTS.PRODUCT_ID%TYPE
    ) RETURN NUMBER IS
    BEGIN
        RETURN GET_CURRENT_STOCK(p_product_id);
    END GET_STOCK_BALANCE;

    -- ------------------------------------------------------------------------
    -- Function: GET_TOTAL_STOCK_VALUE
    -- ------------------------------------------------------------------------
    FUNCTION GET_TOTAL_STOCK_VALUE (
        p_mode          IN VARCHAR2 DEFAULT 'RETAIL'
    ) RETURN NUMBER IS
    BEGIN
        RETURN GET_TOTAL_INVENTORY_VALUE(p_mode);
    END GET_TOTAL_STOCK_VALUE;

    -- ------------------------------------------------------------------------
    -- Function: GET_PRODUCT_PROFITABILITY
    -- ------------------------------------------------------------------------
    FUNCTION GET_PRODUCT_PROFITABILITY (
        p_product_id    IN PRODUCTS.PRODUCT_ID%TYPE
    ) RETURN NUMBER IS
    BEGIN
        RETURN GET_PRODUCT_PROFIT(p_product_id);
    END GET_PRODUCT_PROFITABILITY;

END PKG_SMARTSTOCK;
/

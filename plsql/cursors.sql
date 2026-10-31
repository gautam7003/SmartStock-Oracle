-- ============================================================================
-- SCRIPT: cursors.sql
-- PROJECT: SmartStock - Oracle Inventory Management System
-- PURPOSE: Advanced Demonstrations of Explicit Cursors, Cursor FOR Loops,
--          and Parameterized Cursors
-- COMPATIBILITY: Oracle Database 19c / 21c / 23ai
-- ============================================================================

SET SERVEROUTPUT ON SIZE UNLIMITED;

-- ============================================================================
-- DEMONSTRATION 1: EXPLICIT CURSOR (OPEN, FETCH, %FOUND, CLOSE)
-- Purpose: Complete Product Inventory Valuation and Operational Status Report
-- ============================================================================
CREATE OR REPLACE PROCEDURE DEMO_EXPLICIT_CURSOR_INVENTORY
AS
    -- 1. Explicit Cursor Declaration
    CURSOR cur_inv IS
        SELECT 
            p.PRODUCT_ID,
            p.PRODUCT_NAME,
            c.CATEGORY_NAME,
            i.QUANTITY_AVAILABLE,
            p.UNIT_COST,
            p.UNIT_PRICE,
            (i.QUANTITY_AVAILABLE * p.UNIT_COST) AS COST_VALUATION,
            (i.QUANTITY_AVAILABLE * p.UNIT_PRICE) AS RETAIL_VALUATION
        FROM INVENTORY i
        JOIN PRODUCTS p ON i.PRODUCT_ID = p.PRODUCT_ID
        JOIN CATEGORIES c ON p.CATEGORY_ID = c.CATEGORY_ID
        ORDER BY COST_VALUATION DESC;

    -- Record variable matching cursor structure
    v_rec cur_inv%ROWTYPE;
    v_total_cost NUMBER(16, 2) := 0;
    v_total_retail NUMBER(16, 2) := 0;
    v_count NUMBER := 0;
BEGIN
    DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------------------------------');
    DBMS_OUTPUT.PUT_LINE(' DEMO 1: EXPLICIT CURSOR - PRODUCT INVENTORY VALUATION REPORT');
    DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------------------------------');
    DBMS_OUTPUT.PUT_LINE(
        RPAD('ID', 5) || 
        RPAD('PRODUCT NAME', 32) || 
        RPAD('CATEGORY', 22) || 
        RPAD('STOCK', 8) || 
        RPAD('COST VAL', 14) || 
        'RETAIL VAL'
    );
    DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------------------------------');

    -- 2. Open Cursor
    OPEN cur_inv;

    -- 3. Loop and Fetch
    LOOP
        FETCH cur_inv INTO v_rec;
        EXIT WHEN cur_inv%NOTFOUND;

        v_count := v_count + 1;
        v_total_cost := v_total_cost + v_rec.COST_VALUATION;
        v_total_retail := v_total_retail + v_rec.RETAIL_VALUATION;

        DBMS_OUTPUT.PUT_LINE(
            RPAD(TO_CHAR(v_rec.PRODUCT_ID), 5) ||
            RPAD(SUBSTR(v_rec.PRODUCT_NAME, 1, 30), 32) ||
            RPAD(SUBSTR(v_rec.CATEGORY_NAME, 1, 20), 22) ||
            RPAD(TO_CHAR(v_rec.QUANTITY_AVAILABLE), 8) ||
            RPAD(TO_CHAR(v_rec.COST_VALUATION, 'FM999,99,990.00'), 14) ||
            TO_CHAR(v_rec.RETAIL_VALUATION, 'FM999,99,990.00')
        );
    END LOOP;

    -- 4. Close Cursor
    CLOSE cur_inv;

    DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------------------------------');
    DBMS_OUTPUT.PUT_LINE('Total Products Evaluated: ' || v_count);
    DBMS_OUTPUT.PUT_LINE('Total Warehouse Cost Basis:   INR ' || TO_CHAR(v_total_cost, 'FM99,99,99,990.00'));
    DBMS_OUTPUT.PUT_LINE('Total Warehouse Retail Value: INR ' || TO_CHAR(v_total_retail, 'FM99,99,99,990.00'));
    DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------------------------------');
END DEMO_EXPLICIT_CURSOR_INVENTORY;
/

-- ============================================================================
-- DEMONSTRATION 2: CURSOR FOR LOOP
-- Purpose: Low-Stock Product Listing with Automatic Restock Recommendation
-- ============================================================================
CREATE OR REPLACE PROCEDURE DEMO_CURSOR_FOR_LOOP_LOW_STOCK
AS
    -- Cursor Declaration
    CURSOR cur_low_stock IS
        SELECT 
            p.PRODUCT_ID,
            p.PRODUCT_NAME,
            i.QUANTITY_AVAILABLE,
            p.REORDER_LEVEL,
            (p.REORDER_LEVEL - i.QUANTITY_AVAILABLE) AS DEFICIT,
            (p.REORDER_LEVEL * 2 - i.QUANTITY_AVAILABLE) AS RECOMMENDED_ORDER_QTY,
            p.UNIT_COST,
            ((p.REORDER_LEVEL * 2 - i.QUANTITY_AVAILABLE) * p.UNIT_COST) AS ESTIMATED_COST
        FROM INVENTORY i
        JOIN PRODUCTS p ON i.PRODUCT_ID = p.PRODUCT_ID
        WHERE i.QUANTITY_AVAILABLE <= p.REORDER_LEVEL
        ORDER BY i.QUANTITY_AVAILABLE ASC;

    v_counter NUMBER := 0;
BEGIN
    DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------------------------------');
    DBMS_OUTPUT.PUT_LINE(' DEMO 2: CURSOR FOR LOOP - LOW STOCK ALERT & PROCUREMENT DISPATCH');
    DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------------------------------');
    DBMS_OUTPUT.PUT_LINE(
        RPAD('ID', 5) || 
        RPAD('PRODUCT NAME', 32) || 
        RPAD('ON-HAND', 9) || 
        RPAD('REORDER', 9) || 
        RPAD('REC. ORDER', 12) || 
        'ESTIMATED COST'
    );
    DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------------------------------');

    -- Cursor FOR loop automatically handles OPEN, FETCH, and CLOSE
    FOR item IN cur_low_stock LOOP
        v_counter := v_counter + 1;
        DBMS_OUTPUT.PUT_LINE(
            RPAD(TO_CHAR(item.PRODUCT_ID), 5) ||
            RPAD(SUBSTR(item.PRODUCT_NAME, 1, 30), 32) ||
            RPAD(TO_CHAR(item.QUANTITY_AVAILABLE), 9) ||
            RPAD(TO_CHAR(item.REORDER_LEVEL), 9) ||
            RPAD(TO_CHAR(item.RECOMMENDED_ORDER_QTY), 12) ||
            'INR ' || TO_CHAR(item.ESTIMATED_COST, 'FM99,99,990.00')
        );
    END LOOP;

    IF v_counter = 0 THEN
        DBMS_OUTPUT.PUT_LINE('No low stock items found.');
    ELSE
        DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------------------------------');
        DBMS_OUTPUT.PUT_LINE('Total Critical/Low Stock Products: ' || v_counter);
    END IF;
    DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------------------------------');
END DEMO_CURSOR_FOR_LOOP_LOW_STOCK;
/

-- ============================================================================
-- DEMONSTRATION 3: PARAMETERIZED CURSOR
-- Purpose: Supplier Purchase Summary Filtered by Specific Supplier ID
-- ============================================================================
CREATE OR REPLACE PROCEDURE DEMO_PARAMETERIZED_CURSOR_SUPPLIER (
    p_supplier_id IN SUPPLIERS.SUPPLIER_ID%TYPE
)
AS
    -- Parameterized Cursor Declaration
    CURSOR cur_supplier_po (p_sup_id NUMBER) IS
        SELECT 
            pr.PURCHASE_ID,
            pr.PURCHASE_DATE,
            pr.TOTAL_AMOUNT,
            pr.PURCHASE_STATUS,
            COUNT(pi.PURCHASE_ITEM_ID) AS ITEM_COUNT
        FROM PURCHASES pr
        LEFT JOIN PURCHASE_ITEMS pi ON pr.PURCHASE_ID = pi.PURCHASE_ID
        WHERE pr.SUPPLIER_ID = p_sup_id
        GROUP BY pr.PURCHASE_ID, pr.PURCHASE_DATE, pr.TOTAL_AMOUNT, pr.PURCHASE_STATUS
        ORDER BY pr.PURCHASE_DATE DESC;

    v_sup_name SUPPLIERS.SUPPLIER_NAME%TYPE;
    v_total_spent NUMBER(14, 2) := 0;
    v_po_count NUMBER := 0;
BEGIN
    SELECT SUPPLIER_NAME INTO v_sup_name
    FROM SUPPLIERS
    WHERE SUPPLIER_ID = p_supplier_id;

    DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------------------------------');
    DBMS_OUTPUT.PUT_LINE(' DEMO 3: PARAMETERIZED CURSOR - PURCHASE HISTORY FOR SUPPLIER #' || p_supplier_id);
    DBMS_OUTPUT.PUT_LINE(' Supplier Name: ' || v_sup_name);
    DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------------------------------');
    DBMS_OUTPUT.PUT_LINE(
        RPAD('PO ID', 8) || 
        RPAD('PURCHASE DATE', 20) || 
        RPAD('ITEMS', 8) || 
        RPAD('STATUS', 14) || 
        'AMOUNT'
    );
    DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------------------------------');

    FOR rec IN cur_supplier_po(p_supplier_id) LOOP
        v_po_count := v_po_count + 1;
        v_total_spent := v_total_spent + rec.TOTAL_AMOUNT;

        DBMS_OUTPUT.PUT_LINE(
            RPAD(TO_CHAR(rec.PURCHASE_ID), 8) ||
            RPAD(TO_CHAR(rec.PURCHASE_DATE, 'YYYY-MM-DD HH24:MI'), 20) ||
            RPAD(TO_CHAR(rec.ITEM_COUNT), 8) ||
            RPAD(rec.PURCHASE_STATUS, 14) ||
            'INR ' || TO_CHAR(rec.TOTAL_AMOUNT, 'FM99,99,990.00')
        );
    END LOOP;

    DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------------------------------');
    DBMS_OUTPUT.PUT_LINE('Total Purchase Orders: ' || v_po_count || ' | Total Procurement Spend: INR ' || TO_CHAR(v_total_spent, 'FM99,99,990.00'));
    DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------------------------------');
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        DBMS_OUTPUT.PUT_LINE('ERROR: Supplier ID ' || p_supplier_id || ' not found.');
END DEMO_PARAMETERIZED_CURSOR_SUPPLIER;
/

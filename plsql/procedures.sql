-- ============================================================================
-- SCRIPT: procedures.sql
-- PROJECT: SmartStock - Oracle Inventory Management System
-- PURPOSE: Enterprise PL/SQL Stored Procedures with Transaction & Exception Handling
-- COMPATIBILITY: Oracle Database 19c / 21c / 23ai
-- ============================================================================

-- Custom User-Defined Types for Multi-Item Array Processing
CREATE OR REPLACE TYPE T_ITEM_RECORD AS OBJECT (
    product_id NUMBER(10),
    quantity   NUMBER(8),
    unit_rate  NUMBER(12, 2)
);
/

CREATE OR REPLACE TYPE T_ITEM_LIST AS TABLE OF T_ITEM_RECORD;
/

-- ----------------------------------------------------------------------------
-- PROCEDURE 1: ADD_PRODUCT
-- Adds a new product to master catalog and initializes its inventory record
-- ----------------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE ADD_PRODUCT (
    p_product_name    IN  PRODUCTS.PRODUCT_NAME%TYPE,
    p_category_id     IN  PRODUCTS.CATEGORY_ID%TYPE,
    p_unit_price      IN  PRODUCTS.UNIT_PRICE%TYPE,
    p_unit_cost       IN  PRODUCTS.UNIT_COST%TYPE,
    p_reorder_level   IN  PRODUCTS.REORDER_LEVEL%TYPE,
    p_initial_stock   IN  NUMBER DEFAULT 0,
    o_product_id      OUT PRODUCTS.PRODUCT_ID%TYPE
)
AS
    v_new_product_id   NUMBER(10);
    v_new_inventory_id NUMBER(10);
    v_cat_count        NUMBER(5);
BEGIN
    -- Input Validation
    IF p_product_name IS NULL OR TRIM(p_product_name) IS NULL THEN
        RAISE_APPLICATION_ERROR(-20001, 'Product name cannot be null or empty.');
    END IF;
    
    IF p_unit_price < 0 OR p_unit_cost < 0 THEN
        RAISE_APPLICATION_ERROR(-20002, 'Unit price and unit cost must be non-negative.');
    END IF;

    IF p_initial_stock < 0 THEN
        RAISE_APPLICATION_ERROR(-20003, 'Initial stock quantity cannot be negative.');
    END IF;

    -- Verify Category Existence
    SELECT COUNT(*) INTO v_cat_count FROM CATEGORIES WHERE CATEGORY_ID = p_category_id;
    IF v_cat_count = 0 THEN
        RAISE_APPLICATION_ERROR(-20004, 'Category ID ' || p_category_id || ' does not exist.');
    END IF;

    -- Generate Primary Keys via Sequences
    SELECT SEQ_PRODUCT_ID.NEXTVAL INTO v_new_product_id FROM DUAL;
    SELECT SEQ_INVENTORY_ID.NEXTVAL INTO v_new_inventory_id FROM DUAL;

    -- Insert into PRODUCTS
    INSERT INTO PRODUCTS (
        PRODUCT_ID, PRODUCT_NAME, CATEGORY_ID, UNIT_PRICE, UNIT_COST, REORDER_LEVEL, PRODUCT_STATUS, CREATED_DATE
    ) VALUES (
        v_new_product_id, TRIM(p_product_name), p_category_id, p_unit_price, p_unit_cost, NVL(p_reorder_level, 10), 'ACTIVE', SYSDATE
    );

    -- Initialize 1:1 INVENTORY record
    INSERT INTO INVENTORY (
        INVENTORY_ID, PRODUCT_ID, QUANTITY_AVAILABLE, LAST_UPDATED
    ) VALUES (
        v_new_inventory_id, v_new_product_id, p_initial_stock, SYSDATE
    );

    -- If initial stock > 0, log audit entry in STOCK_MOVEMENTS
    IF p_initial_stock > 0 THEN
        INSERT INTO STOCK_MOVEMENTS (
            MOVEMENT_ID, PRODUCT_ID, MOVEMENT_TYPE, QUANTITY, REFERENCE_ID, MOVEMENT_DATE, DESCRIPTION
        ) VALUES (
            SEQ_MOVEMENT_ID.NEXTVAL, v_new_product_id, 'ADJUSTMENT', p_initial_stock, NULL, SYSDATE, 'Initial stock on product onboarding'
        );
    END IF;

    o_product_id := v_new_product_id;
    COMMIT;
    DBMS_OUTPUT.PUT_LINE('SUCCESS: Product [' || p_product_name || '] registered with ID: ' || v_new_product_id);
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('ERROR in ADD_PRODUCT: ' || SQLERRM);
        RAISE;
END ADD_PRODUCT;
/

-- ----------------------------------------------------------------------------
-- PROCEDURE 2: RECORD_PURCHASE
-- Records procurement order, line items, calculates total, updates stock, logs audit
-- ----------------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE RECORD_PURCHASE (
    p_supplier_id    IN  PURCHASES.SUPPLIER_ID%TYPE,
    p_items          IN  T_ITEM_LIST,
    o_purchase_id    OUT PURCHASES.PURCHASE_ID%TYPE,
    o_total_amount   OUT PURCHASES.TOTAL_AMOUNT%TYPE
)
AS
    v_purchase_id     NUMBER(10);
    v_supplier_count  NUMBER(5);
    v_total_amount    NUMBER(14, 2) := 0;
    v_subtotal        NUMBER(14, 2);
    v_item_id         NUMBER(10);
    v_prod_cost       NUMBER(12, 2);
    v_prod_exists     NUMBER(5);
BEGIN
    -- Validate Items Array
    IF p_items IS NULL OR p_items.COUNT = 0 THEN
        RAISE_APPLICATION_ERROR(-20010, 'Purchase transaction must include at least one item.');
    END IF;

    -- Validate Supplier
    SELECT COUNT(*) INTO v_supplier_count FROM SUPPLIERS WHERE SUPPLIER_ID = p_supplier_id;
    IF v_supplier_count = 0 THEN
        RAISE_APPLICATION_ERROR(-20011, 'Supplier ID ' || p_supplier_id || ' does not exist.');
    END IF;

    -- Allocate Purchase Header ID
    SELECT SEQ_PURCHASE_ID.NEXTVAL INTO v_purchase_id FROM DUAL;

    -- Insert Purchase Header (Initial total 0, will update upon line calculation)
    INSERT INTO PURCHASES (
        PURCHASE_ID, SUPPLIER_ID, PURCHASE_DATE, TOTAL_AMOUNT, PURCHASE_STATUS
    ) VALUES (
        v_purchase_id, p_supplier_id, SYSDATE, 0, 'COMPLETED'
    );

    -- Loop through purchase items
    FOR i IN 1..p_items.COUNT LOOP
        IF p_items(i).quantity <= 0 THEN
            RAISE_APPLICATION_ERROR(-20012, 'Item quantity must be strictly greater than zero.');
        END IF;

        -- Verify Product Existence
        SELECT COUNT(*), NVL(MAX(UNIT_COST), 0)
        INTO v_prod_exists, v_prod_cost
        FROM PRODUCTS 
        WHERE PRODUCT_ID = p_items(i).product_id;

        IF v_prod_exists = 0 THEN
            RAISE_APPLICATION_ERROR(-20013, 'Product ID ' || p_items(i).product_id || ' not found.');
        END IF;

        -- Use provided unit_rate or fall back to catalog UNIT_COST
        IF p_items(i).unit_rate IS NOT NULL AND p_items(i).unit_rate > 0 THEN
            v_prod_cost := p_items(i).unit_rate;
        END IF;

        v_subtotal := ROUND(p_items(i).quantity * v_prod_cost, 2);
        v_total_amount := v_total_amount + v_subtotal;

        -- Insert Purchase Line Item
        SELECT SEQ_PURCHASE_ITEM_ID.NEXTVAL INTO v_item_id FROM DUAL;
        INSERT INTO PURCHASE_ITEMS (
            PURCHASE_ITEM_ID, PURCHASE_ID, PRODUCT_ID, QUANTITY, UNIT_COST, SUBTOTAL
        ) VALUES (
            v_item_id, v_purchase_id, p_items(i).product_id, p_items(i).quantity, v_prod_cost, v_subtotal
        );

        -- Increase Inventory stock atomically
        UPDATE INVENTORY
        SET QUANTITY_AVAILABLE = QUANTITY_AVAILABLE + p_items(i).quantity,
            LAST_UPDATED = SYSDATE
        WHERE PRODUCT_ID = p_items(i).product_id;

        -- Record Audit Stock Movement
        INSERT INTO STOCK_MOVEMENTS (
            MOVEMENT_ID, PRODUCT_ID, MOVEMENT_TYPE, QUANTITY, REFERENCE_ID, MOVEMENT_DATE, DESCRIPTION
        ) VALUES (
            SEQ_MOVEMENT_ID.NEXTVAL, p_items(i).product_id, 'PURCHASE', p_items(i).quantity, 
            v_purchase_id, SYSDATE, 'Inbound stock received via PO #' || v_purchase_id
        );
    END LOOP;

    -- Update final purchase order total
    UPDATE PURCHASES
    SET TOTAL_AMOUNT = v_total_amount
    WHERE PURCHASE_ID = v_purchase_id;

    o_purchase_id := v_purchase_id;
    o_total_amount := v_total_amount;

    COMMIT;
    DBMS_OUTPUT.PUT_LINE('SUCCESS: Purchase Order PO #' || v_purchase_id || ' processed. Total: ' || v_total_amount);
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('ERROR in RECORD_PURCHASE: ' || SQLERRM);
        RAISE;
END RECORD_PURCHASE;
/

-- ----------------------------------------------------------------------------
-- PROCEDURE 3: RECORD_SALE
-- Records sales transaction, checks stock availability, handles row locking,
-- prevents overselling, reduces stock, logs movement
-- ----------------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE RECORD_SALE (
    p_customer_name  IN  SALES.CUSTOMER_NAME%TYPE,
    p_payment_method IN  SALES.PAYMENT_METHOD%TYPE,
    p_items          IN  T_ITEM_LIST,
    o_sale_id        OUT SALES.SALE_ID%TYPE,
    o_total_amount   OUT SALES.TOTAL_AMOUNT%TYPE
)
AS
    v_sale_id         NUMBER(10);
    v_total_amount    NUMBER(14, 2) := 0;
    v_subtotal        NUMBER(14, 2);
    v_item_id         NUMBER(10);
    v_current_stock   NUMBER(10);
    v_prod_price      NUMBER(12, 2);
    v_prod_name       VARCHAR2(150);
BEGIN
    -- Validate Customer & Items
    IF p_customer_name IS NULL OR TRIM(p_customer_name) IS NULL THEN
        RAISE_APPLICATION_ERROR(-20020, 'Customer name is mandatory for sales transaction.');
    END IF;

    IF p_items IS NULL OR p_items.COUNT = 0 THEN
        RAISE_APPLICATION_ERROR(-20021, 'Sales transaction must contain at least one item.');
    END IF;

    -- Validate Payment Method
    IF p_payment_method NOT IN ('CASH', 'CREDIT_CARD', 'DEBIT_CARD', 'UPI', 'BANK_TRANSFER', 'CHEQUE') THEN
        RAISE_APPLICATION_ERROR(-20022, 'Invalid payment method: ' || p_payment_method);
    END IF;

    -- Allocate Sale Header ID
    SELECT SEQ_SALE_ID.NEXTVAL INTO v_sale_id FROM DUAL;

    -- Insert Sales Header
    INSERT INTO SALES (
        SALE_ID, CUSTOMER_NAME, SALE_DATE, TOTAL_AMOUNT, PAYMENT_METHOD, SALE_STATUS
    ) VALUES (
        v_sale_id, TRIM(p_customer_name), SYSDATE, 0, p_payment_method, 'COMPLETED'
    );

    -- Process Each Sales Item
    FOR i IN 1..p_items.COUNT LOOP
        IF p_items(i).quantity <= 0 THEN
            RAISE_APPLICATION_ERROR(-20023, 'Sales quantity must be positive.');
        END IF;

        -- Concurrency Protection: Lock Inventory row FOR UPDATE
        BEGIN
            SELECT p.PRODUCT_NAME, p.UNIT_PRICE, i.QUANTITY_AVAILABLE
            INTO v_prod_name, v_prod_price, v_current_stock
            FROM PRODUCTS p
            JOIN INVENTORY i ON p.PRODUCT_ID = i.PRODUCT_ID
            WHERE p.PRODUCT_ID = p_items(i).product_id
            FOR UPDATE OF i.QUANTITY_AVAILABLE;
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                RAISE_APPLICATION_ERROR(-20024, 'Product ID ' || p_items(i).product_id || ' does not exist.');
        END;

        -- Stock Availability Verification
        IF v_current_stock < p_items(i).quantity THEN
            RAISE_APPLICATION_ERROR(-20025, 'INSUFFICIENT STOCK: Product [' || v_prod_name || 
                                    '] has only ' || v_current_stock || ' available, requested: ' || p_items(i).quantity);
        END IF;

        -- Use custom selling price if provided, else catalog UNIT_PRICE
        IF p_items(i).unit_rate IS NOT NULL AND p_items(i).unit_rate > 0 THEN
            v_prod_price := p_items(i).unit_rate;
        END IF;

        v_subtotal := ROUND(p_items(i).quantity * v_prod_price, 2);
        v_total_amount := v_total_amount + v_subtotal;

        -- Insert Sales Line Item
        SELECT SEQ_SALES_ITEM_ID.NEXTVAL INTO v_item_id FROM DUAL;
        INSERT INTO SALES_ITEMS (
            SALES_ITEM_ID, SALE_ID, PRODUCT_ID, QUANTITY, UNIT_PRICE, SUBTOTAL
        ) VALUES (
            v_item_id, v_sale_id, p_items(i).product_id, p_items(i).quantity, v_prod_price, v_subtotal
        );

        -- Deduct Inventory Stock
        UPDATE INVENTORY
        SET QUANTITY_AVAILABLE = QUANTITY_AVAILABLE - p_items(i).quantity,
            LAST_UPDATED = SYSDATE
        WHERE PRODUCT_ID = p_items(i).product_id;

        -- Log Outbound Movement
        INSERT INTO STOCK_MOVEMENTS (
            MOVEMENT_ID, PRODUCT_ID, MOVEMENT_TYPE, QUANTITY, REFERENCE_ID, MOVEMENT_DATE, DESCRIPTION
        ) VALUES (
            SEQ_MOVEMENT_ID.NEXTVAL, p_items(i).product_id, 'SALE', p_items(i).quantity,
            v_sale_id, SYSDATE, 'Customer sales dispatch for SO #' || v_sale_id
        );
    END LOOP;

    -- Update Sale Header Total
    UPDATE SALES
    SET TOTAL_AMOUNT = v_total_amount
    WHERE SALE_ID = v_sale_id;

    o_sale_id := v_sale_id;
    o_total_amount := v_total_amount;

    COMMIT;
    DBMS_OUTPUT.PUT_LINE('SUCCESS: Sales Invoice SO #' || v_sale_id || ' created for ' || p_customer_name || '. Total: ' || v_total_amount);
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('TRANSACTION ROLLED BACK in RECORD_SALE: ' || SQLERRM);
        RAISE;
END RECORD_SALE;
/

-- ----------------------------------------------------------------------------
-- PROCEDURE 4: UPDATE_STOCK
-- Direct warehouse stock adjustment (e.g. Physical inventory audit reconciliations)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE UPDATE_STOCK (
    p_product_id    IN INVENTORY.PRODUCT_ID%TYPE,
    p_new_quantity  IN INVENTORY.QUANTITY_AVAILABLE%TYPE,
    p_reason        IN VARCHAR2 DEFAULT 'Physical audit reconciliation'
)
AS
    v_old_quantity NUMBER(10);
    v_diff         NUMBER(10);
    v_move_type    VARCHAR2(20);
BEGIN
    IF p_new_quantity < 0 THEN
        RAISE_APPLICATION_ERROR(-20030, 'Inventory quantity cannot be negative.');
    END IF;

    -- Fetch current stock with lock
    SELECT QUANTITY_AVAILABLE INTO v_old_quantity
    FROM INVENTORY
    WHERE PRODUCT_ID = p_product_id
    FOR UPDATE;

    IF v_old_quantity = p_new_quantity THEN
        DBMS_OUTPUT.PUT_LINE('NOTICE: No stock change required for Product ID: ' || p_product_id);
        RETURN;
    END IF;

    v_diff := ABS(p_new_quantity - v_old_quantity);
    IF p_new_quantity > v_old_quantity THEN
        v_move_type := 'ADJUSTMENT';
    ELSE
        v_move_type := 'DAMAGE';
    END IF;

    -- Update inventory balance
    UPDATE INVENTORY
    SET QUANTITY_AVAILABLE = p_new_quantity,
        LAST_UPDATED = SYSDATE
    WHERE PRODUCT_ID = p_product_id;

    -- Record Audit Log
    INSERT INTO STOCK_MOVEMENTS (
        MOVEMENT_ID, PRODUCT_ID, MOVEMENT_TYPE, QUANTITY, REFERENCE_ID, MOVEMENT_DATE, DESCRIPTION
    ) VALUES (
        SEQ_MOVEMENT_ID.NEXTVAL, p_product_id, v_move_type, v_diff, NULL, SYSDATE,
        'Stock adjustment from ' || v_old_quantity || ' to ' || p_new_quantity || ' (' || p_reason || ')'
    );

    COMMIT;
    DBMS_OUTPUT.PUT_LINE('SUCCESS: Product ID ' || p_product_id || ' stock updated to ' || p_new_quantity);
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        ROLLBACK;
        RAISE_APPLICATION_ERROR(-20031, 'Product ID ' || p_product_id || ' does not have an inventory record.');
    WHEN OTHERS THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('ERROR in UPDATE_STOCK: ' || SQLERRM);
        RAISE;
END UPDATE_STOCK;
/

-- ----------------------------------------------------------------------------
-- PROCEDURE 5: GENERATE_LOW_STOCK_REPORT
-- Identifies products below reorder thresholds and formats DBMS_OUTPUT alert report
-- ----------------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE GENERATE_LOW_STOCK_REPORT
AS
    CURSOR cur_low_stock IS
        SELECT 
            p.PRODUCT_ID,
            p.PRODUCT_NAME,
            c.CATEGORY_NAME,
            i.QUANTITY_AVAILABLE,
            p.REORDER_LEVEL,
            (p.REORDER_LEVEL - i.QUANTITY_AVAILABLE) AS DEFICIT,
            p.UNIT_COST
        FROM INVENTORY i
        JOIN PRODUCTS p ON i.PRODUCT_ID = p.PRODUCT_ID
        JOIN CATEGORIES c ON p.CATEGORY_ID = c.CATEGORY_ID
        WHERE i.QUANTITY_AVAILABLE <= p.REORDER_LEVEL
        ORDER BY i.QUANTITY_AVAILABLE ASC;

    v_count NUMBER := 0;
    v_total_procurement_cost NUMBER(14, 2) := 0;
BEGIN
    DBMS_OUTPUT.PUT_LINE('========================================================================================');
    DBMS_OUTPUT.PUT_LINE('                           SMARTSTOCK - LOW STOCK ALERT REPORT                          ');
    DBMS_OUTPUT.PUT_LINE('                           Generated on: ' || TO_CHAR(SYSDATE, 'YYYY-MM-DD HH24:MI:SS'));
    DBMS_OUTPUT.PUT_LINE('========================================================================================');
    DBMS_OUTPUT.PUT_LINE(
        RPAD('ID', 5) || 
        RPAD('PRODUCT NAME', 35) || 
        RPAD('CATEGORY', 24) || 
        RPAD('ON-HAND', 9) || 
        RPAD('REORDER', 9) || 
        'ALERT STATUS'
    );
    DBMS_OUTPUT.PUT_LINE('----------------------------------------------------------------------------------------');

    FOR rec IN cur_low_stock LOOP
        v_count := v_count + 1;
        v_total_procurement_cost := v_total_procurement_cost + ((rec.REORDER_LEVEL * 2 - rec.QUANTITY_AVAILABLE) * rec.UNIT_COST);
        
        DBMS_OUTPUT.PUT_LINE(
            RPAD(TO_CHAR(rec.PRODUCT_ID), 5) ||
            RPAD(SUBSTR(rec.PRODUCT_NAME, 1, 33), 35) ||
            RPAD(SUBSTR(rec.CATEGORY_NAME, 1, 22), 24) ||
            RPAD(TO_CHAR(rec.QUANTITY_AVAILABLE), 9) ||
            RPAD(TO_CHAR(rec.REORDER_LEVEL), 9) ||
            CASE 
                WHEN rec.QUANTITY_AVAILABLE = 0 THEN 'CRITICAL: OUT OF STOCK!'
                ELSE 'LOW STOCK ALERT: Requires restocking'
            END
        );
    END LOOP;

    DBMS_OUTPUT.PUT_LINE('========================================================================================');
    IF v_count = 0 THEN
        DBMS_OUTPUT.PUT_LINE('HEALTH STATUS: All inventory items are currently above their reorder thresholds.');
    ELSE
        DBMS_OUTPUT.PUT_LINE('TOTAL ITEMS REQUIRING ATTENTION: ' || v_count);
        DBMS_OUTPUT.PUT_LINE('ESTIMATED REORDER CAPITAL EXPENDITURE: INR ' || TO_CHAR(v_total_procurement_cost, 'FM99,99,99,990.00'));
    END IF;
    DBMS_OUTPUT.PUT_LINE('========================================================================================');
END GENERATE_LOW_STOCK_REPORT;
/

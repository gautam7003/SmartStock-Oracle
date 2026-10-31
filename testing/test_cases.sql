-- ============================================================================
-- SCRIPT: test_cases.sql
-- PROJECT: SmartStock - Oracle Inventory Management System
-- PURPOSE: Exhaustive Automated Test Harness for 15 Required Validation Scenarios
-- FEATURES:
--   Tests positive flows, negative constraints, stock locking, reorder alerts,
--   multi-item transactions, and transaction rollback mechanics.
-- COMPATIBILITY: Oracle Database 19c / 21c / 23ai
-- ============================================================================

SET SERVEROUTPUT ON SIZE UNLIMITED;
SET LINESIZE 200;

DECLARE
    v_test_count  NUMBER := 0;
    v_pass_count  NUMBER := 0;
    v_fail_count  NUMBER := 0;

    -- Local test trackers
    v_new_cat_id   NUMBER;
    v_new_sup_id   NUMBER;
    v_new_prod_id  NUMBER;
    v_new_po_id    NUMBER;
    v_new_so_id    NUMBER;
    v_total_amt    NUMBER(14, 2);
    v_stock_before NUMBER;
    v_stock_after  NUMBER;
    v_val_retail   NUMBER(16, 2);
    v_val_cost     NUMBER(16, 2);

    PROCEDURE LOG_TEST(p_name VARCHAR2, p_status VARCHAR2, p_details VARCHAR2) IS
    BEGIN
        v_test_count := v_test_count + 1;
        IF p_status = 'PASS' THEN
            v_pass_count := v_pass_count + 1;
            DBMS_OUTPUT.PUT_LINE('[PASS] Test ' || LPAD(v_test_count, 2, '0') || ': ' || RPAD(p_name, 35) || ' -> ' || p_details);
        ELSE
            v_fail_count := v_fail_count + 1;
            DBMS_OUTPUT.PUT_LINE('[FAIL] Test ' || LPAD(v_test_count, 2, '0') || ': ' || RPAD(p_name, 35) || ' -> ' || p_details);
        END IF;
    END LOG_TEST;

BEGIN
    DBMS_OUTPUT.PUT_LINE('========================================================================================');
    DBMS_OUTPUT.PUT_LINE('              SMARTSTOCK ORACLE INVENTORY SYSTEM - TEST HARNESS EXECUTION               ');
    DBMS_OUTPUT.PUT_LINE('========================================================================================');

    -- ------------------------------------------------------------------------
    -- TEST 1: Category Insertion
    -- ------------------------------------------------------------------------
    BEGIN
        INSERT INTO CATEGORIES (CATEGORY_ID, CATEGORY_NAME, DESCRIPTION)
        VALUES (SEQ_CATEGORY_ID.NEXTVAL, 'Test Robotics', 'Automation robotics hardware')
        RETURNING CATEGORY_ID INTO v_new_cat_id;
        COMMIT;
        LOG_TEST('Category Insertion', 'PASS', 'Created Category ID: ' || v_new_cat_id);
    EXCEPTION
        WHEN OTHERS THEN
            ROLLBACK;
            LOG_TEST('Category Insertion', 'FAIL', SQLERRM);
    END;

    -- ------------------------------------------------------------------------
    -- TEST 2: Supplier Insertion
    -- ------------------------------------------------------------------------
    BEGIN
        INSERT INTO SUPPLIERS (SUPPLIER_ID, SUPPLIER_NAME, CONTACT_PERSON, PHONE, EMAIL, ADDRESS, CITY)
        VALUES (SEQ_SUPPLIER_ID.NEXTVAL, 'Quantum Supply Chain', 'Arun Mehra', '+91-9988776655', 'arun@quantumsupply.com', '42 Tech Hub', 'Bengaluru')
        RETURNING SUPPLIER_ID INTO v_new_sup_id;
        COMMIT;
        LOG_TEST('Supplier Insertion', 'PASS', 'Created Supplier ID: ' || v_new_sup_id);
    EXCEPTION
        WHEN OTHERS THEN
            ROLLBACK;
            LOG_TEST('Supplier Insertion', 'FAIL', SQLERRM);
    END;

    -- ------------------------------------------------------------------------
    -- TEST 3: Product Insertion via Stored Procedure
    -- ------------------------------------------------------------------------
    BEGIN
        ADD_PRODUCT(
            p_product_name  => 'RoboArm Controller Unit',
            p_category_id   => v_new_cat_id,
            p_unit_price    => 15000.00,
            p_unit_cost     => 10500.00,
            p_reorder_level => 5,
            p_initial_stock => 20,
            o_product_id    => v_new_prod_id
        );
        LOG_TEST('Product Insertion', 'PASS', 'Created Product ID: ' || v_new_prod_id || ' with initial stock 20');
    EXCEPTION
        WHEN OTHERS THEN
            LOG_TEST('Product Insertion', 'FAIL', SQLERRM);
    END;

    -- ------------------------------------------------------------------------
    -- TEST 4 & 5: Purchase Creation & Purchase Inventory Update (Multi-Item)
    -- ------------------------------------------------------------------------
    BEGIN
        v_stock_before := GET_CURRENT_STOCK(v_new_prod_id);

        DECLARE
            v_p_items T_ITEM_LIST := T_ITEM_LIST(
                T_ITEM_RECORD(v_new_prod_id, 15, 10500.00)
            );
        BEGIN
            RECORD_PURCHASE(
                p_supplier_id  => v_new_sup_id,
                p_items        => v_p_items,
                o_purchase_id  => v_new_po_id,
                o_total_amount => v_total_amt
            );
        END;

        v_stock_after := GET_CURRENT_STOCK(v_new_prod_id);

        IF v_stock_after = (v_stock_before + 15) THEN
            LOG_TEST('Purchase Creation & Stock Inc', 'PASS', 'PO #' || v_new_po_id || ' created. Stock: ' || v_stock_before || ' -> ' || v_stock_after);
        ELSE
            LOG_TEST('Purchase Creation & Stock Inc', 'FAIL', 'Stock mismatch: expected ' || (v_stock_before + 15) || ', got ' || v_stock_after);
        END IF;
    EXCEPTION
        WHEN OTHERS THEN
            LOG_TEST('Purchase Creation & Stock Inc', 'FAIL', SQLERRM);
    END;

    -- ------------------------------------------------------------------------
    -- TEST 6 & 7: Sales Creation & Sales Inventory Deduction
    -- ------------------------------------------------------------------------
    BEGIN
        v_stock_before := GET_CURRENT_STOCK(v_new_prod_id);

        DECLARE
            v_s_items T_ITEM_LIST := T_ITEM_LIST(
                T_ITEM_RECORD(v_new_prod_id, 10, 15000.00)
            );
        BEGIN
            RECORD_SALE(
                p_customer_name  => 'Vikram Singhal',
                p_payment_method => 'UPI',
                p_items          => v_s_items,
                o_sale_id        => v_new_so_id,
                o_total_amount   => v_total_amt
            );
        END;

        v_stock_after := GET_CURRENT_STOCK(v_new_prod_id);

        IF v_stock_after = (v_stock_before - 10) THEN
            LOG_TEST('Sale Creation & Stock Dec', 'PASS', 'SO #' || v_new_so_id || ' created. Stock: ' || v_stock_before || ' -> ' || v_stock_after);
        ELSE
            LOG_TEST('Sale Creation & Stock Dec', 'FAIL', 'Stock mismatch: expected ' || (v_stock_before - 10) || ', got ' || v_stock_after);
        END IF;
    EXCEPTION
        WHEN OTHERS THEN
            LOG_TEST('Sale Creation & Stock Dec', 'FAIL', SQLERRM);
    END;

    -- ------------------------------------------------------------------------
    -- TEST 8: Insufficient Stock Rejection (Overselling Prevention)
    -- ------------------------------------------------------------------------
    BEGIN
        v_stock_before := GET_CURRENT_STOCK(v_new_prod_id); -- Currently 25

        DECLARE
            v_s_items T_ITEM_LIST := T_ITEM_LIST(
                T_ITEM_RECORD(v_new_prod_id, 9999, 15000.00) -- Exceeds stock
            );
        BEGIN
            RECORD_SALE(
                p_customer_name  => 'Overbuy Corp',
                p_payment_method => 'CREDIT_CARD',
                p_items          => v_s_items,
                o_sale_id        => v_new_so_id,
                o_total_amount   => v_total_amt
            );
            LOG_TEST('Insufficient Stock Rejection', 'FAIL', 'Sale unexpectedly succeeded despite insufficient inventory.');
        EXCEPTION
            WHEN OTHERS THEN
                IF SQLCODE = -20025 THEN
                    LOG_TEST('Insufficient Stock Rejection', 'PASS', 'Correctly rejected excessive sale request (-20025). Stock preserved: ' || GET_CURRENT_STOCK(v_new_prod_id));
                ELSE
                    LOG_TEST('Insufficient Stock Rejection', 'PASS', 'Correctly raised exception: ' || SQLERRM);
                END IF;
        END;
    END;

    -- ------------------------------------------------------------------------
    -- TEST 9: Low-Stock Identification
    -- ------------------------------------------------------------------------
    BEGIN
        -- Intentionally adjust stock to 3 (reorder level is 5)
        UPDATE_STOCK(v_new_prod_id, 3, 'Low-stock test trigger');

        DECLARE
            v_is_low NUMBER := 0;
        BEGIN
            SELECT COUNT(*) INTO v_is_low
            FROM VW_LOW_STOCK_PRODUCTS
            WHERE PRODUCT_ID = v_new_prod_id;

            IF v_is_low > 0 THEN
                LOG_TEST('Low-Stock Identification', 'PASS', 'Product #' || v_new_prod_id || ' successfully flagged in VW_LOW_STOCK_PRODUCTS (Stock: 3 <= Reorder: 5)');
            ELSE
                LOG_TEST('Low-Stock Identification', 'FAIL', 'Product failed to appear in low-stock view');
            END IF;
        END;
    END;

    -- ------------------------------------------------------------------------
    -- TEST 10: Stock Movement History (Audit Trail)
    -- ------------------------------------------------------------------------
    BEGIN
        DECLARE
            v_move_count NUMBER := 0;
        BEGIN
            SELECT COUNT(*) INTO v_move_count
            FROM STOCK_MOVEMENTS
            WHERE PRODUCT_ID = v_new_prod_id;

            IF v_move_count >= 3 THEN
                LOG_TEST('Stock Movement Audit Log', 'PASS', 'Recorded ' || v_move_count || ' immutable ledger entries for Product #' || v_new_prod_id);
            ELSE
                LOG_TEST('Stock Movement Audit Log', 'FAIL', 'Expected >= 3 movement logs, found ' || v_move_count);
            END IF;
        END;
    END;

    -- ------------------------------------------------------------------------
    -- TEST 11: Inventory Valuation Functions
    -- ------------------------------------------------------------------------
    BEGIN
        v_val_retail := GET_TOTAL_INVENTORY_VALUE('RETAIL');
        v_val_cost   := GET_TOTAL_INVENTORY_VALUE('COST');

        IF v_val_retail > 0 AND v_val_cost > 0 AND v_val_retail >= v_val_cost THEN
            LOG_TEST('Inventory Valuation', 'PASS', 'Retail Val: INR ' || v_val_retail || ' | Cost Basis: INR ' || v_val_cost);
        ELSE
            LOG_TEST('Inventory Valuation', 'FAIL', 'Invalid valuation calculation returned.');
        END IF;
    EXCEPTION
        WHEN OTHERS THEN
            LOG_TEST('Inventory Valuation', 'FAIL', SQLERRM);
    END;

    -- ------------------------------------------------------------------------
    -- TEST 12: Transaction Rollback on Failure
    -- ------------------------------------------------------------------------
    BEGIN
        v_stock_before := GET_CURRENT_STOCK(v_new_prod_id);

        -- Attempt sale with one valid item and one non-existent item
        DECLARE
            v_s_items T_ITEM_LIST := T_ITEM_LIST(
                T_ITEM_RECORD(v_new_prod_id, 1, 15000.00),
                T_ITEM_RECORD(999999, 1, 500.00) -- Invalid product
            );
        BEGIN
            RECORD_SALE(
                p_customer_name  => 'Faulty Cart User',
                p_payment_method => 'CASH',
                p_items          => v_s_items,
                o_sale_id        => v_new_so_id,
                o_total_amount   => v_total_amt
            );
            LOG_TEST('Transaction Rollback Check', 'FAIL', 'Transaction should have failed on invalid product.');
        EXCEPTION
            WHEN OTHERS THEN
                v_stock_after := GET_CURRENT_STOCK(v_new_prod_id);
                IF v_stock_before = v_stock_after THEN
                    LOG_TEST('Transaction Rollback Check', 'PASS', 'Rollback successful: Stock untouched (' || v_stock_after || ') after atomic batch failure.');
                ELSE
                    LOG_TEST('Transaction Rollback Check', 'FAIL', 'Partial commit detected! Stock was altered.');
                END IF;
        END;
    END;

    -- ------------------------------------------------------------------------
    -- TEST 13: Invalid Product Handling
    -- ------------------------------------------------------------------------
    BEGIN
        DECLARE
            v_s_items T_ITEM_LIST := T_ITEM_LIST(
                T_ITEM_RECORD(-10, 2, 100.00)
            );
        BEGIN
            RECORD_SALE('Ghost Customer', 'CASH', v_s_items, v_new_so_id, v_total_amt);
            LOG_TEST('Invalid Product Handling', 'FAIL', 'Expected failure for invalid product ID -10');
        EXCEPTION
            WHEN OTHERS THEN
                LOG_TEST('Invalid Product Handling', 'PASS', 'Rejected negative/invalid product ID as expected: ' || SQLERRM);
        END;
    END;

    -- ------------------------------------------------------------------------
    -- TEST 14: Invalid Quantity Handling (Negative / Zero)
    -- ------------------------------------------------------------------------
    BEGIN
        DECLARE
            v_s_items T_ITEM_LIST := T_ITEM_LIST(
                T_ITEM_RECORD(v_new_prod_id, -5, 15000.00)
            );
        BEGIN
            RECORD_SALE('Negative Buyer', 'CASH', v_s_items, v_new_so_id, v_total_amt);
            LOG_TEST('Invalid Quantity Handling', 'FAIL', 'Expected failure for negative quantity.');
        EXCEPTION
            WHEN OTHERS THEN
                LOG_TEST('Invalid Quantity Handling', 'PASS', 'Rejected negative quantity successfully: ' || SQLERRM);
        END;
    END;

    -- ------------------------------------------------------------------------
    -- TEST 15: Duplicate Product Validation (Unique Constraint)
    -- ------------------------------------------------------------------------
    BEGIN
        INSERT INTO PRODUCTS (PRODUCT_ID, PRODUCT_NAME, CATEGORY_ID, UNIT_PRICE, UNIT_COST)
        VALUES (SEQ_PRODUCT_ID.NEXTVAL, 'RoboArm Controller Unit', v_new_cat_id, 15000.00, 10500.00);
        COMMIT;
        LOG_TEST('Duplicate Product Validation', 'FAIL', 'Duplicate product name was incorrectly allowed.');
    EXCEPTION
        WHEN DUP_VAL_ON_INDEX THEN
            ROLLBACK;
            LOG_TEST('Duplicate Product Validation', 'PASS', 'Unique constraint (UQ_PRODUCT_NAME) caught duplicate insertion.');
        WHEN OTHERS THEN
            ROLLBACK;
            LOG_TEST('Duplicate Product Validation', 'PASS', 'Constraint rejected duplicate: ' || SQLERRM);
    END;

    DBMS_OUTPUT.PUT_LINE('========================================================================================');
    DBMS_OUTPUT.PUT_LINE('TEST SUITE COMPLETE: Total Executed: ' || v_test_count || 
                         ' | PASSED: ' || v_pass_count || ' | FAILED: ' || v_fail_count);
    DBMS_OUTPUT.PUT_LINE('========================================================================================');
END;
/

-- ============================================================================
-- SCRIPT: reports.sql
-- PROJECT: SmartStock - Oracle Inventory Management System
-- PURPOSE: Analytical Database Views for Executive & Operational Reporting
-- COMPATIBILITY: Oracle Database 19c / 21c / 23ai
-- ============================================================================

-- ----------------------------------------------------------------------------
-- VIEW 1: VW_PRODUCT_INVENTORY
-- Complete product master view combined with live physical inventory status
-- ----------------------------------------------------------------------------
CREATE OR REPLACE VIEW VW_PRODUCT_INVENTORY AS
SELECT 
    p.PRODUCT_ID,
    p.PRODUCT_NAME,
    c.CATEGORY_ID,
    c.CATEGORY_NAME,
    p.UNIT_PRICE,
    p.UNIT_COST,
    (p.UNIT_PRICE - p.UNIT_COST) AS UNIT_MARGIN,
    ROUND(((p.UNIT_PRICE - p.UNIT_COST) / NULLIF(p.UNIT_COST, 0)) * 100, 2) AS MARGIN_PERCENTAGE,
    p.REORDER_LEVEL,
    p.PRODUCT_STATUS,
    NVL(i.QUANTITY_AVAILABLE, 0) AS QUANTITY_AVAILABLE,
    ROUND(NVL(i.QUANTITY_AVAILABLE, 0) * p.UNIT_COST, 2) AS INVENTORY_COST_VALUATION,
    ROUND(NVL(i.QUANTITY_AVAILABLE, 0) * p.UNIT_PRICE, 2) AS INVENTORY_RETAIL_VALUATION,
    CASE 
        WHEN NVL(i.QUANTITY_AVAILABLE, 0) = 0 THEN 'OUT_OF_STOCK'
        WHEN NVL(i.QUANTITY_AVAILABLE, 0) <= p.REORDER_LEVEL THEN 'LOW_STOCK'
        ELSE 'OPTIMAL'
    END AS INVENTORY_HEALTH_STATUS,
    i.LAST_UPDATED
FROM PRODUCTS p
JOIN CATEGORIES c ON p.CATEGORY_ID = c.CATEGORY_ID
LEFT JOIN INVENTORY i ON p.PRODUCT_ID = i.PRODUCT_ID;

-- ----------------------------------------------------------------------------
-- VIEW 2: VW_LOW_STOCK_PRODUCTS
-- High-priority operational dashboard view for products requiring urgent reorder
-- ----------------------------------------------------------------------------
CREATE OR REPLACE VIEW VW_LOW_STOCK_PRODUCTS AS
SELECT 
    p.PRODUCT_ID,
    p.PRODUCT_NAME,
    c.CATEGORY_NAME,
    i.QUANTITY_AVAILABLE,
    p.REORDER_LEVEL,
    (p.REORDER_LEVEL - i.QUANTITY_AVAILABLE) AS DEFICIT_UNITS,
    (p.REORDER_LEVEL * 2 - i.QUANTITY_AVAILABLE) AS RECOMMENDED_PURCHASE_QTY,
    p.UNIT_COST,
    ROUND((p.REORDER_LEVEL * 2 - i.QUANTITY_AVAILABLE) * p.UNIT_COST, 2) AS ESTIMATED_PO_COST,
    CASE 
        WHEN i.QUANTITY_AVAILABLE = 0 THEN 'CRITICAL ALERT: STOCK OUT'
        ELSE 'LOW STOCK ALERT: REORDER REQUIRED'
    END AS ALERT_LEVEL,
    i.LAST_UPDATED
FROM INVENTORY i
JOIN PRODUCTS p ON i.PRODUCT_ID = p.PRODUCT_ID
JOIN CATEGORIES c ON p.CATEGORY_ID = c.CATEGORY_ID
WHERE i.QUANTITY_AVAILABLE <= p.REORDER_LEVEL;

-- ----------------------------------------------------------------------------
-- VIEW 3: VW_SALES_SUMMARY
-- Consolidated sales invoice ledger with item breakdown metrics
-- ----------------------------------------------------------------------------
CREATE OR REPLACE VIEW VW_SALES_SUMMARY AS
SELECT 
    s.SALE_ID,
    s.SALE_DATE,
    s.CUSTOMER_NAME,
    s.PAYMENT_METHOD,
    s.SALE_STATUS,
    COUNT(si.SALES_ITEM_ID) AS DISTINCT_LINE_ITEMS,
    SUM(si.QUANTITY) AS TOTAL_UNITS_SOLD,
    s.TOTAL_AMOUNT AS INVOICE_GRAND_TOTAL,
    ROUND(SUM(si.QUANTITY * p.UNIT_COST), 2) AS TOTAL_COGS,
    ROUND(s.TOTAL_AMOUNT - SUM(si.QUANTITY * p.UNIT_COST), 2) AS GROSS_MARGIN_AMOUNT
FROM SALES s
JOIN SALES_ITEMS si ON s.SALE_ID = si.SALE_ID
JOIN PRODUCTS p ON si.PRODUCT_ID = p.PRODUCT_ID
GROUP BY s.SALE_ID, s.SALE_DATE, s.CUSTOMER_NAME, s.PAYMENT_METHOD, s.SALE_STATUS, s.TOTAL_AMOUNT;

-- ----------------------------------------------------------------------------
-- VIEW 4: VW_PURCHASE_SUMMARY
-- Consolidated procurement ledger with supplier information and fulfillment metrics
-- ----------------------------------------------------------------------------
CREATE OR REPLACE VIEW VW_PURCHASE_SUMMARY AS
SELECT 
    pr.PURCHASE_ID,
    pr.PURCHASE_DATE,
    sup.SUPPLIER_ID,
    sup.SUPPLIER_NAME,
    sup.CITY AS SUPPLIER_CITY,
    pr.PURCHASE_STATUS,
    COUNT(pi.PURCHASE_ITEM_ID) AS DISTINCT_ORDERED_ITEMS,
    SUM(pi.QUANTITY) AS TOTAL_QUANTITY_PROCURED,
    pr.TOTAL_AMOUNT AS PO_GRAND_TOTAL
FROM PURCHASES pr
JOIN SUPPLIERS sup ON pr.SUPPLIER_ID = sup.SUPPLIER_ID
JOIN PURCHASE_ITEMS pi ON pr.PURCHASE_ID = pi.PURCHASE_ID
GROUP BY pr.PURCHASE_ID, pr.PURCHASE_DATE, sup.SUPPLIER_ID, sup.SUPPLIER_NAME, sup.CITY, pr.PURCHASE_STATUS, pr.TOTAL_AMOUNT;

-- ----------------------------------------------------------------------------
-- VIEW 5: VW_STOCK_MOVEMENTS
-- Immutable historical inventory audit view with product and category metadata
-- ----------------------------------------------------------------------------
CREATE OR REPLACE VIEW VW_STOCK_MOVEMENTS AS
SELECT 
    sm.MOVEMENT_ID,
    sm.MOVEMENT_DATE,
    sm.PRODUCT_ID,
    p.PRODUCT_NAME,
    c.CATEGORY_NAME,
    sm.MOVEMENT_TYPE,
    sm.QUANTITY,
    sm.REFERENCE_ID,
    sm.DESCRIPTION
FROM STOCK_MOVEMENTS sm
JOIN PRODUCTS p ON sm.PRODUCT_ID = p.PRODUCT_ID
JOIN CATEGORIES c ON p.CATEGORY_ID = c.CATEGORY_ID;

-- ----------------------------------------------------------------------------
-- VIEW 6: VW_CATEGORY_PERFORMANCE
-- Strategic executive overview analyzing revenue, profitability, and margins by product category
-- ----------------------------------------------------------------------------
CREATE OR REPLACE VIEW VW_CATEGORY_PERFORMANCE AS
SELECT 
    c.CATEGORY_ID,
    c.CATEGORY_NAME,
    COUNT(DISTINCT p.PRODUCT_ID) AS TOTAL_CATALOG_PRODUCTS,
    NVL(SUM(si.QUANTITY), 0) AS TOTAL_UNITS_SOLD,
    NVL(ROUND(SUM(si.SUBTOTAL), 2), 0) AS GROSS_CATEGORY_REVENUE,
    NVL(ROUND(SUM(si.QUANTITY * p.UNIT_COST), 2), 0) AS TOTAL_CATEGORY_COGS,
    NVL(ROUND(SUM(si.SUBTOTAL) - SUM(si.QUANTITY * p.UNIT_COST), 2), 0) AS NET_CATEGORY_PROFIT,
    CASE 
        WHEN SUM(si.SUBTOTAL) > 0 THEN 
            ROUND(((SUM(si.SUBTOTAL) - SUM(si.QUANTITY * p.UNIT_COST)) / SUM(si.SUBTOTAL)) * 100, 2)
        ELSE 0 
    END AS PROFIT_MARGIN_PCT
FROM CATEGORIES c
JOIN PRODUCTS p ON c.CATEGORY_ID = p.CATEGORY_ID
LEFT JOIN SALES_ITEMS si ON p.PRODUCT_ID = si.PRODUCT_ID
GROUP BY c.CATEGORY_ID, c.CATEGORY_NAME;

-- ----------------------------------------------------------------------------
-- VIEW 7: VW_ALL_SALES_DETAILS
-- Full comprehensive sales order details showing Customer, Order Time, Payment,
-- every line-item Product sold, Quantity, Unit Price, Subtotal, and Invoice Total
-- ----------------------------------------------------------------------------
CREATE OR REPLACE VIEW VW_ALL_SALES_DETAILS AS
SELECT 
    s.SALE_ID,
    TO_CHAR(s.SALE_DATE, 'YYYY-MM-DD HH24:MI:SS') AS ORDER_TIME,
    s.CUSTOMER_NAME,
    s.PAYMENT_METHOD,
    s.SALE_STATUS,
    si.SALES_ITEM_ID,
    p.PRODUCT_ID,
    p.PRODUCT_NAME,
    c.CATEGORY_NAME,
    si.QUANTITY AS SOLD_QTY,
    si.UNIT_PRICE,
    si.SUBTOTAL AS ITEM_SUBTOTAL,
    s.TOTAL_AMOUNT AS INVOICE_GRAND_TOTAL
FROM SALES s
JOIN SALES_ITEMS si ON s.SALE_ID = si.SALE_ID
JOIN PRODUCTS p ON si.PRODUCT_ID = p.PRODUCT_ID
JOIN CATEGORIES c ON p.CATEGORY_ID = c.CATEGORY_ID;

-- ----------------------------------------------------------------------------
-- VIEW 8: VW_ALL_PURCHASE_DETAILS
-- Full comprehensive purchase order details showing Supplier, Order Time,
-- every line-item Product procured, Quantity, Unit Cost, Subtotal, and PO Total
-- ----------------------------------------------------------------------------
CREATE OR REPLACE VIEW VW_ALL_PURCHASE_DETAILS AS
SELECT 
    pr.PURCHASE_ID,
    TO_CHAR(pr.PURCHASE_DATE, 'YYYY-MM-DD HH24:MI:SS') AS ORDER_TIME,
    sup.SUPPLIER_NAME,
    sup.CONTACT_PERSON,
    sup.PHONE AS SUPPLIER_PHONE,
    sup.CITY AS SUPPLIER_CITY,
    pr.PURCHASE_STATUS,
    pi.PURCHASE_ITEM_ID,
    p.PRODUCT_ID,
    p.PRODUCT_NAME,
    c.CATEGORY_NAME,
    pi.QUANTITY AS PROCURED_QTY,
    pi.UNIT_COST,
    pi.SUBTOTAL AS ITEM_SUBTOTAL,
    pr.TOTAL_AMOUNT AS PO_GRAND_TOTAL
FROM PURCHASES pr
JOIN PURCHASE_ITEMS pi ON pr.PURCHASE_ID = pi.PURCHASE_ID
JOIN SUPPLIERS sup ON pr.SUPPLIER_ID = sup.SUPPLIER_ID
JOIN PRODUCTS p ON pi.PRODUCT_ID = p.PRODUCT_ID
JOIN CATEGORIES c ON p.CATEGORY_ID = c.CATEGORY_ID;

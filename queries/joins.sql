-- ============================================================================
-- SCRIPT: joins.sql
-- PROJECT: SmartStock - Oracle Inventory Management System
-- PURPOSE: Demonstrating INNER, LEFT, and RIGHT Relational Joins
-- COMPATIBILITY: Oracle Database 19c / 21c / 23ai
-- ============================================================================

-- 1. INNER JOIN: Products with Category classification
SELECT 
    p.product_id,
    p.product_name,
    c.category_name,
    p.unit_price,
    p.unit_cost,
    p.reorder_level
FROM PRODUCTS p
INNER JOIN CATEGORIES c ON p.category_id = c.category_id
ORDER BY c.category_name, p.product_name;

-- 2. INNER JOIN: Product with Live Inventory Stock Position
SELECT 
    p.product_id,
    p.product_name,
    c.category_name,
    i.quantity_available,
    p.reorder_level,
    CASE 
        WHEN i.quantity_available = 0 THEN 'OUT OF STOCK'
        WHEN i.quantity_available <= p.reorder_level THEN 'LOW STOCK'
        ELSE 'SUFFICIENT'
    END AS stock_status,
    i.last_updated
FROM PRODUCTS p
INNER JOIN CATEGORIES c ON p.category_id = c.category_id
INNER JOIN INVENTORY i ON p.product_id = i.product_id
ORDER BY i.quantity_available ASC;

-- 3. INNER JOIN: Multi-table Sales Transaction breakdown
SELECT 
    s.sale_id,
    s.sale_date,
    s.customer_name,
    s.payment_method,
    si.sales_item_id,
    p.product_name,
    c.category_name,
    si.quantity,
    si.unit_price,
    si.subtotal
FROM SALES s
INNER JOIN SALES_ITEMS si ON s.sale_id = si.sale_id
INNER JOIN PRODUCTS p ON si.product_id = p.product_id
INNER JOIN CATEGORIES c ON p.category_id = c.category_id
ORDER BY s.sale_id DESC, si.sales_item_id ASC;

-- 4. INNER JOIN: Multi-table Purchase Orders with Supplier details
SELECT 
    pr.purchase_id,
    pr.purchase_date,
    sup.supplier_name,
    sup.contact_person,
    sup.city,
    p.product_name,
    pi.quantity,
    pi.unit_cost,
    pi.subtotal
FROM PURCHASES pr
INNER JOIN SUPPLIERS sup ON pr.supplier_id = sup.supplier_id
INNER JOIN PURCHASE_ITEMS pi ON pr.purchase_id = pi.purchase_id
INNER JOIN PRODUCTS p ON pi.product_id = p.product_id
ORDER BY pr.purchase_id DESC;

-- 5. LEFT OUTER JOIN: Products with Sales quantity (including unsold products if any)
SELECT 
    p.product_id,
    p.product_name,
    c.category_name,
    NVL(SUM(si.quantity), 0) AS total_units_sold,
    NVL(SUM(si.subtotal), 0) AS total_sales_revenue
FROM PRODUCTS p
INNER JOIN CATEGORIES c ON p.category_id = c.category_id
LEFT OUTER JOIN SALES_ITEMS si ON p.product_id = si.product_id
GROUP BY p.product_id, p.product_name, c.category_name
ORDER BY total_sales_revenue DESC;

-- 6. RIGHT OUTER JOIN: All Categories and associated active product count
SELECT 
    c.category_id,
    c.category_name,
    COUNT(p.product_id) AS total_products_in_catalog
FROM PRODUCTS p
RIGHT OUTER JOIN CATEGORIES c ON p.category_id = c.category_id
GROUP BY c.category_id, c.category_name
ORDER BY c.category_id ASC;

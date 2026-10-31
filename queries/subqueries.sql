-- ============================================================================
-- SCRIPT: subqueries.sql
-- PROJECT: SmartStock - Oracle Inventory Management System
-- PURPOSE: Single-row, Multi-row, Correlated Subqueries & EXISTS
-- COMPATIBILITY: Oracle Database 19c / 21c / 23ai
-- ============================================================================

-- 1. Single-Row Subquery: Products priced higher than average catalog price
SELECT 
    product_id,
    product_name,
    unit_price,
    (SELECT ROUND(AVG(unit_price), 2) FROM PRODUCTS) AS catalog_avg_price
FROM PRODUCTS
WHERE unit_price > (SELECT AVG(unit_price) FROM PRODUCTS)
ORDER BY unit_price DESC;

-- 2. Multi-Row Subquery: Suppliers who have delivered products in 'Gaming & Consoles'
SELECT 
    supplier_id,
    supplier_name,
    city
FROM SUPPLIERS
WHERE supplier_id IN (
    SELECT DISTINCT pr.supplier_id
    FROM PURCHASES pr
    JOIN PURCHASE_ITEMS pi ON pr.purchase_id = pi.purchase_id
    JOIN PRODUCTS p ON pi.product_id = p.product_id
    JOIN CATEGORIES c ON p.category_id = c.category_id
    WHERE c.category_name = 'Gaming & Consoles'
)
ORDER BY supplier_name;

-- 3. Correlated Subquery: Products whose price is higher than category average
SELECT 
    p1.product_id,
    p1.product_name,
    p1.category_id,
    p1.unit_price,
    (
        SELECT ROUND(AVG(p2.unit_price), 2)
        FROM PRODUCTS p2
        WHERE p2.category_id = p1.category_id
    ) AS category_avg_price
FROM PRODUCTS p1
WHERE p1.unit_price > (
    SELECT AVG(p2.unit_price)
    FROM PRODUCTS p2
    WHERE p2.category_id = p1.category_id
)
ORDER BY p1.category_id, p1.unit_price DESC;

-- 4. Correlated Subquery with EXISTS: Suppliers with at least one high-value purchase (> 150,000 INR)
SELECT 
    s.supplier_id,
    s.supplier_name,
    s.phone
FROM SUPPLIERS s
WHERE EXISTS (
    SELECT 1 
    FROM PURCHASES pr 
    WHERE pr.supplier_id = s.supplier_id 
      AND pr.total_amount > 150000
)
ORDER BY s.supplier_name;

-- 5. NOT EXISTS: Find any products that have never been sold
SELECT 
    p.product_id,
    p.product_name,
    p.unit_price
FROM PRODUCTS p
WHERE NOT EXISTS (
    SELECT 1 
    FROM SALES_ITEMS si 
    WHERE si.product_id = p.product_id
);

-- 6. Subquery in FROM clause (Inline View): Calculate total profit per product
SELECT 
    v.product_id,
    v.product_name,
    v.total_sold,
    v.revenue,
    v.cost,
    (v.revenue - v.cost) AS net_profit
FROM (
    SELECT 
        p.product_id,
        p.product_name,
        SUM(si.quantity) AS total_sold,
        SUM(si.subtotal) AS revenue,
        SUM(si.quantity * p.unit_cost) AS cost
    FROM PRODUCTS p
    JOIN SALES_ITEMS si ON p.product_id = si.product_id
    GROUP BY p.product_id, p.product_name
) v
ORDER BY net_profit DESC;

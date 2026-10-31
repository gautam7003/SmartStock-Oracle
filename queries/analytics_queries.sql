-- ============================================================================
-- SCRIPT: analytics_queries.sql
-- PROJECT: SmartStock - Oracle Inventory Management System
-- PURPOSE: Advanced Analytical Queries Addressing All 20 Master Specifications
-- FEATURES: Analytical / Window Functions (RANK, DENSE_RANK, ROW_NUMBER, SUM OVER),
--           CASE Statements, Rollup, Subqueries, Joins
-- COMPATIBILITY: Oracle Database 19c / 21c / 23ai
-- ============================================================================

-- ============================================================================
-- 1. Display All Products
-- ============================================================================
SELECT 
    product_id,
    product_name,
    category_id,
    unit_price,
    unit_cost,
    reorder_level,
    product_status,
    created_date
FROM PRODUCTS
ORDER BY product_id ASC;

-- ============================================================================
-- 2. Display Products by Category
-- ============================================================================
SELECT 
    c.category_name,
    p.product_id,
    p.product_name,
    p.unit_price,
    p.product_status
FROM PRODUCTS p
JOIN CATEGORIES c ON p.category_id = c.category_id
ORDER BY c.category_name, p.product_name;

-- ============================================================================
-- 3. Display Supplier Information
-- ============================================================================
SELECT 
    supplier_id,
    supplier_name,
    contact_person,
    phone,
    email,
    city
FROM SUPPLIERS
ORDER BY supplier_id;

-- ============================================================================
-- 4. Display Available Stock
-- ============================================================================
SELECT 
    p.product_id,
    p.product_name,
    c.category_name,
    i.quantity_available,
    i.last_updated
FROM INVENTORY i
JOIN PRODUCTS p ON i.product_id = p.product_id
JOIN CATEGORIES c ON p.category_id = c.category_id
ORDER BY i.quantity_available DESC;

-- ============================================================================
-- 5. Find Low-Stock Products (Quantity <= Reorder Level)
-- ============================================================================
SELECT 
    p.product_id,
    p.product_name,
    c.category_name,
    i.quantity_available,
    p.reorder_level,
    (p.reorder_level - i.quantity_available) AS deficit_quantity,
    CASE 
        WHEN i.quantity_available = 0 THEN 'CRITICAL: OUT OF STOCK'
        ELSE 'WARNING: BELOW REORDER LEVEL'
    END AS severity_alert
FROM INVENTORY i
JOIN PRODUCTS p ON i.product_id = p.product_id
JOIN CATEGORIES c ON p.category_id = c.category_id
WHERE i.quantity_available <= p.reorder_level
ORDER BY i.quantity_available ASC;

-- ============================================================================
-- 6. Calculate Total Inventory Value (Retail & Cost Valuation)
-- ============================================================================
SELECT 
    SUM(i.quantity_available * p.unit_cost) AS total_inventory_cost_value,
    SUM(i.quantity_available * p.unit_price) AS total_inventory_retail_value,
    SUM(i.quantity_available * (p.unit_price - p.unit_cost)) AS total_projected_profit
FROM INVENTORY i
JOIN PRODUCTS p ON i.product_id = p.product_id;

-- ============================================================================
-- 7. Calculate Total Purchase Amount
-- ============================================================================
SELECT 
    COUNT(purchase_id) AS total_procurement_orders,
    SUM(total_amount) AS grand_total_purchases,
    ROUND(AVG(total_amount), 2) AS avg_purchase_value
FROM PURCHASES
WHERE purchase_status = 'COMPLETED';

-- ============================================================================
-- 8. Calculate Total Sales
-- ============================================================================
SELECT 
    COUNT(sale_id) AS total_sales_orders,
    SUM(total_amount) AS grand_total_sales,
    ROUND(AVG(total_amount), 2) AS avg_sale_value
FROM SALES
WHERE sale_status = 'COMPLETED';

-- ============================================================================
-- 9. Find the Most Sold Products (Ranked by Total Quantity Sold)
-- ============================================================================
SELECT 
    p.product_id,
    p.product_name,
    c.category_name,
    SUM(si.quantity) AS total_quantity_sold,
    SUM(si.subtotal) AS total_revenue,
    DENSE_RANK() OVER (ORDER BY SUM(si.quantity) DESC) AS sales_rank
FROM SALES_ITEMS si
JOIN PRODUCTS p ON si.product_id = p.product_id
JOIN CATEGORIES c ON p.category_id = c.category_id
GROUP BY p.product_id, p.product_name, c.category_name
ORDER BY total_quantity_sold DESC;

-- ============================================================================
-- 10. Find the Least Sold Products (Bottom Performers)
-- ============================================================================
SELECT 
    p.product_id,
    p.product_name,
    c.category_name,
    NVL(SUM(si.quantity), 0) AS total_quantity_sold,
    DENSE_RANK() OVER (ORDER BY NVL(SUM(si.quantity), 0) ASC) AS bottom_rank
FROM PRODUCTS p
JOIN CATEGORIES c ON p.category_id = c.category_id
LEFT JOIN SALES_ITEMS si ON p.product_id = si.product_id
GROUP BY p.product_id, p.product_name, c.category_name
ORDER BY total_quantity_sold ASC;

-- ============================================================================
-- 11. Calculate Category-Wise Sales
-- ============================================================================
SELECT 
    c.category_id,
    c.category_name,
    SUM(si.quantity) AS total_units_sold,
    ROUND(SUM(si.subtotal), 2) AS total_revenue,
    ROUND(SUM(si.subtotal) * 100.0 / SUM(SUM(si.subtotal)) OVER (), 2) AS pct_of_grand_sales
FROM CATEGORIES c
JOIN PRODUCTS p ON c.category_id = p.category_id
JOIN SALES_ITEMS si ON p.product_id = si.product_id
GROUP BY c.category_id, c.category_name
ORDER BY total_revenue DESC;

-- ============================================================================
-- 12. Calculate Supplier-Wise Purchases
-- ============================================================================
SELECT 
    sup.supplier_id,
    sup.supplier_name,
    sup.city,
    COUNT(pr.purchase_id) AS purchase_order_count,
    ROUND(SUM(pr.total_amount), 2) AS total_purchased_amount
FROM SUPPLIERS sup
JOIN PURCHASES pr ON sup.supplier_id = pr.supplier_id
GROUP BY sup.supplier_id, sup.supplier_name, sup.city
ORDER BY total_purchased_amount DESC;

-- ============================================================================
-- 13. Calculate Monthly Sales
-- ============================================================================
SELECT 
    TO_CHAR(sale_date, 'YYYY-MM') AS sale_month,
    COUNT(sale_id) AS number_of_orders,
    ROUND(SUM(total_amount), 2) AS total_monthly_sales,
    ROUND(AVG(total_amount), 2) AS avg_order_ticket
FROM SALES
GROUP BY TO_CHAR(sale_date, 'YYYY-MM')
ORDER BY sale_month ASC;

-- ============================================================================
-- 14. Calculate Daily Sales
-- ============================================================================
SELECT 
    TRUNC(sale_date) AS transaction_date,
    COUNT(sale_id) AS orders_count,
    ROUND(SUM(total_amount), 2) AS daily_revenue
FROM SALES
GROUP BY TRUNC(sale_date)
ORDER BY transaction_date DESC;

-- ============================================================================
-- 15. Calculate Average Sales (Daily & Per-Order Average)
-- ============================================================================
SELECT 
    ROUND(AVG(total_amount), 2) AS overall_avg_per_order,
    ROUND(SUM(total_amount) / COUNT(DISTINCT TRUNC(sale_date)), 2) AS avg_revenue_per_active_day
FROM SALES;

-- ============================================================================
-- 16. Find Products with Zero Stock
-- ============================================================================
SELECT 
    p.product_id,
    p.product_name,
    c.category_name,
    i.quantity_available,
    i.last_updated
FROM INVENTORY i
JOIN PRODUCTS p ON i.product_id = p.product_id
JOIN CATEGORIES c ON p.category_id = c.category_id
WHERE i.quantity_available = 0;

-- ============================================================================
-- 17. Find Products Requiring Reorder
-- ============================================================================
SELECT 
    p.product_id,
    p.product_name,
    i.quantity_available,
    p.reorder_level,
    (p.reorder_level * 2 - i.quantity_available) AS recommended_reorder_qty,
    p.unit_cost,
    ROUND((p.reorder_level * 2 - i.quantity_available) * p.unit_cost, 2) AS estimated_procurement_cost
FROM INVENTORY i
JOIN PRODUCTS p ON i.product_id = p.product_id
WHERE i.quantity_available <= p.reorder_level
ORDER BY i.quantity_available ASC;

-- ============================================================================
-- 18. Display Stock Movement History (Audit Trail)
-- ============================================================================
SELECT 
    sm.movement_id,
    sm.movement_date,
    p.product_name,
    sm.movement_type,
    sm.quantity,
    sm.reference_id,
    sm.description
FROM STOCK_MOVEMENTS sm
JOIN PRODUCTS p ON sm.product_id = p.product_id
ORDER BY sm.movement_id DESC;

-- ============================================================================
-- 19. Find Top Five Selling Products (Using Window Function ROW_NUMBER)
-- ============================================================================
SELECT 
    ranking,
    product_id,
    product_name,
    category_name,
    units_sold,
    gross_revenue
FROM (
    SELECT 
        ROW_NUMBER() OVER (ORDER BY SUM(si.quantity) DESC) AS ranking,
        p.product_id,
        p.product_name,
        c.category_name,
        SUM(si.quantity) AS units_sold,
        ROUND(SUM(si.subtotal), 2) AS gross_revenue
    FROM SALES_ITEMS si
    JOIN PRODUCTS p ON si.product_id = p.product_id
    JOIN CATEGORIES c ON p.category_id = c.category_id
    GROUP BY p.product_id, p.product_name, c.category_name
)
WHERE ranking <= 5;

-- ============================================================================
-- 20. Calculate Total Inventory Cost
-- ============================================================================
SELECT 
    ROUND(SUM(i.quantity_available * p.unit_cost), 2) AS total_inventory_cost_basis,
    COUNT(p.product_id) AS distinct_products_counted,
    SUM(i.quantity_available) AS total_units_in_warehouse
FROM INVENTORY i
JOIN PRODUCTS p ON i.product_id = p.product_id;

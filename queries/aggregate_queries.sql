-- ============================================================================
-- SCRIPT: aggregate_queries.sql
-- PROJECT: SmartStock - Oracle Inventory Management System
-- PURPOSE: Grouping, Aggregate Functions (SUM, AVG, MIN, MAX, COUNT), and HAVING
-- COMPATIBILITY: Oracle Database 19c / 21c / 23ai
-- ============================================================================

-- 1. Grand Total Inventory Valuation & Metrics
SELECT 
    COUNT(p.product_id) AS total_distinct_products,
    SUM(i.quantity_available) AS total_physical_units,
    ROUND(SUM(i.quantity_available * p.unit_cost), 2) AS total_inventory_cost_value,
    ROUND(SUM(i.quantity_available * p.unit_price), 2) AS total_inventory_retail_value,
    ROUND(SUM(i.quantity_available * (p.unit_price - p.unit_cost)), 2) AS potential_stock_margin
FROM INVENTORY i
JOIN PRODUCTS p ON i.product_id = p.product_id;

-- 2. Category-Wise Sales Performance (Units Sold, Revenue, and Average Order Size)
SELECT 
    c.category_id,
    c.category_name,
    COUNT(DISTINCT s.sale_id) AS distinct_invoices,
    SUM(si.quantity) AS total_units_sold,
    ROUND(SUM(si.subtotal), 2) AS total_category_revenue,
    ROUND(AVG(si.unit_price), 2) AS avg_item_selling_price
FROM CATEGORIES c
JOIN PRODUCTS p ON c.category_id = p.category_id
JOIN SALES_ITEMS si ON p.product_id = si.product_id
JOIN SALES s ON si.sale_id = s.sale_id
GROUP BY c.category_id, c.category_name
ORDER BY total_category_revenue DESC;

-- 3. Supplier Procurement Totals with HAVING Filter (> 300,000 INR spend)
SELECT 
    sup.supplier_id,
    sup.supplier_name,
    COUNT(pr.purchase_id) AS total_orders_placed,
    SUM(pr.total_amount) AS total_procurement_cost,
    ROUND(AVG(pr.total_amount), 2) AS avg_order_value
FROM SUPPLIERS sup
JOIN PURCHASES pr ON sup.supplier_id = pr.supplier_id
GROUP BY sup.supplier_id, sup.supplier_name
HAVING SUM(pr.total_amount) > 300000
ORDER BY total_procurement_cost DESC;

-- 4. Payment Method Breakdown (Revenue contribution and transaction volume)
SELECT 
    payment_method,
    COUNT(sale_id) AS total_transactions,
    ROUND(SUM(total_amount), 2) AS total_revenue_collected,
    ROUND(AVG(total_amount), 2) AS average_ticket_size,
    ROUND((SUM(total_amount) / (SELECT SUM(total_amount) FROM SALES)) * 100, 2) AS revenue_percentage
FROM SALES
GROUP BY payment_method
ORDER BY total_revenue_collected DESC;

-- 5. Monthly Sales Aggregation
SELECT 
    TO_CHAR(sale_date, 'YYYY-MM') AS sale_month,
    COUNT(sale_id) AS total_orders,
    ROUND(SUM(total_amount), 2) AS monthly_revenue,
    ROUND(AVG(total_amount), 2) AS avg_daily_order_value
FROM SALES
GROUP BY TO_CHAR(sale_date, 'YYYY-MM')
ORDER BY sale_month ASC;

-- 6. Daily Sales Aggregation (Last 30 recorded days)
SELECT 
    TRUNC(sale_date) AS sale_day,
    COUNT(sale_id) AS orders_count,
    ROUND(SUM(total_amount), 2) AS daily_revenue
FROM SALES
GROUP BY TRUNC(sale_date)
ORDER BY sale_day DESC;

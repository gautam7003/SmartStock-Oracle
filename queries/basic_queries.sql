-- ============================================================================
-- SCRIPT: basic_queries.sql
-- PROJECT: SmartStock - Oracle Inventory Management System
-- PURPOSE: Foundational Retrieval, Filtering, and Sorting Queries
-- COMPATIBILITY: Oracle Database 19c / 21c / 23ai
-- ============================================================================

-- 1. Display all products with category identifiers, prices, and status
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

-- 2. Display all active products sorted by selling price descending
SELECT 
    product_id,
    product_name,
    unit_price,
    unit_cost,
    (unit_price - unit_cost) AS unit_margin
FROM PRODUCTS
WHERE product_status = 'ACTIVE'
ORDER BY unit_price DESC;

-- 3. Display supplier details with complete communication info
SELECT 
    supplier_id,
    supplier_name,
    contact_person,
    phone,
    email,
    city
FROM SUPPLIERS
ORDER BY supplier_name ASC;

-- 4. Display distinct cities where suppliers operate
SELECT DISTINCT 
    city
FROM SUPPLIERS
ORDER BY city ASC;

-- 5. Display recent sales transactions with payment channels
SELECT 
    sale_id,
    customer_name,
    sale_date,
    total_amount,
    payment_method,
    sale_status
FROM SALES
WHERE sale_date >= TO_DATE('2026-08-01', 'YYYY-MM-DD')
ORDER BY sale_date DESC;

-- 6. Display purchase orders above 100,000 INR
SELECT 
    purchase_id,
    supplier_id,
    purchase_date,
    total_amount,
    purchase_status
FROM PURCHASES
WHERE total_amount > 100000
ORDER BY total_amount DESC;

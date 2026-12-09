-- Local verification script (DO NOT include in final submission folder)
-- Run in psql after schema.sql and seed.sql: \i checks.sql

-- 1. Row counts per table
-- Expected: categories=9, branches=7, pharmacists=13, customers=95, products=32, sales=281, sale_items=571
SELECT 'categories' AS table_name, COUNT(*) AS row_count FROM categories
UNION ALL
SELECT 'branches', COUNT(*) FROM branches
UNION ALL
SELECT 'pharmacists', COUNT(*) FROM pharmacists
UNION ALL
SELECT 'customers', COUNT(*) FROM customers
UNION ALL
SELECT 'products', COUNT(*) FROM products
UNION ALL
SELECT 'sales', COUNT(*) FROM sales
UNION ALL
SELECT 'sale_items', COUNT(*) FROM sale_items;

-- 2. Total deduplicated revenue check
-- Expected: 216201.60
SELECT SUM(unit_price * quantity_sold) AS total_dedup_revenue
FROM sale_items;

-- 3. Referential integrity / orphan checks (all 7 queries must return 0)
SELECT COUNT(*) AS orphan_sale_items_no_sale
FROM sale_items si
LEFT JOIN sales s ON si.sale_id = s.sale_id
WHERE s.sale_id IS NULL;

SELECT COUNT(*) AS orphan_sales_no_branch
FROM sales s
LEFT JOIN branches b ON s.branch_id = b.branch_id
WHERE b.branch_id IS NULL;

SELECT COUNT(*) AS orphan_sales_no_pharmacist
FROM sales s
LEFT JOIN pharmacists ph ON s.pharmacist_id = ph.pharmacist_id
WHERE ph.pharmacist_id IS NULL;

SELECT COUNT(*) AS orphan_sale_items_no_product
FROM sale_items si
LEFT JOIN products p ON si.product_id = p.product_id
WHERE p.product_id IS NULL;

SELECT COUNT(*) AS orphan_products_no_category
FROM products p
LEFT JOIN categories c ON p.category_id = c.category_id
WHERE c.category_id IS NULL;

SELECT COUNT(*) AS orphan_pharmacists_no_branch
FROM pharmacists ph
LEFT JOIN branches b ON ph.branch_id = b.branch_id
WHERE b.branch_id IS NULL;

SELECT COUNT(*) AS orphan_sales_missing_customer
FROM sales s
LEFT JOIN customers cu ON s.customer_id = cu.customer_id
WHERE s.customer_id IS NOT NULL
  AND cu.customer_id IS NULL;
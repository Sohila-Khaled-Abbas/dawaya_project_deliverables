-- Dawaya Pharmacy Sprint 2 - Staging Load & 3NF Migration Script
-- Run second in psql from dawaya_project_deliverables/: \i scripts/seed.sql

BEGIN;

CREATE TEMP TABLE stg_flat_sales (
    transaction_id TEXT,
    transaction_date TEXT,
    branch_id TEXT,
    branch_name TEXT,
    branch_address TEXT,
    pharmacist_id TEXT,
    pharmacist_name TEXT,
    customer_id TEXT,
    customer_name TEXT,
    customer_phone TEXT,
    payment_method TEXT,
    product_id TEXT,
    product_name TEXT,
    category_name TEXT,
    unit_price TEXT,
    quantity_sold TEXT,
    total_line_price TEXT
);

\copy stg_flat_sales FROM 'data/flat_sales_export.csv' WITH (FORMAT csv, HEADER true);

-- 1. Load distinct categories
INSERT INTO categories (category_name)
SELECT DISTINCT TRIM(category_name)
FROM stg_flat_sales
ORDER BY TRIM(category_name);

-- 2. Load canonical branches from CSV + reference branch BR-07
INSERT INTO branches (branch_code, branch_name, branch_address, opened_date)
SELECT
    TRIM(branch_id),
    MIN(TRIM(branch_name)),
    MIN(TRIM(branch_address)),
    NULL::DATE
FROM stg_flat_sales
GROUP BY TRIM(branch_id)
ORDER BY TRIM(branch_id);

INSERT INTO branches (branch_code, branch_name, branch_address, opened_date)
VALUES ('BR-07', 'Dawaya New Capital', 'Downtown Mall, R7, New Administrative Capital', DATE '2026-10-01');

-- 3. Load canonical pharmacists from CSV + reference pharmacist PH-0113
INSERT INTO pharmacists (pharmacist_code, pharmacist_name, branch_id)
SELECT
    TRIM(s.pharmacist_id),
    MIN(TRIM(s.pharmacist_name)),
    b.branch_id
FROM stg_flat_sales s
INNER JOIN branches b
    ON b.branch_code = TRIM(s.branch_id)
GROUP BY TRIM(s.pharmacist_id), b.branch_id
ORDER BY TRIM(s.pharmacist_id);

INSERT INTO pharmacists (pharmacist_code, pharmacist_name, branch_id)
SELECT
    'PH-0113',
    'Mai Hossam',
    b.branch_id
FROM branches b
WHERE b.branch_code = 'BR-07';

-- 4. Load loyalty customers with phones normalized to 11-digit 01XXXXXXXXX
INSERT INTO customers (customer_code, customer_name, customer_phone)
SELECT
    TRIM(customer_id),
    MIN(TRIM(customer_name)),
    MIN(
        REGEXP_REPLACE(
            REGEXP_REPLACE(TRIM(customer_phone), '[^0-9]', '', 'g'),
            '^20([0-9]{10})$',
            '0\1'
        )
    )
FROM stg_flat_sales
WHERE NULLIF(TRIM(customer_id), '') IS NOT NULL
GROUP BY TRIM(customer_id)
ORDER BY TRIM(customer_id);

-- 5. Load canonical products with latest official list price per SKU
INSERT INTO products (product_code, product_name, category_id, unit_price)
SELECT
    TRIM(s.product_id),
    MIN(TRIM(s.product_name)),
    c.category_id,
    (
        SELECT s2.unit_price::NUMERIC(10, 2)
        FROM stg_flat_sales s2
        WHERE TRIM(s2.product_id) = TRIM(s.product_id)
        ORDER BY s2.transaction_date::TIMESTAMP DESC, s2.transaction_id DESC
        LIMIT 1
    )
FROM stg_flat_sales s
INNER JOIN categories c
    ON c.category_name = TRIM(s.category_name)
GROUP BY TRIM(s.product_id), c.category_id
ORDER BY TRIM(s.product_id);

-- 6. Load distinct sale headers (guest checkouts keep customer_id NULL)
INSERT INTO sales (transaction_code, transaction_date, branch_id, pharmacist_id, customer_id, payment_method)
SELECT DISTINCT
    TRIM(s.transaction_id),
    s.transaction_date::TIMESTAMP,
    b.branch_id,
    p.pharmacist_id,
    c.customer_id,
    TRIM(s.payment_method)
FROM stg_flat_sales s
INNER JOIN branches b
    ON b.branch_code = TRIM(s.branch_id)
INNER JOIN pharmacists p
    ON p.pharmacist_code = TRIM(s.pharmacist_id)
LEFT JOIN customers c
    ON c.customer_code = NULLIF(TRIM(s.customer_id), '')
ORDER BY TRIM(s.transaction_id);

-- 7. Load deduplicated sale line items (historical unit_price preserved; total_line_price omitted)
INSERT INTO sale_items (sale_id, product_id, unit_price, quantity_sold)
SELECT
    sa.sale_id,
    pr.product_id,
    dedup.unit_price::NUMERIC(10, 2),
    dedup.quantity_sold::INTEGER
FROM (
    SELECT DISTINCT
        TRIM(transaction_id) AS transaction_id,
        transaction_date,
        TRIM(branch_id) AS branch_id,
        TRIM(branch_name) AS branch_name,
        TRIM(branch_address) AS branch_address,
        TRIM(pharmacist_id) AS pharmacist_id,
        TRIM(pharmacist_name) AS pharmacist_name,
        NULLIF(TRIM(customer_id), '') AS customer_id,
        NULLIF(TRIM(customer_name), '') AS customer_name,
        NULLIF(TRIM(customer_phone), '') AS customer_phone,
        TRIM(payment_method) AS payment_method,
        TRIM(product_id) AS product_id,
        TRIM(product_name) AS product_name,
        TRIM(category_name) AS category_name,
        TRIM(unit_price) AS unit_price,
        TRIM(quantity_sold) AS quantity_sold,
        TRIM(total_line_price) AS total_line_price
    FROM stg_flat_sales
) dedup
INNER JOIN sales sa
    ON sa.transaction_code = dedup.transaction_id
INNER JOIN products pr
    ON pr.product_code = dedup.product_id
ORDER BY sa.sale_id, pr.product_id;

DROP TABLE stg_flat_sales;

COMMIT;
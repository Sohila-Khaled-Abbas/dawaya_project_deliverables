-- Dawaya Pharmacy Sprint 2 - Business Questions (PostgreSQL)
-- Run third in psql: \i scripts/queries.sql

-- ============================================================================
-- PART 1: Filtering and sorting (WHERE, AND/OR, ORDER BY)
-- ============================================================================

-- Q1: List every product whose current unit price is above EGP 300, with its category, sorted from the most expensive.
-- Expected result: 10 rows (top: SKU-1027 La Roche-Posay Anthelios SPF50 at EGP 1120.00; bottom: SKU-1008 Lipitor 20mg 30 Tabs at EGP 336.00).
-- Business insight: High-ticket items cluster in Skin Care, Diabetes, Baby Care, and Supplements, making accurate master pricing critical to prevent costly billing errors.
SELECT
    p.product_code,
    p.product_name,
    c.category_name,
    p.unit_price AS current_unit_price
FROM products p
INNER JOIN categories c
    ON p.category_id = c.category_id
WHERE p.unit_price > 300.00
ORDER BY p.unit_price DESC, p.product_code ASC;

-- Q2: List all transactions at Dawaya Heliopolis in August 2026 with their date, pharmacist and payment method, newest first.
-- Expected result: 21 rows (from TXN-7362 on 2026-08-31 15:01 down to TXN-7205 on 2026-08-04 18:52).
-- Business insight: Cash still accounts for over half of branch checkouts (11 of 21), indicating strong potential to promote digital InstaPay and card adoption.
SELECT
    s.transaction_code,
    s.transaction_date,
    ph.pharmacist_name,
    s.payment_method
FROM sales s
INNER JOIN branches b
    ON s.branch_id = b.branch_id
INNER JOIN pharmacists ph
    ON s.pharmacist_id = ph.pharmacist_id
WHERE b.branch_name = 'Dawaya Heliopolis'
  AND s.transaction_date >= TIMESTAMP '2026-08-01 00:00:00'
  AND s.transaction_date < TIMESTAMP '2026-09-01 00:00:00'
ORDER BY s.transaction_date DESC;

-- Q3: List the guest checkouts (no loyalty customer) that were paid in cash at Dawaya Nasr City or Dawaya Dokki, sorted by date.
-- Expected result: 11 rows (8 at Dawaya Nasr City, 3 at Dawaya Dokki, from 2026-07-18 to 2026-09-29).
-- Business insight: Converting recurring walk-in cash buyers at Nasr City into registered loyalty members represents an immediate customer-retention opportunity.
SELECT
    s.transaction_code,
    s.transaction_date,
    b.branch_name,
    ph.pharmacist_name,
    s.payment_method
FROM sales s
INNER JOIN branches b
    ON s.branch_id = b.branch_id
INNER JOIN pharmacists ph
    ON s.pharmacist_id = ph.pharmacist_id
WHERE s.customer_id IS NULL
  AND s.payment_method = 'Cash'
  AND (b.branch_name = 'Dawaya Nasr City' OR b.branch_name = 'Dawaya Dokki')
ORDER BY s.transaction_date ASC;

-- ============================================================================
-- PART 2: Aggregation (GROUP BY, HAVING, SUM, COUNT, AVG)
-- ============================================================================

-- Q4: For each branch, show the total revenue and the number of transactions. Show only branches with more than 35 transactions, highest revenue first.
-- Expected result: 4 rows (Dawaya Nasr City: EGP 56864.60, 72 txns; Dawaya Heliopolis: EGP 49893.60, 63 txns; Dawaya Maadi: EGP 35476.00, 49 txns; Dawaya Mansoura: EGP 30500.00, 38 txns).
-- Business insight: Nasr City and Heliopolis generate 49.4% of total chain revenue, justifying priority inventory allocation.
SELECT
    b.branch_code,
    b.branch_name,
    SUM(si.unit_price * si.quantity_sold) AS total_revenue,
    COUNT(DISTINCT s.sale_id) AS transaction_count
FROM branches b
INNER JOIN sales s
    ON b.branch_id = s.branch_id
INNER JOIN sale_items si
    ON s.sale_id = si.sale_id
GROUP BY b.branch_id, b.branch_code, b.branch_name
HAVING COUNT(DISTINCT s.sale_id) > 35
ORDER BY total_revenue DESC;

-- Q5: For each product category, show the total quantity sold and the average unit price. Show only categories with more than 90 units sold.
-- Expected result: 6 rows (Cold & Flu: 137 units, avg EGP 55.52; Baby Care: 124, EGP 369.96; Vitamins & Supplements: 114, EGP 354.16; Pain Relief: 102, EGP 63.14; Diabetes: 96, EGP 433.29; Cardiovascular: 91, EGP 155.83).
-- Business insight: High-volume OTC remedies drive footfall, while Baby Care and Supplements combine high volume with strong unit prices.
SELECT
    c.category_name,
    SUM(si.quantity_sold) AS total_quantity_sold,
    ROUND(AVG(si.unit_price), 2) AS avg_unit_price
FROM categories c
INNER JOIN products p
    ON c.category_id = p.category_id
INNER JOIN sale_items si
    ON p.product_id = si.product_id
GROUP BY c.category_id, c.category_name
HAVING SUM(si.quantity_sold) > 90
ORDER BY total_quantity_sold DESC;

-- Q6: For each pharmacist, show the total revenue they handled and their average transaction value. Show only pharmacists above EGP 15,000.
-- Expected result: 6 rows (Amina Mansour: EGP 31348.00, avg EGP 729.02; Mostafa Ramadan: EGP 29635.00, EGP 800.95; Heba Lotfy: EGP 27229.60, EGP 777.99; Karim Fathy: EGP 22247.00, EGP 967.26; Salma Abdelrahman: EGP 20551.00, EGP 733.96; Mohamed Saber: EGP 18545.60, EGP 927.28).
-- Business insight: High average basket values show that top performers excel at multi-item consultations.
SELECT
    ph.pharmacist_code,
    ph.pharmacist_name,
    SUM(si.unit_price * si.quantity_sold) AS total_revenue,
    ROUND(SUM(si.unit_price * si.quantity_sold) / COUNT(DISTINCT s.sale_id), 2) AS avg_transaction_value
FROM pharmacists ph
INNER JOIN sales s
    ON ph.pharmacist_id = s.pharmacist_id
INNER JOIN sale_items si
    ON s.sale_id = si.sale_id
GROUP BY ph.pharmacist_id, ph.pharmacist_code, ph.pharmacist_name
HAVING SUM(si.unit_price * si.quantity_sold) > 15000.00
ORDER BY total_revenue DESC;

-- ============================================================================
-- PART 3: Joins across three or more tables (INNER JOIN, LEFT JOIN, table aliases)
-- ============================================================================

-- Q7: Who are the top 10 loyalty customers by total spend? Show name, phone, number of visits and total spent.
-- Expected result: 10 rows (1st: Tarek Lotfy, 01524275358, 6 visits, EGP 5627.00; 2nd: Mostafa Shalaby, 01536019223, 5 visits, EGP 5464.00; 3rd: Rania Soliman, 01266335522, 2 visits, EGP 5464.00).
-- Business insight: Rewarding both high-frequency buyers and high-basket VIPs will protect Dawaya's highest-value repeat revenue.
SELECT
    cu.customer_name,
    cu.customer_phone,
    COUNT(DISTINCT s.sale_id) AS visits,
    SUM(si.unit_price * si.quantity_sold) AS total_spent
FROM customers cu
INNER JOIN sales s
    ON cu.customer_id = s.customer_id
INNER JOIN sale_items si
    ON s.sale_id = si.sale_id
GROUP BY cu.customer_id, cu.customer_name, cu.customer_phone
ORDER BY total_spent DESC, visits DESC, cu.customer_name ASC
LIMIT 10;

-- Q8: Print an itemized receipt for transaction TXN-7009: date, branch, pharmacist, customer, each product with quantity, unit price and line total.
-- Expected result: 4 rows (2026-07-02 15:01, Dawaya Smouha, Dina El-Gamal, Aya Farouk; Feroglobin 30 Caps 1x236.00, Comtrex 20 Tabs 2x52.00, Otrivin Adult Nasal Spray 4x41.00, La Roche-Posay Anthelios SPF50 1x1120.00; total EGP 1624.00).
-- Business insight: Normalizing header and line items lets Dawaya reconstruct auditable receipts without repeating customer or branch fields.
SELECT
    s.transaction_code,
    s.transaction_date,
    b.branch_name,
    ph.pharmacist_name,
    COALESCE(cu.customer_name, 'Guest') AS customer_name,
    p.product_name,
    si.quantity_sold,
    si.unit_price,
    (si.unit_price * si.quantity_sold) AS line_total
FROM sales s
INNER JOIN branches b
    ON s.branch_id = b.branch_id
INNER JOIN pharmacists ph
    ON s.pharmacist_id = ph.pharmacist_id
LEFT JOIN customers cu
    ON s.customer_id = cu.customer_id
INNER JOIN sale_items si
    ON s.sale_id = si.sale_id
INNER JOIN products p
    ON si.product_id = p.product_id
WHERE s.transaction_code = 'TXN-7009'
ORDER BY si.sale_item_id ASC;

-- Q9: For Dawaya Smouha, list every product sold with its category and total quantity, sorted by category and then by quantity (highest first).
-- Expected result: 26 rows across all 9 categories (top volume: Otrivin Adult Nasal Spray with 8 units in Cold & Flu, Nexium 40mg 14 Tabs with 7 units in Digestive Health).
-- Business insight: Smouha's demand spans acute cold relief and chronic maintenance medications, requiring balanced stock replenishment.
SELECT
    c.category_name,
    p.product_code,
    p.product_name,
    SUM(si.quantity_sold) AS total_quantity
FROM branches b
INNER JOIN sales s
    ON b.branch_id = s.branch_id
INNER JOIN sale_items si
    ON s.sale_id = si.sale_id
INNER JOIN products p
    ON si.product_id = p.product_id
INNER JOIN categories c
    ON p.category_id = c.category_id
WHERE b.branch_name = 'Dawaya Smouha'
GROUP BY c.category_name, p.product_id, p.product_code, p.product_name
ORDER BY c.category_name ASC, total_quantity DESC, p.product_name ASC;

-- Q10: List every branch with each of its pharmacists and the revenue each pharmacist handled. Branches and pharmacists with no sales (such as Dawaya New Capital) must still appear, with 0 revenue.
-- Expected result: 13 rows (all 7 branches and 13 pharmacists, including BR-07 Dawaya New Capital / PH-0113 Mai Hossam with 0.00 revenue).
-- Business insight: Using LEFT JOINs ensures newly opened branches are tracked in executive reporting from day one.
SELECT
    b.branch_code,
    b.branch_name,
    ph.pharmacist_code,
    ph.pharmacist_name,
    COALESCE(SUM(si.unit_price * si.quantity_sold), 0.00) AS revenue_handled
FROM branches b
LEFT JOIN pharmacists ph
    ON b.branch_id = ph.branch_id
LEFT JOIN sales s
    ON ph.pharmacist_id = s.pharmacist_id
LEFT JOIN sale_items si
    ON s.sale_id = si.sale_id
GROUP BY b.branch_id, b.branch_code, b.branch_name, ph.pharmacist_id, ph.pharmacist_code, ph.pharmacist_name
ORDER BY b.branch_code ASC, revenue_handled DESC, ph.pharmacist_code ASC;
-- Dawaya Pharmacy Sprint 2 - Normalized 3NF Schema (PostgreSQL)
-- Run first in psql: \i scripts/schema.sql

DROP TABLE IF EXISTS sale_items;
DROP TABLE IF EXISTS sales;
DROP TABLE IF EXISTS products;
DROP TABLE IF EXISTS customers;
DROP TABLE IF EXISTS pharmacists;
DROP TABLE IF EXISTS branches;
DROP TABLE IF EXISTS categories;

CREATE TABLE categories (
    category_id SERIAL PRIMARY KEY,
    category_name VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE branches (
    branch_id SERIAL PRIMARY KEY,
    branch_code VARCHAR(10) NOT NULL UNIQUE CHECK (branch_code ~ '^BR-[0-9]{2}$'),
    branch_name VARCHAR(100) NOT NULL UNIQUE,
    branch_address VARCHAR(255) NOT NULL,
    opened_date DATE
);

CREATE TABLE pharmacists (
    pharmacist_id SERIAL PRIMARY KEY,
    pharmacist_code VARCHAR(10) NOT NULL UNIQUE CHECK (pharmacist_code ~ '^PH-[0-9]{4}$'),
    pharmacist_name VARCHAR(100) NOT NULL,
    branch_id INTEGER NOT NULL REFERENCES branches(branch_id) ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE customers (
    customer_id SERIAL PRIMARY KEY,
    customer_code VARCHAR(10) NOT NULL UNIQUE CHECK (customer_code ~ '^CU-[0-9]{5}$'),
    customer_name VARCHAR(100) NOT NULL,
    customer_phone VARCHAR(11) NOT NULL UNIQUE CHECK (customer_phone ~ '^01[0-9]{9}$')
);

CREATE TABLE products (
    product_id SERIAL PRIMARY KEY,
    product_code VARCHAR(10) NOT NULL UNIQUE CHECK (product_code ~ '^SKU-[0-9]{4}$'),
    product_name VARCHAR(150) NOT NULL,
    category_id INTEGER NOT NULL REFERENCES categories(category_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    unit_price NUMERIC(10, 2) NOT NULL CHECK (unit_price > 0)
);

CREATE TABLE sales (
    sale_id SERIAL PRIMARY KEY,
    transaction_code VARCHAR(12) NOT NULL UNIQUE CHECK (transaction_code ~ '^TXN-[0-9]{4}$'),
    transaction_date TIMESTAMP NOT NULL,
    branch_id INTEGER NOT NULL REFERENCES branches(branch_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    pharmacist_id INTEGER NOT NULL REFERENCES pharmacists(pharmacist_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    customer_id INTEGER REFERENCES customers(customer_id) ON UPDATE CASCADE ON DELETE SET NULL,
    payment_method VARCHAR(20) NOT NULL CHECK (payment_method IN ('Cash', 'Card', 'InstaPay'))
);

CREATE TABLE sale_items (
    sale_item_id SERIAL PRIMARY KEY,
    sale_id INTEGER NOT NULL REFERENCES sales(sale_id) ON UPDATE CASCADE ON DELETE CASCADE,
    product_id INTEGER NOT NULL REFERENCES products(product_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    unit_price NUMERIC(10, 2) NOT NULL CHECK (unit_price > 0),
    quantity_sold INTEGER NOT NULL CHECK (quantity_sold >= 1),
    UNIQUE (sale_id, product_id)
);

CREATE INDEX idx_pharmacists_branch_id ON pharmacists(branch_id);
CREATE INDEX idx_products_category_id ON products(category_id);
CREATE INDEX idx_sales_branch_id ON sales(branch_id);
CREATE INDEX idx_sales_pharmacist_id ON sales(pharmacist_id);
CREATE INDEX idx_sales_customer_id ON sales(customer_id);
CREATE INDEX idx_sales_transaction_date ON sales(transaction_date);
CREATE INDEX idx_sale_items_sale_id ON sale_items(sale_id);
CREATE INDEX idx_sale_items_product_id ON sale_items(product_id);
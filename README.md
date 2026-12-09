# Dawaya Pharmacy — Data Modernization & Analytics Engagement

**Client:** Tarek El-Sayed, VP of Operations, Dawaya Pharmacy  
**Scope:** Migration from legacy flat-file spreadsheet operations (`flat_sales_export.csv`) to a normalized Third Normal Form (3NF) PostgreSQL relational database, ETL data hygiene & migration, and executive SQL business intelligence reporting.

---

## Repository Structure

```text
dawaya_project_deliverables/
├── data/
│   └── flat_sales_export.csv                        # Starter denormalized sales export (573 raw rows, 1 Jul - 30 Sep 2026)
├── docs/
│   ├── business_questions.md                        # Client business questions specification
│   ├── data_dictionary.md                           # Client source data dictionary & known data quality issues
│   └── Dawaya_Database_Architecture_and_Insights.pdf # Executive architecture report, Crow's Foot ERD, 3NF justification & BI insights
├── erd/
│   ├── erd.dbml                                     # Entity-Relationship Diagram source in DBML format (dbdiagram.io)
│   └── erd.mmd                                      # Entity-Relationship Diagram source in Mermaid format
├── scripts/
│   ├── schema.sql                                   # PostgreSQL 3NF DDL schema (7 tables, SERIAL PKs, FKs, CHECK/UNIQUE constraints, indexes)
│   ├── seed.sql                                     # Atomic transactional ETL migration script (571 clean line items across 281 sales)
│   ├── checks.sql                                   # Post-migration data quality, row-count, and referential-integrity audit queries
│   └── queries.sql                                  # 10 analytical SQL queries using standard joins, filtering, and aggregations
└── README.md                                        # Deployment and verification guide
```

---

## Quickstart: Local PostgreSQL Deployment (`psql`)

Run all commands from inside the `dawaya_project_deliverables/` root folder so relative file paths resolve properly:

1. **Create the target database:**
   ```bash
   createdb dawaya_pharmacy
   ```

2. **Execute the 3NF schema DDL (`scripts/schema.sql`):**
   ```bash
   psql -d dawaya_pharmacy -f scripts/schema.sql
   ```

3. **Run the transactional data migration (`scripts/seed.sql`):**
   ```bash
   psql -d dawaya_pharmacy -f scripts/seed.sql
   ```
   *Expected table counts:* `branches` (7), `pharmacists` (13), `categories` (9), `products` (32), `customers` (95), `sales` (281), `sale_items` (571).

4. **Verify row counts and referential integrity (`scripts/checks.sql`):**
   ```bash
   psql -d dawaya_pharmacy -f scripts/checks.sql
   ```
   *Expected audit results:* Zero orphaned foreign-key rows across all tables and total deduplicated revenue of `EGP 216,201.60`.

5. **Execute the 10 business intelligence queries (`scripts/queries.sql`):**
   ```bash
   psql -d dawaya_pharmacy -f scripts/queries.sql
   ```

---

## Key Architectural & Data Hygiene Highlights

- **Elimination of Anomalies via 3NF:** Decomposes the single flat spreadsheet into 7 normalized tables (`categories`, `products`, `branches`, `pharmacists`, `customers`, `sales`, `sale_items`), decoupling catalog pricing (`products.current_unit_price`) from historical point-of-sale prices (`sale_items.unit_price`) so price updates never corrupt past invoices or cause billing discrepancies.
- **Entity-Relationship Artifacts (`erd/`):** Provides synchronized schema diagrams in both DBML (`erd/erd.dbml`) and Mermaid (`erd/erd.mmd`) formats documenting primary keys, foreign keys, and Crow's Foot cardinalities.
- **Automated Data Hygiene in Migration:**
  - Deduplicated 2 pasted-twice rows (`TXN-7199`/`SKU-1009` and `TXN-7426`/`SKU-1032`), enforced permanently by `UNIQUE (sale_id, product_id)`.
  - Canonicalized inconsistent spellings for `BR-01` address, `PH-0102` (`Mohamed Saber`), and 4 multi-variant SKUs (`SKU-1001`, `SKU-1007`, `SKU-1010`, `SKU-1029`).
  - Standardized all 95 loyalty customer phone numbers to canonical 11-digit Egyptian mobile format (`01XXXXXXXXX`) protected by regex `CHECK` constraints.
  - Eliminated static editable `total_line_price` cells (which had 4 manual math errors in the spreadsheet) by deriving line totals dynamically (`quantity_sold * unit_price`).
  - Seeded `BR-07` (**Dawaya New Capital**) and `PH-0113` (**Mai Hossam**) for branch-readiness reporting.
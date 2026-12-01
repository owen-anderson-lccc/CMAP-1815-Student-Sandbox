-- ============================================================================
-- CMAP 1815: Introduction to Modern SQL
-- Unit 8: Query Performance, Indexing & Capstone Defense
-- In-Class Paired Coding Challenges
-- ============================================================================

-- ----------------------------------------------------------------------------
-- CHALLENGE 1: Plan Profiling Clinic with EXPLAIN ANALYZE (Session 1)
-- Scenario: The reporting dashboard is running slowly when filtering products.
-- Task:
-- 1. Profile the following query using EXPLAIN ANALYZE:
--    SELECT product_id, product_name, retail_price
--    FROM products
--    WHERE category = 'Technology' AND retail_price >= 100.00;
-- 2. Inspect the scan type and total execution time.
-- ----------------------------------------------------------------------------

EXPLAIN ANALYZE
SELECT product_id, product_name, retail_price
FROM products
WHERE category = 'Technology' AND retail_price >= 100.00;


-- ----------------------------------------------------------------------------
-- CHALLENGE 2: Targeted Composite Index Engineering (Session 1)
-- Task:
-- 1. Build a composite B-Tree index named idx_products_cat_price on (category, retail_price).
-- 2. Re-run the EXPLAIN ANALYZE statement from Challenge 1.
-- 3. Document the before/after cost and execution time in a SQL comment.
-- ----------------------------------------------------------------------------

CREATE INDEX IF NOT EXISTS idx_products_cat_price
ON products (category, retail_price);

EXPLAIN ANALYZE
SELECT product_id, product_name, retail_price
FROM products
WHERE category = 'Technology' AND retail_price >= 100.00;

-- ----------------------------------------------------------------------------
-- CHALLENGE 3: Audit Trail Schema & Event Capture (Session 1)
-- Scenario: Security requires tracking all price modifications on products.
-- Task:
-- 1. Create a table named product_price_audit:
--    audit_id SERIAL PRIMARY KEY,
--    product_id INT NOT NULL,
--    old_price NUMERIC(10,2),
--    new_price NUMERIC(10,2),
--    modified_by VARCHAR(50) DEFAULT CURRENT_USER,
--    modified_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
-- 2. Execute a transaction that updates a product price and inserts a companion audit row.
-- ----------------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS product_price_audit (
    audit_id SERIAL PRIMARY KEY,
    product_id INT NOT NULL,
    old_price NUMERIC(10, 2),
    new_price NUMERIC(10, 2),
    modified_by VARCHAR(50) DEFAULT CURRENT_USER,
    modified_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

BEGIN;

WITH old_row AS (
    SELECT product_id, retail_price AS old_price
    FROM products
    WHERE product_id = 1
),
updated_row AS (
    UPDATE products
    SET retail_price = 149.99
    WHERE product_id = 1
    RETURNING product_id, retail_price AS new_price
)
INSERT INTO product_price_audit (product_id, old_price, new_price)
SELECT
    u.product_id,
    o.old_price,
    u.new_price
FROM updated_row u
JOIN old_row o ON u.product_id = o.product_id;

COMMIT;

SELECT *
FROM product_price_audit
ORDER BY audit_id DESC;

-- ----------------------------------------------------------------------------
-- CHALLENGE 4: Capstone Cross-Review Checkpoint (Session 2)
-- Synthesizing a comprehensive analytical report:
-- Monthly revenue breakdown with moving 3-month average.
-- ----------------------------------------------------------------------------

WITH monthly_revenue AS (
    SELECT
        DATE_TRUNC('month', o.order_date)::DATE AS revenue_month,
        SUM(ol.quantity * ol.unit_price)::NUMERIC(12, 2) AS total_revenue,
        COUNT(DISTINCT o.order_id) AS order_count
    FROM orders o
    JOIN order_lines ol
        ON o.order_id = ol.order_id
    GROUP BY DATE_TRUNC('month', o.order_date)
)
SELECT
    revenue_month,
    order_count,
    total_revenue,
    ROUND(
        AVG(total_revenue) OVER (
            ORDER BY revenue_month
            ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
        ),
        2
    ) AS moving_3_month_avg_revenue
FROM monthly_revenue
ORDER BY revenue_month;
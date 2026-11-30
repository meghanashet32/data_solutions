/*
SALES ANALYSIS PROJECT - SQL SERVER (T-SQL)
Uses all eight tables shown in the Databricks catalog screenshot.

Tables:
  dbo.dim_customer
  dbo.dim_date
  dbo.dim_product
  dbo.dim_salesperson
  dbo.dim_store
  dbo.fact_daily_sales
  dbo.fact_monthly_sales
  dbo.fact_sales_transaction

IMPORTANT:
The screenshot exposes table names, not column definitions. The column names below
are reasonable star-schema assumptions. Confirm/adjust them to your actual tables.
No TOP, LIMIT, or sample-row restriction is used. Queries read all matching records.

Grain guidance:
- fact_sales_transaction: transaction-level analysis.
- fact_daily_sales: daily aggregate analysis.
- fact_monthly_sales: monthly aggregate analysis.
Do not join daily/monthly aggregate facts directly to transaction rows for totals;
that can multiply values because the fact tables may have different grains.
*/

------------------------------------------------------------
-- 1. SALES TRANSACTION DETAIL - ALL TRANSACTIONS
------------------------------------------------------------
SELECT
    f.*,
    d.full_date,
    d.calendar_year,
    d.month_number,
    d.quarter_number,
    c.customer_name,
    c.customer_segment,
    p.product_name,
    p.category,
    s.store_name,
    s.city,
    s.region,
    sp.salesperson_name
FROM dbo.fact_sales_transaction AS f
LEFT JOIN dbo.dim_date AS d
    ON f.date_id = d.date_id
LEFT JOIN dbo.dim_customer AS c
    ON f.customer_id = c.customer_id
LEFT JOIN dbo.dim_product AS p
    ON f.product_id = p.product_id
LEFT JOIN dbo.dim_store AS s
    ON f.store_id = s.store_id
LEFT JOIN dbo.dim_salesperson AS sp
    ON f.salesperson_id = sp.salesperson_id
ORDER BY d.full_date, f.transaction_id;

------------------------------------------------------------
-- 2. OVERALL SALES KPI
------------------------------------------------------------
SELECT
    COUNT(*) AS total_transactions,
    COUNT(DISTINCT customer_id) AS unique_customers,
    COUNT(DISTINCT product_id) AS unique_products,
    COUNT(DISTINCT store_id) AS active_stores,
    SUM(sales_amount) AS total_sales,
    AVG(sales_amount) AS average_transaction_value,
    MIN(sales_amount) AS minimum_transaction_value,
    MAX(sales_amount) AS maximum_transaction_value
FROM dbo.fact_sales_transaction;

------------------------------------------------------------
-- 3. SALES BY CUSTOMER
------------------------------------------------------------
SELECT
    c.customer_id,
    c.customer_name,
    c.customer_segment,
    COUNT(f.transaction_id) AS transaction_count,
    SUM(f.quantity) AS total_quantity,
    SUM(f.sales_amount) AS total_sales,
    AVG(f.sales_amount) AS average_transaction_value
FROM dbo.dim_customer AS c
INNER JOIN dbo.fact_sales_transaction AS f
    ON c.customer_id = f.customer_id
GROUP BY
    c.customer_id,
    c.customer_name,
    c.customer_segment
ORDER BY total_sales DESC;

------------------------------------------------------------
-- 4. SALES BY PRODUCT
------------------------------------------------------------
SELECT
    p.product_id,
    p.product_name,
    p.category,
    p.brand,
    COUNT(f.transaction_id) AS transaction_count,
    SUM(f.quantity) AS units_sold,
    SUM(f.sales_amount) AS total_sales,
    SUM(f.sales_amount) / NULLIF(SUM(f.quantity), 0) AS average_revenue_per_unit
FROM dbo.dim_product AS p
INNER JOIN dbo.fact_sales_transaction AS f
    ON p.product_id = f.product_id
GROUP BY
    p.product_id,
    p.product_name,
    p.category,
    p.brand
ORDER BY total_sales DESC;

------------------------------------------------------------
-- 5. SALES BY PRODUCT CATEGORY
------------------------------------------------------------
SELECT
    p.category,
    COUNT(f.transaction_id) AS transaction_count,
    SUM(f.quantity) AS units_sold,
    SUM(f.sales_amount) AS category_sales
FROM dbo.fact_sales_transaction AS f
INNER JOIN dbo.dim_product AS p
    ON f.product_id = p.product_id
GROUP BY p.category
ORDER BY category_sales DESC;

------------------------------------------------------------
-- 6. SALES BY STORE
------------------------------------------------------------
SELECT
    s.store_id,
    s.store_name,
    s.city,
    s.region,
    COUNT(f.transaction_id) AS transaction_count,
    SUM(f.sales_amount) AS total_sales,
    AVG(f.sales_amount) AS average_transaction_value
FROM dbo.dim_store AS s
INNER JOIN dbo.fact_sales_transaction AS f
    ON s.store_id = f.store_id
GROUP BY
    s.store_id,
    s.store_name,
    s.city,
    s.region
ORDER BY total_sales DESC;

------------------------------------------------------------
-- 7. SALES BY SALESPERSON
------------------------------------------------------------
SELECT
    sp.salesperson_id,
    sp.salesperson_name,
    sp.department,
    COUNT(f.transaction_id) AS transaction_count,
    SUM(f.sales_amount) AS total_sales,
    AVG(f.sales_amount) AS average_sales
FROM dbo.dim_salesperson AS sp
INNER JOIN dbo.fact_sales_transaction AS f
    ON sp.salesperson_id = f.salesperson_id
GROUP BY
    sp.salesperson_id,
    sp.salesperson_name,
    sp.department
ORDER BY total_sales DESC;

------------------------------------------------------------
-- 8. DAILY SALES FROM TRANSACTION FACT
------------------------------------------------------------
SELECT
    d.full_date,
    COUNT(f.transaction_id) AS transaction_count,
    SUM(f.quantity) AS units_sold,
    SUM(f.sales_amount) AS daily_sales
FROM dbo.fact_sales_transaction AS f
INNER JOIN dbo.dim_date AS d
    ON f.date_id = d.date_id
GROUP BY d.full_date
ORDER BY d.full_date;

------------------------------------------------------------
-- 9. MONTHLY SALES FROM TRANSACTION FACT
------------------------------------------------------------
SELECT
    d.calendar_year,
    d.month_number,
    COUNT(f.transaction_id) AS transaction_count,
    SUM(f.quantity) AS units_sold,
    SUM(f.sales_amount) AS monthly_sales
FROM dbo.fact_sales_transaction AS f
INNER JOIN dbo.dim_date AS d
    ON f.date_id = d.date_id
GROUP BY d.calendar_year, d.month_number
ORDER BY d.calendar_year, d.month_number;

------------------------------------------------------------
-- 10. QUARTERLY SALES
------------------------------------------------------------
SELECT
    d.calendar_year,
    d.quarter_number,
    SUM(f.sales_amount) AS quarterly_sales
FROM dbo.fact_sales_transaction AS f
INNER JOIN dbo.dim_date AS d
    ON f.date_id = d.date_id
GROUP BY d.calendar_year, d.quarter_number
ORDER BY d.calendar_year, d.quarter_number;

------------------------------------------------------------
-- 11. YEARLY SALES
------------------------------------------------------------
SELECT
    d.calendar_year,
    SUM(f.sales_amount) AS yearly_sales
FROM dbo.fact_sales_transaction AS f
INNER JOIN dbo.dim_date AS d
    ON f.date_id = d.date_id
GROUP BY d.calendar_year
ORDER BY d.calendar_year;

------------------------------------------------------------
-- 12. SALES BY CUSTOMER SEGMENT
------------------------------------------------------------
SELECT
    c.customer_segment,
    COUNT(DISTINCT c.customer_id) AS customer_count,
    COUNT(f.transaction_id) AS transaction_count,
    SUM(f.sales_amount) AS total_sales
FROM dbo.dim_customer AS c
INNER JOIN dbo.fact_sales_transaction AS f
    ON c.customer_id = f.customer_id
GROUP BY c.customer_segment
ORDER BY total_sales DESC;

------------------------------------------------------------
-- 13. SALES BY STORE REGION AND CITY
------------------------------------------------------------
SELECT
    s.region,
    s.city,
    COUNT(f.transaction_id) AS transaction_count,
    SUM(f.sales_amount) AS total_sales
FROM dbo.dim_store AS s
INNER JOIN dbo.fact_sales_transaction AS f
    ON s.store_id = f.store_id
GROUP BY s.region, s.city
ORDER BY total_sales DESC;

------------------------------------------------------------
-- 14. SALES BY PRODUCT AND YEAR
------------------------------------------------------------
SELECT
    p.product_name,
    d.calendar_year,
    SUM(f.quantity) AS units_sold,
    SUM(f.sales_amount) AS total_sales
FROM dbo.fact_sales_transaction AS f
INNER JOIN dbo.dim_product AS p
    ON f.product_id = p.product_id
INNER JOIN dbo.dim_date AS d
    ON f.date_id = d.date_id
GROUP BY p.product_name, d.calendar_year
ORDER BY d.calendar_year, total_sales DESC;

------------------------------------------------------------
-- 15. SALES BY SALESPERSON AND MONTH
------------------------------------------------------------
SELECT
    sp.salesperson_name,
    d.calendar_year,
    d.month_number,
    COUNT(f.transaction_id) AS transaction_count,
    SUM(f.sales_amount) AS monthly_sales
FROM dbo.fact_sales_transaction AS f
INNER JOIN dbo.dim_salesperson AS sp
    ON f.salesperson_id = sp.salesperson_id
INNER JOIN dbo.dim_date AS d
    ON f.date_id = d.date_id
GROUP BY
    sp.salesperson_name,
    d.calendar_year,
    d.month_number
ORDER BY
    sp.salesperson_name,
    d.calendar_year,
    d.month_number;

------------------------------------------------------------
-- 16. DAILY FACT TABLE REPORT
-- Uses fact_daily_sales directly; assumes date_id and sales_amount.
------------------------------------------------------------
SELECT
    ds.*,
    d.full_date,
    d.calendar_year,
    d.month_number,
    s.store_name
FROM dbo.fact_daily_sales AS ds
LEFT JOIN dbo.dim_date AS d
    ON ds.date_id = d.date_id
LEFT JOIN dbo.dim_store AS s
    ON ds.store_id = s.store_id
ORDER BY d.full_date, s.store_name;

------------------------------------------------------------
-- 17. DAILY FACT SALES SUMMARY BY DATE AND STORE
------------------------------------------------------------
SELECT
    d.full_date,
    s.store_name,
    SUM(ds.sales_amount) AS daily_store_sales
FROM dbo.fact_daily_sales AS ds
INNER JOIN dbo.dim_date AS d
    ON ds.date_id = d.date_id
INNER JOIN dbo.dim_store AS s
    ON ds.store_id = s.store_id
GROUP BY d.full_date, s.store_name
ORDER BY d.full_date, s.store_name;

------------------------------------------------------------
-- 18. MONTHLY FACT TABLE REPORT
-- Uses fact_monthly_sales directly; assumes date_id and sales_amount.
------------------------------------------------------------
SELECT
    ms.*,
    d.calendar_year,
    d.month_number,
    s.store_name
FROM dbo.fact_monthly_sales AS ms
LEFT JOIN dbo.dim_date AS d
    ON ms.date_id = d.date_id
LEFT JOIN dbo.dim_store AS s
    ON ms.store_id = s.store_id
ORDER BY d.calendar_year, d.month_number, s.store_name;

------------------------------------------------------------
-- 19. MONTHLY FACT SALES SUMMARY BY MONTH AND STORE
------------------------------------------------------------
SELECT
    d.calendar_year,
    d.month_number,
    s.store_name,
    SUM(ms.sales_amount) AS monthly_store_sales
FROM dbo.fact_monthly_sales AS ms
INNER JOIN dbo.dim_date AS d
    ON ms.date_id = d.date_id
INNER JOIN dbo.dim_store AS s
    ON ms.store_id = s.store_id
GROUP BY
    d.calendar_year,
    d.month_number,
    s.store_name
ORDER BY
    d.calendar_year,
    d.month_number,
    s.store_name;

------------------------------------------------------------
-- 20. COMPARE MONTHLY TRANSACTION SALES WITH MONTHLY FACT SALES
-- Aggregate each source separately before joining to avoid fan-out.
------------------------------------------------------------
WITH transaction_monthly AS
(
    SELECT
        d.calendar_year,
        d.month_number,
        SUM(f.sales_amount) AS transaction_sales
    FROM dbo.fact_sales_transaction AS f
    INNER JOIN dbo.dim_date AS d
        ON f.date_id = d.date_id
    GROUP BY d.calendar_year, d.month_number
),
monthly_fact AS
(
    SELECT
        d.calendar_year,
        d.month_number,
        SUM(m.sales_amount) AS monthly_fact_sales
    FROM dbo.fact_monthly_sales AS m
    INNER JOIN dbo.dim_date AS d
        ON m.date_id = d.date_id
    GROUP BY d.calendar_year, d.month_number
)
SELECT
    COALESCE(t.calendar_year, m.calendar_year) AS calendar_year,
    COALESCE(t.month_number, m.month_number) AS month_number,
    t.transaction_sales,
    m.monthly_fact_sales,
    t.transaction_sales - m.monthly_fact_sales AS sales_difference
FROM transaction_monthly AS t
FULL OUTER JOIN monthly_fact AS m
    ON t.calendar_year = m.calendar_year
   AND t.month_number = m.month_number
ORDER BY calendar_year, month_number;

------------------------------------------------------------
-- 21. TOP-RANKED CUSTOMERS - RETURNS ALL ROWS WITH THEIR RANK
------------------------------------------------------------
WITH customer_sales AS
(
    SELECT
        c.customer_id,
        c.customer_name,
        SUM(f.sales_amount) AS total_sales
    FROM dbo.dim_customer AS c
    INNER JOIN dbo.fact_sales_transaction AS f
        ON c.customer_id = f.customer_id
    GROUP BY c.customer_id, c.customer_name
)
SELECT
    customer_id,
    customer_name,
    total_sales,
    DENSE_RANK() OVER (ORDER BY total_sales DESC) AS sales_rank
FROM customer_sales
ORDER BY sales_rank, customer_name;

------------------------------------------------------------
-- 22. PRODUCT RANKING WITHIN EACH CATEGORY
------------------------------------------------------------
WITH product_sales AS
(
    SELECT
        p.category,
        p.product_id,
        p.product_name,
        SUM(f.sales_amount) AS total_sales
    FROM dbo.dim_product AS p
    INNER JOIN dbo.fact_sales_transaction AS f
        ON p.product_id = f.product_id
    GROUP BY p.category, p.product_id, p.product_name
)
SELECT
    category,
    product_id,
    product_name,
    total_sales,
    DENSE_RANK() OVER
        (PARTITION BY category ORDER BY total_sales DESC) AS category_rank
FROM product_sales
ORDER BY category, category_rank;

------------------------------------------------------------
-- 23. STORE RANKING WITHIN EACH REGION
------------------------------------------------------------
WITH store_sales AS
(
    SELECT
        s.region,
        s.store_id,
        s.store_name,
        SUM(f.sales_amount) AS total_sales
    FROM dbo.dim_store AS s
    INNER JOIN dbo.fact_sales_transaction AS f
        ON s.store_id = f.store_id
    GROUP BY s.region, s.store_id, s.store_name
)
SELECT
    region,
    store_id,
    store_name,
    total_sales,
    DENSE_RANK() OVER
        (PARTITION BY region ORDER BY total_sales DESC) AS region_rank
FROM store_sales
ORDER BY region, region_rank;

------------------------------------------------------------
-- 24. SALESPERSON RANKING WITHIN EACH STORE
------------------------------------------------------------
WITH salesperson_store_sales AS
(
    SELECT
        s.store_name,
        sp.salesperson_id,
        sp.salesperson_name,
        SUM(f.sales_amount) AS total_sales
    FROM dbo.fact_sales_transaction AS f
    INNER JOIN dbo.dim_store AS s
        ON f.store_id = s.store_id
    INNER JOIN dbo.dim_salesperson AS sp
        ON f.salesperson_id = sp.salesperson_id
    GROUP BY s.store_name, sp.salesperson_id, sp.salesperson_name
)
SELECT
    store_name,
    salesperson_id,
    salesperson_name,
    total_sales,
    DENSE_RANK() OVER
        (PARTITION BY store_name ORDER BY total_sales DESC) AS store_sales_rank
FROM salesperson_store_sales
ORDER BY store_name, store_sales_rank;

------------------------------------------------------------
-- 25. MONTH-OVER-MONTH SALES CHANGE
------------------------------------------------------------
WITH monthly_sales AS
(
    SELECT
        d.calendar_year,
        d.month_number,
        SUM(f.sales_amount) AS total_sales
    FROM dbo.fact_sales_transaction AS f
    INNER JOIN dbo.dim_date AS d
        ON f.date_id = d.date_id
    GROUP BY d.calendar_year, d.month_number
),
sales_with_previous AS
(
    SELECT
        calendar_year,
        month_number,
        total_sales,
        LAG(total_sales) OVER
            (ORDER BY calendar_year, month_number) AS previous_month_sales
    FROM monthly_sales
)
SELECT
    calendar_year,
    month_number,
    total_sales,
    previous_month_sales,
    total_sales - previous_month_sales AS sales_change,
    CAST(
        100.0 * (total_sales - previous_month_sales)
        / NULLIF(previous_month_sales, 0)
        AS DECIMAL(12, 2)
    ) AS sales_change_percentage
FROM sales_with_previous
ORDER BY calendar_year, month_number;

------------------------------------------------------------
-- 26. RUNNING TOTAL OF MONTHLY SALES
------------------------------------------------------------
WITH monthly_sales AS
(
    SELECT
        d.calendar_year,
        d.month_number,
        SUM(f.sales_amount) AS total_sales
    FROM dbo.fact_sales_transaction AS f
    INNER JOIN dbo.dim_date AS d
        ON f.date_id = d.date_id
    GROUP BY d.calendar_year, d.month_number
)
SELECT
    calendar_year,
    month_number,
    total_sales,
    SUM(total_sales) OVER
        (ORDER BY calendar_year, month_number
         ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS running_total_sales
FROM monthly_sales
ORDER BY calendar_year, month_number;

------------------------------------------------------------
-- 27. CUSTOMER PURCHASE FREQUENCY AND VALUE
------------------------------------------------------------
SELECT
    c.customer_id,
    c.customer_name,
    COUNT(f.transaction_id) AS purchase_count,
    SUM(f.sales_amount) AS lifetime_sales,
    AVG(f.sales_amount) AS average_purchase_value,
    MIN(d.full_date) AS first_purchase_date,
    MAX(d.full_date) AS latest_purchase_date
FROM dbo.dim_customer AS c
INNER JOIN dbo.fact_sales_transaction AS f
    ON c.customer_id = f.customer_id
INNER JOIN dbo.dim_date AS d
    ON f.date_id = d.date_id
GROUP BY c.customer_id, c.customer_name
ORDER BY lifetime_sales DESC;

------------------------------------------------------------
-- 28. CUSTOMERS WITH NO SALES
------------------------------------------------------------
SELECT
    c.customer_id,
    c.customer_name
FROM dbo.dim_customer AS c
LEFT JOIN dbo.fact_sales_transaction AS f
    ON c.customer_id = f.customer_id
WHERE f.customer_id IS NULL
ORDER BY c.customer_name;

------------------------------------------------------------
-- 29. PRODUCTS WITH NO SALES
------------------------------------------------------------
SELECT
    p.product_id,
    p.product_name,
    p.category
FROM dbo.dim_product AS p
LEFT JOIN dbo.fact_sales_transaction AS f
    ON p.product_id = f.product_id
WHERE f.product_id IS NULL
ORDER BY p.product_name;

------------------------------------------------------------
-- 30. RECONCILIATION: DAILY FACT VS TRANSACTION SALES BY DATE
-- Compare totals at the same date grain.
------------------------------------------------------------
WITH transaction_daily AS
(
    SELECT
        date_id,
        SUM(sales_amount) AS transaction_sales
    FROM dbo.fact_sales_transaction
    GROUP BY date_id
),
daily_fact AS
(
    SELECT
        date_id,
        SUM(sales_amount) AS daily_fact_sales
    FROM dbo.fact_daily_sales
    GROUP BY date_id
)
SELECT
    COALESCE(t.date_id, d.date_id) AS date_id,
    t.transaction_sales,
    d.daily_fact_sales,
    t.transaction_sales - d.daily_fact_sales AS sales_difference
FROM transaction_daily AS t
FULL OUTER JOIN daily_fact AS d
    ON t.date_id = d.date_id
ORDER BY date_id;

------------------------------------------------------------
-- 31. SALES MIX BY CATEGORY AS A PERCENTAGE OF TOTAL
------------------------------------------------------------
WITH category_sales AS
(
    SELECT
        p.category,
        SUM(f.sales_amount) AS category_sales
    FROM dbo.fact_sales_transaction AS f
    INNER JOIN dbo.dim_product AS p
        ON f.product_id = p.product_id
    GROUP BY p.category
)
SELECT
    category,
    category_sales,
    CAST(
        100.0 * category_sales / NULLIF(SUM(category_sales) OVER (), 0)
        AS DECIMAL(12, 2)
    ) AS percentage_of_total_sales
FROM category_sales
ORDER BY category_sales DESC;

------------------------------------------------------------
-- 32. FULL SALES REPORT AT CUSTOMER / PRODUCT / STORE GRAIN
------------------------------------------------------------
SELECT
    c.customer_id,
    c.customer_name,
    c.customer_segment,
    p.product_id,
    p.product_name,
    p.category,
    s.store_id,
    s.store_name,
    s.city,
    s.region,
    sp.salesperson_id,
    sp.salesperson_name,
    d.full_date,
    d.calendar_year,
    d.month_number,
    SUM(f.quantity) AS quantity_sold,
    SUM(f.sales_amount) AS total_sales,
    COUNT(f.transaction_id) AS transaction_count
FROM dbo.fact_sales_transaction AS f
INNER JOIN dbo.dim_customer AS c
    ON f.customer_id = c.customer_id
INNER JOIN dbo.dim_product AS p
    ON f.product_id = p.product_id
INNER JOIN dbo.dim_store AS s
    ON f.store_id = s.store_id
INNER JOIN dbo.dim_salesperson AS sp
    ON f.salesperson_id = sp.salesperson_id
INNER JOIN dbo.dim_date AS d
    ON f.date_id = d.date_id
GROUP BY
    c.customer_id,
    c.customer_name,
    c.customer_segment,
    p.product_id,
    p.product_name,
    p.category,
    s.store_id,
    s.store_name,
    s.city,
    s.region,
    sp.salesperson_id,
    sp.salesperson_name,
    d.full_date,
    d.calendar_year,
    d.month_number
ORDER BY d.full_date, total_sales DESC;

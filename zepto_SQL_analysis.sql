CREATE TABLE zepto_orders (
    order_id INT,
    order_date DATE,
    order_status VARCHAR(50),
    customer_id INT,
    customer_city VARCHAR(50),
    signup_date DATE,
    product_id INT,
    base_product VARCHAR(50),
    product_name VARCHAR(100),
    category VARCHAR(50),
    sub_category VARCHAR(50),
    unit VARCHAR(20),
    mrp INT,
    discount_percent INT,
    selling_price INT,
    quantity INT,
    revenue INT,
    warehouse VARCHAR(50),
    available_stock_snapshot INT,
    out_of_stock BOOLEAN,
    supplier VARCHAR(50),
    inventory_snapshot_date DATE,
    calculated_revenue INT,
    expected_selling_price INT,
    order_year INT,
    order_month VARCHAR(10),
    order_flag VARCHAR(30),
    discount_bucket VARCHAR(30),
    stock_status VARCHAR(30)
);

-- PHASE 1 :- Validation Queries
SELECT COUNT(*) FROM zepto_orders;

SELECT * 
FROM zepto_orders 
LIMIT 5;

SELECT 
COUNT(*) AS total_rows,
COUNT(DISTINCT order_id) AS unique_orders,
COUNT(DISTINCT customer_id) AS unique_customers
FROM zepto_orders;


--Phase 2 :— BUSINESS SIZE - Validate Python metrics using SQL

--STEP 2.1 — Total Revenue (Delivered only)
SELECT 
SUM(revenue) AS total_revenue
FROM zepto_orders
WHERE order_status = 'Delivered';

--STEP 2.2 — Total Orders
SELECT 
COUNT(DISTINCT order_id) AS total_orders
FROM zepto_orders;

--STEP 2.3 — Total Customers
SELECT 
COUNT(DISTINCT customer_id) AS total_customers
FROM zepto_orders;

--STEP 2.4 — Average Order Value (AOV)
SELECT ROUND(SUM(revenue)::numeric -- TYPE CAST 
    / COUNT(DISTINCT order_id),2) AS avg_order_value
FROM zepto_orders
WHERE order_status = 'Delivered';

--STEP 2.5 — Revenue per Customer
SELECT 
ROUND(
    SUM(revenue)::numeric 
    / COUNT(DISTINCT customer_id),
2
) AS revenue_per_customer
FROM zepto_orders
WHERE order_status = 'Delivered';


--PHASE 3 — TIME ANALYSIS - Analyze growth & seasonality

--STEP 3.1 — Monthly Revenue
SELECT 
    order_month,
    SUM(revenue) AS monthly_revenue
FROM zepto_orders
WHERE order_status = 'Delivered'
GROUP BY order_month
ORDER BY order_month;

--STEP 3.2 — Monthly Orders
SELECT 
    order_month,
    COUNT(DISTINCT order_id) AS monthly_orders
FROM zepto_orders
GROUP BY order_month
ORDER BY order_month;

--STEP 3.3 — Month-on-Month Growth (WINDOW FUNCTION ⭐)
SELECT 
    order_month,
    SUM(revenue) AS revenue,
    ROUND(
        (SUM(revenue) - LAG(SUM(revenue)) OVER (ORDER BY order_month))
        * 100.0
        / LAG(SUM(revenue)) OVER (ORDER BY order_month),
    2) AS mom_growth_pct
FROM zepto_orders
WHERE order_status = 'Delivered'
GROUP BY order_month
ORDER BY order_month;

--STEP 3.4 — Best & Worst Month
WITH monthly_rev AS (
    SELECT 
        order_month,
        SUM(revenue) AS revenue
    FROM zepto_orders
    WHERE order_status = 'Delivered'
    GROUP BY order_month
)
SELECT *
FROM monthly_rev
ORDER BY revenue DESC;


-- PHASE 4 — BUSINESS BEHAVIOR

--STEP 4.1 — Category Performance
SELECT 
    category,
    SUM(revenue) AS total_revenue,
    COUNT(DISTINCT order_id) AS total_orders,
    ROUND(AVG(revenue),2) AS avg_order_value
FROM zepto_orders
WHERE order_status = 'Delivered'
GROUP BY category
ORDER BY total_revenue DESC;

--STEP 4.2 — Discount Impact
SELECT 
    CASE 
        WHEN discount_percent > 0 THEN 'Discount'
        ELSE 'No Discount'
    END AS discount_flag,
    ROUND(AVG(revenue),2) AS avg_revenue,
    COUNT(DISTINCT order_id) AS total_orders
FROM zepto_orders
GROUP BY discount_flag;

--STEP 4.3 — Repeat Customers
WITH cust_orders AS (
    SELECT 
        customer_id,
        COUNT(DISTINCT order_id) AS orders
    FROM zepto_orders
    GROUP BY customer_id
)
SELECT 
    COUNT(*) FILTER (WHERE orders > 1) AS repeat_customers,
    ROUND(
        COUNT(*) FILTER (WHERE orders > 1) * 100.0
        / COUNT(*),
    2) AS repeat_percentage
FROM cust_orders;


--PHASE 5 - ADVANCED SQL

--STEP 5.1 — Rank Months by Revenue
SELECT 
    order_month,
    SUM(revenue) AS revenue,
    RANK() OVER (ORDER BY SUM(revenue) DESC) AS revenue_rank
FROM zepto_orders
WHERE order_status = 'Delivered'
GROUP BY order_month;

--STEP 5.2 — Running Total Revenue
SELECT 
    order_month,
    SUM(revenue) AS monthly_revenue,
    SUM(SUM(revenue)) OVER (ORDER BY order_month) 
        AS running_total_revenue
FROM zepto_orders
WHERE order_status = 'Delivered'
GROUP BY order_month
ORDER BY order_month;

--STEP 5.3 — Top 10 Customers
SELECT 
    customer_id,
    SUM(revenue) AS total_revenue
FROM zepto_orders
WHERE order_status = 'Delivered'
GROUP BY customer_id
ORDER BY total_revenue DESC
LIMIT 10;

-- STEP 5.4 - Customer Segmentation 
WITH customer_metrics AS (
    SELECT 
        customer_id,
        COUNT(DISTINCT order_id) AS total_orders,
        SUM(revenue) AS total_spent
    FROM zepto_orders
    WHERE order_status = 'Delivered'
    GROUP BY customer_id
)
SELECT 
    customer_id,
    total_orders,
    total_spent,
    CASE 
        WHEN total_spent >= 8000 THEN 'High Value'
        WHEN total_spent BETWEEN 4000 AND 7999 THEN 'Medium Value'
        ELSE 'Low Value'
    END AS segment
FROM customer_metrics
ORDER BY total_spent DESC;
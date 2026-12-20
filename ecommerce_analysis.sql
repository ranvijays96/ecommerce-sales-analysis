-- =====================================================
-- PROJECT: E-Commerce Business Analysis
-- DATABASE: ecommerce-sales-v1.0.1.sqlite
-- TOOL: DB Browser for SQLite
-- PURPOSE: Analyse sales, products, customers,
-- payments, refunds and business profitability.
-- =====================================================
-- =====================================================
-- PRELIMINARY: DATABASE EXPLORATION
-- Objective: Inspect available tables and examine
-- the initial database records.
-- =====================================================
SELECT * 
FROM customers
LIMIT 10;
SELECT
    'customers' AS table_name, COUNT(*) AS total_records
FROM customers

UNION ALL

SELECT 'products', COUNT(*) FROM products

UNION ALL

SELECT 'orders', COUNT(*) FROM orders

UNION ALL

SELECT 'order_items', COUNT(*) FROM order_items

UNION ALL

SELECT 'payments', COUNT(*) FROM payments

UNION ALL

SELECT 'refunds', COUNT(*) FROM refunds;
-- =====================================================
-- SECTION 1: ORDER STATUS AND SALES OVERVIEW
-- Objective: Understand order status distribution and
-- examine the overall order values.
-- =====================================================

-- Examine the distribution of orders across completed, cancelled, partially refunded and refunded statuses.
SELECT order_status, COUNT(*) AS total_orders
FROM orders 
GROUP BY order_status;

SELECT * 
FROM orders;

-- Compare recorded order values across statuses. Order total includes subtotal, tax and shipping.

SELECT order_status, COUNT (*) AS total_orders, SUM(order_total) AS total_order_value
FROM orders
GROUP BY order_status
ORDER BY total_order_value DESC ; 

-- Calculate the recorded order value for completed orders separately; later reconcile payments and refunds to estimate net collected revenue.

SELECT 
  SUM ( 
    CASE
      WHEN order_status = 'completed'
	  THEN order_total
	  ELSE 0 
	  END
	 ) AS completed_order_value
	 FROM orders;
	 
-- Calculate the average order value (AOV) for completed orders.

SELECT AVG(order_total) AS average_order_value
FROM orders 
WHERE order_status = 'completed'; 

-- Check the currency used across orders to confirm whether the dataset contains multiple currencies.

SELECT currency, COUNT(*) AS total_orders
FROM orders 
GROUP BY currency;

-- =====================================================
-- SECTION 2: SALES TREND AND SEASONALITY ANALYSIS
-- Objective: Examine annual and monthly sales trends,
-- order volumes and average order value.
-- =====================================================
-- Analyse monthly completed-order sales using year-month extracted from the order date.

SELECT 
 strftime('%Y-%m', ordered_at) AS sales_month, COUNT(*) AS total_orders,
 SUM(order_total) AS monthly_sales
 FROM orders
 WHERE order_status = 'completed'
 GROUP BY sales_month
 ORDER BY sales_month;

-- Compare annual completed-order volume, sales and average order value.
 
 SELECT strftime('%Y', ordered_at) AS sales_year,
   COUNT (*) AS total_orders,
   SUM(order_total) AS annual_sales,
   AVG(order_total) AS average_order_value
   FROM orders
   WHERE order_status = 'completed'
   GROUP BY sales_year
   ORDER BY sales_year;
   
-- Compare sales and average order value across calendar months to assess seasonality.
 
 SELECT strftime('%m', ordered_at) AS month_number,
 COUNT(*) AS total_orders,
 SUM(order_total) AS total_sales,
 ROUND ( AVG(order_total), 2) AS average_order_value
 FROM orders
 WHERE order_status = 'completed'
 GROUP BY month_number
 ORDER BY month_number;
 
-- =====================================================
-- SECTION 3: PRODUCT AND CATEGORY ANALYSIS
-- Objective: Identify top-selling products, compare category
-- performance and calculate selling prices.
-- =====================================================

 PRAGMA table_info(products);
 PRAGMA table_info(order_items);
 
-- Explore product sales across all order statuses before filtering for completed orders.
 SELECT 
 p.product_id,
p.product_name,
p.category,
SUM(oi.quantity) AS units_sold,
SUM(OI.line_total) AS total_sales

FROM products p 
JOIN order_items oi
ON p.product_id = oi.product_id

GROUP BY 
p.product_id,
p.product_name,
p.category

ORDER BY total_sales DESC
LIMIT 10; 

-- Restrict product performance analysis to completed orders by joining the orders table.
SELECT 
p.product_id,
p.product_name,
p.category,
SUM(oi.quantity) AS units_sold,
SUM (oi.line_total) AS total_sales

FROM products p 
JOIN order_items oi
ON p.product_id = oi.product_id

JOIN orders o 
ON oi.order_id = o.order_id

WHERE o.order_status = 'completed' 

GROUP BY
p.product_id,
p.product_name,
p.category  

ORDER BY total_sales DESC
LIMIT 10;

-- Compare completed-order sales, units sold and order coverage across categories. 

SELECT 
p.category,
COUNT ( DISTINCT o.order_id ) AS total_orders, 
SUM (oi.quantity) AS units_sold,
SUM (oi.line_total) AS total_sales

FROM products p
JOIN order_items oi 
ON p.product_id = oi.product_id

JOIN orders o
ON oi.order_id = o.order_id 

WHERE o.order_status = 'completed'
GROUP BY 
p.category
ORDER BY total_sales DESC ;

-- Calculate the weighted average selling price per unit for each category.

SELECT 
p.category,
 SUM (oi.quantity) AS units_sold,
SUM( oi.line_total) AS total_sales,
ROUND ( SUM (oi.line_total) / (SUM (oi.quantity)) , 2) AS average_selling_price

FROM products p 
JOIN order_items oi
ON p.product_id = oi.product_id

JOIN orders o
ON oi.order_id = o.order_id
WHERE o.order_status = 'completed'
GROUP BY
p.category

ORDER BY average_selling_price DESC;

-- =====================================================
-- SECTION 4: PRODUCT PROFITABILITY ANALYSIS
-- Objective: Calculate product costs, gross profits and
-- gross margins across product categories.
-- =====================================================
-- Compare category-level sales, product costs, gross profit and gross margin.

SELECT 
p.category,
SUM (oi.line_total) AS total_sales,
SUM (oi.quantity * p.unit_cost) AS total_cost,
SUM (oi.line_total) - SUM (oi.quantity * p.unit_cost ) AS gross_profit,
ROUND ((SUM (oi.line_total) - SUM (oi.quantity * p.unit_cost))*100.0 / (SUM (oi.line_total )), 2 ) AS gross_margin_percentage

FROM products p
JOIN order_items oi 
ON oi.product_id = p.product_id

JOIN orders o
ON oi.order_id = o.order_id

WHERE o.order_status = 'completed'
GROUP BY p.category
ORDER BY gross_profit DESC ;

-- =====================================================
-- SECTION 5: CUSTOMER ANALYSIS
-- Objective: Examine purchase frequency, customer spending,
-- repeat purchases and top customers.
-- =====================================================

-- Rank customers by the number of completed orders. 

SELECT 
customer_id,
COUNT (order_id) AS total_orders

FROM orders 


WHERE order_status = 'completed'
GROUP BY customer_id

ORDER BY total_orders DESC 
LIMIT 10 ;

-- Rank customers by total spending and completed order count.
SELECT 
customer_id,
SUM (order_total) AS total_spending,
COUNT (order_id) AS total_orders
FROM orders
WHERE order_status = 'completed' 
GROUP BY customer_id
ORDER BY total_spending DESC
LIMIT 10;
 
-- Identify repeat customers using HAVING to filter customer groups by order count.

SELECT 
customer_id,
COUNT(order_id) AS total_orders
FROM orders 
WHERE order_status = 'completed' 
GROUP BY customer_id
HAVING COUNT(order_id) > 1
ORDER BY total_orders DESC ;

-- Count customers with one completed order and customers with repeat purchases.

SELECT 
COUNT (*) AS total_customers,

SUM(CASE 
     WHEN total_orders = 1 THEN 1
	 ELSE 0
	 END) AS one_time_customers,
	 
SUM (CASE
      WHEN total_orders > 1 THEN 1
	  ELSE 0
	  END) AS repeat_customers
	  
FROM 
( SELECT 
        customer_id,
		COUNT(order_id) AS total_orders
	FROM orders
	WHERE order_status = 'completed'
	GROUP BY customer_id
	);

-- Summarise the distribution of completed-order spending across customers.

SELECT 
  MIN ( total_spending) AS minimum_spending,
  MAX (total_spending) AS maximum_spending,
  ROUND (AVG (total_spending) , 2) AS average_spending,
  ROUND (AVG (total_orders) , 2) AS average_orders
  
 FROM
 ( SELECT
     customer_id,
	 SUM (order_total) AS total_spending,
	 COUNT (order_id) AS total_orders
	 
   FROM orders
   WHERE order_status = 'completed'
   GROUP BY customer_id
  );
  
  -- Identify the top 20 customers by total spending and compare order frequency and Average Order Value.

SELECT 
    customer_id,
    COUNT(order_id) AS total_orders,
    ROUND(SUM(order_total), 2) AS total_spending,
    ROUND(AVG(order_total), 2) AS average_order_value

FROM orders

WHERE order_status = 'completed'

GROUP BY customer_id

ORDER BY total_spending DESC

LIMIT 20;

-- Examine customer spending by purchase frequency.

SELECT
    total_orders,
    COUNT(*) AS number_of_customers,
    ROUND(AVG(total_spending), 2) AS average_customer_spending

FROM
(
    SELECT
        customer_id,
        COUNT(order_id) AS total_orders,
        SUM(order_total) AS total_spending

    FROM orders

    WHERE order_status = 'completed'

    GROUP BY customer_id
)

GROUP BY total_orders

ORDER BY total_orders;

-- =====================================================
-- SECTION 6: PAYMENT ANALYSIS
-- Objective: Examine payment methods, transaction statuses,
-- payment frequency and success rates.
-- =====================================================
PRAGMA table_info(payments);

-- Compare transaction volume and payment amounts across payment methods.
SELECT
   payment_method,
   COUNT (payment_id) AS total_transactions,
   ROUND (SUM( amount), 2) AS total_transaction_amount,
   ROUND (AVG (amount), 2) AS average_transaction_amount
  
 FROM payments
 GROUP BY payment_method
 ORDER BY total_transactions DESC;
 
-- Summarise payment transaction counts and amounts by payment status.
 
 SELECT 
   payment_status,
   COUNT (*) AS total_transactions,
   ROUND ( SUM(amount), 2) AS total_amount
  FROM payments 
  GROUP BY payment_status
  ORDER BY total_transactions DESC ;
  
-- Determine how many payment records are associated with each order.
 
 SELECT 
  COUNT (*) AS orders_with_payments ,
  SUM ( CASE 
         WHEN payment_count = 1 THEN 1
		 ELSE 0
		 END) AS one_time_payment,
  SUM ( CASE
        WHEN payment_count > 1 THEN 1
	    ELSE 0
	    END ) AS multiple_payment
FROM
(	
 SELECT 
  order_id,
  COUNT ( payment_id) AS payment_count
 
 FROM payments
 GROUP BY order_id
 );
 
SELECT 
 payment_method,
 COUNT (*) AS total_transactions, 
 SUM ( CASE 
 WHEN payment_status = 'succeeded' 
 THEN 1 
 ELSE 0 END) AS successful_transaction,
 SUM ( CASE
       WHEN payment_status = 'failed' THEN 1
	   ELSE 0
	   END) AS failed_transaction,

ROUND (100.0 * (SUM( CASE WHEN payment_status = 'succeeded' THEN 1 ELSE 0 END))/ COUNT (*), 2) 
 AS success_rate
	   
FROM payments
GROUP BY payment_method
ORDER BY success_rate DESC;

-- =====================================================
-- SECTION 7: REFUND ANALYSIS
-- Objective: Examine refund amounts, reasons, monthly trends
-- and refund rates.
-- =====================================================

PRAGMA table_info(refunds);

-- Quantify refund records, affected orders and average refund value.

SELECT 
  COUNT (refund_id) AS number_of_refunds,
    COUNT ( DISTINCT order_id) AS orders_with_refunds,
  SUM (amount) AS total_refund_amount,
  ROUND (AVG (amount), 2) AS average_refund_amount
  FROM refunds;
  
-- Compare refund frequency and amounts across refund reasons.
 SELECT 
 refund_reason,
 COUNT (*) AS total_refunds,
 SUM ( amount) AS total_refund_amount,
 ROUND (AVG(AMOUNT) , 2) AS average_refund_amount
 FROM refunds
 GROUP BY refund_reason
 ORDER BY total_refund_amount DESC;
 
-- Analyse monthly refund volumes and refund amounts.
 SELECT 
  strftime('%Y-%m', refunded_at ) AS refund_month,
  COUNT(*) AS total_refunds,
  SUM( amount) AS total_refund_amount
 
 FROM refunds
 GROUP BY refund_month 
 ORDER BY refund_month;
 
-- Calculate monthly refund rates using order month as the reporting period.
SELECT 
  strftime('%Y-%m', o.ordered_at) AS order_month,
  COUNT ( DISTINCT o.order_id) AS total_orders,
  COUNT ( DISTINCT r.order_id) AS refunded_orders,
  ROUND ( 100.0 * COUNT (DISTINCT r.order_id)/ COUNT ( DISTINCT o.order_id) , 2)
  AS refund_rate
 
 FROM orders o 
 LEFT JOIN refunds r 
 ON r.order_id = o.order_id
 GROUP BY order_month 
 ORDER BY order_month;
 
 -- =====================================================
-- SECTION 8: FINANCIAL RECONCILIATION
-- Objective: Reconcile successful payments against refunds
-- to estimate net collected revenue.
-- =====================================================
 -- Summarise successful payment amounts by order status.
 SELECT 
   o.order_status,
   COUNT (DISTINCT o.order_id) AS total_orders,
   SUM (p.amount) AS total_payment_amount
  FROM orders o
  JOIN payments p
  ON o.order_id = p.order_id
  WHERE p.payment_status = 'succeeded'
  GROUP BY o.order_status
  ORDER BY total_payment_amount DESC;
  
-- Break down successful payment amounts by order status using conditional aggregation.
 
 SELECT 
   SUM ( CASE 
         WHEN order_status = 'completed' THEN amount
		 ELSE 0
		 END ) AS completed_payment_amount,  
   SUM ( CASE 
         WHEN order_status = 'partially_refunded' THEN amount
		 ELSE 0
		 END ) AS partial_refunded_payment_amount,
	SUM ( CASE 
	      WHEN order_status = 'refunded' THEN  amount
		  ELSE 0
		  END ) AS refunded_payment_amount

   
	  FROM orders o
	  JOIN payments p
	  ON o.order_id = p.order_id
	  WHERE p.payment_status = 'succeeded';
	  
-- Compare refund amounts across order statuses.
SELECT 
 o.order_status, 
 COUNT ( DISTINCT r.order_id) AS refunded_orders,
 SUM ( r.amount) AS refund_amount

FROM orders o
JOIN refunds r 
ON o.order_id = r.order_id
GROUP BY o.order_status
ORDER BY refund_amount DESC; 

-- Verify the payment status associated with each recorded refund.
SELECT 
 p.payment_status,
 COUNT ( r.refund_id) AS refund_records,
 SUM ( r.amount) AS refund_amount

FROM payments p
JOIN refunds r
ON p.payment_id = r.payment_id
GROUP BY p.payment_status; 

-- =====================================================
-- FINAL CALCULATION: NET COLLECTED REVENUE
-- =====================================================

-- Aggregate successful payments and refunds separately
-- to avoid duplication when joining tables.

WITH payment_summary AS (
    SELECT SUM(amount) AS successful_payments
    FROM payments
    WHERE payment_status = 'succeeded'
),

refund_summary AS (
    SELECT SUM(amount) AS total_refunds
    FROM refunds
)

SELECT
    ROUND(successful_payments, 2) AS successful_payments,
    ROUND(total_refunds, 2) AS total_refunds,
    ROUND(successful_payments - total_refunds, 2) AS net_collected_revenue
FROM payment_summary, refund_summary;
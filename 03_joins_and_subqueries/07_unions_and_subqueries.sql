-- Q20. How much money came in and how much did we refund in 2025-26?
-- Why: finance wants both totals in one small table.
SELECT * FROM payments;
SELECT * FROM returns;

SELECT 'Money in' AS money_type,
COUNT(payment_id) AS total_transactions, 
SUM(amount) AS total_amount
FROM payments 
WHERE payment_status = 'paid' 
AND payment_datetime >= '2025-07-01'
AND payment_datetime < '2026-07-01'
GROUP BY money_type

UNION 

SELECT 'Money out' AS money_type,
COUNT(return_id) AS total_transactions, 
SUM(refund_amount) AS total_amount
FROM returns
WHERE return_date >= '2025-07-01'
AND return_date  < '2026-07-01'
GROUP BY money_type;

-- Finding: we took in $1.29M and refunded $86K, which is about $6.65
-- back for every $100 received.
-- Why it matters: refunds are big enough to track every month, and the
-- next step is to find which products cause them.

-- Q21. Which products cost far more than others in their category?
-- Why: the website team wants to show a "premium pick" badge on them.

SELECT
    p.product_name,
    p.category_id,
    p.list_price,
    ROUND((
        SELECT AVG(x.list_price)
        FROM products x
        WHERE x.category_id = p.category_id
    ), 2) AS category_avg
FROM products p
WHERE p.list_price > 2.5 * (
    SELECT AVG(x.list_price)
    FROM products x
    WHERE x.category_id = p.category_id
)
ORDER BY p.list_price DESC, p.product_name;

-- Finding: 13 products cost more than 2.5 times their category average,
-- across 10 of our 12 categories. Some are cheap overall, like the
-- Compost Bin at $79.95, but premium for their category.
-- Why it matters: a simple "most expensive" list would show mostly
-- furniture and BBQs and miss premium items in the garden range.

-- Q22. How much does a typical order bring in for each sales channel?
-- Why: marketing is choosing which channel to promote.
-- Note: items are added up per order first, so shipping is not
-- counted more than once.
SELECT * FROM orders;
SELECT * FROM order_items;

WITH order_totals  AS (
SELECT order_id, 
SUM(line_total) AS order_total
FROM order_items
GROUP BY order_id
)

SELECT o.sales_channel, 
COUNT(*) AS total_orders,
ROUND(AVG(t.order_total), 2) AS avg_order_value,
MAX(t.order_total) AS biggest_order,
SUM(o.shipping_fee) AS total_shipping
FROM orders o
JOIN order_totals t
    ON o.order_id = t.order_id
WHERE o.order_status <> 'Cancelled'
  AND o.order_datetime >= '2025-07-01'
  AND o.order_datetime < '2026-07-01'
GROUP BY o.sales_channel
ORDER BY avg_order_value DESC;


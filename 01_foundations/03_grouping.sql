-- Q7. How do customers pay, and how much comes through each method?
-- Why: finance is reviewing the fees we pay to each payment provider.
SELECT * FROM payments LIMIT 20; 

SELECT payment_method,
COUNT(payment_id) AS payments, 
SUM(amount) AS total_amount, 
AVG(amount) AS avg_amount, 
MIN(amount) AS smallest, 
MAX(amount) AS largest
FROM payments 
WHERE payment_status = 'Paid'
GROUP BY payment_method
ORDER BY total_amount DESC;

-- Finding: debit and credit cards bring in 74% of the money, while
-- Buy Now Pay Later has the highest average payment ($215.90).
-- Why it matters: card fees are the ones worth negotiating first, and
-- Buy Now Pay Later fees should be weighed against its larger payments.

-- Q8. What happens to orders in each sales channel?
-- Why: operations wants to know where cancellations come from.
SELECT * FROM orders; 

SELECT sales_channel, 
order_status, 
COUNT(*) AS total_orders, 
SUM(shipping_fee) AS total_shipping_fee 
FROM orders 
GROUP BY sales_channel, order_status
ORDER BY sales_channel ASC, total_orders DESC;

-- Finding: online makes up 26% of all orders but 66% of cancellations
-- (166 of 251).
-- Why it matters: online is the first place to look for the cause of
-- cancellations, starting with checkout and stock information.

-- Q9. Who are our most frequent customers?
-- Why: the loyalty team wants to thank them and spot anyone going quiet.

SELECT customer_id,
       COUNT(order_id) AS total_orders,
       MIN(DATE(order_datetime)) AS first_order,
       MAX(DATE(order_datetime)) AS last_order
FROM orders
WHERE customer_id IS NOT NULL
  AND order_status = 'Completed'
GROUP BY customer_id
HAVING COUNT(order_id) >= 45
ORDER BY total_orders DESC, customer_id;

-- Finding: 12 customers have 45 or more completed orders, but 3 of them
-- (1824, 1781 and 2615) have not ordered since April 2026.
-- Why it matters: losing a regular costs many future orders, so these 3
-- are worth a personal message now.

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
ORDER BY sales_channel ASC;

-- Finding: online makes up 26% of all orders but 66% of cancellations
-- (166 of 251).
-- Why it matters: fixing the online checkout and stock information would
-- cut more cancellations than any change in the stores.

-- Q9. Who are our most frequent customers?
-- Why: the loyalty team wants to thank them and spot anyone going quiet.


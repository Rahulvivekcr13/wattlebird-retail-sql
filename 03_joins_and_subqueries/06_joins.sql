-- Q16. Which 5 stores sold the most in financial year 2025-26?
-- Why: management wants to know which stores drive the business.

SELECT s.store_name AS store_name, 
s.state AS state, 
COUNT(o.order_id) AS total_orders,
SUM(ol.line_total) AS total_sales
FROM stores AS s 
LEFT JOIN orders AS o 
	ON s.store_id = o.store_id
LEFT JOIN order_items AS ol
	ON o.order_id = ol.order_id
WHERE order_status IN ('Completed','Shipped')
AND order_datetime >= '2025-07-01' 
AND order_datetime < '2026-07-01'
GROUP BY store_name,state
ORDER BY total_sales DESC;


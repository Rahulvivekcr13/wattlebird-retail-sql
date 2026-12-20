-- Q10. What badge name and login does each Parramatta employee get?
-- Why: the new till system needs both, and logins can have at most
-- 12 characters. 

SELECT * FROM employees 
LIMIT 20;

SELECT employee_id, 
CONCAT(UPPER(last_name), ',',LEFT(first_name,1),'.') AS badge_name, 
CONCAT(LOWER(first_name),'.',LOWER(first_name)) AS username,
LENGTH(CONCAT(LOWER(first_name),'.',LOWER(first_name))) AS 	username_length
FROM employees
WHERE store_id = 1
ORDER BY username_length DESC,employee_id DESC;  

-- Finding: 2 of the 8 Parramatta usernames are longer than 12 characters
-- (lachlan.doyle and vikram.sharma).
-- Why it matters: those logins would be rejected, so they need a shorter
-- version before the new tills go live.

-- Q11. How many orders did we get each month in financial year 2025-26?
-- Why: management wants to see the busy and quiet months of the year.

SELECT * FROM orders LIMIT 20;

SELECT DATE_FORMAT(DATE(order_datetime),'%b %Y') AS order_month,
COUNT(order_id) AS total_orders 
FROM orders 
WHERE DATE(order_datetime) >= '2025-07-01'  AND 
DATE(order_datetime) < '2026-06-30'
GROUP BY order_month; 

-- Finding: December (750 orders) and June (733) are the busiest months,
-- matching the Boxing Day and EOFY sales. February is the quietest (389).
-- Why it matters: December gets nearly twice as many orders as February,
-- so stock and casual staff should follow the sale calendar.

-- Q12. Which Joondalup online orders broke our 7-day delivery promise?
-- Why: the WA store wants to contact these customers and find the cause.

SELECT * FROM stores
WHERE store_name LIKE '%Joondalup%';  

-- store_id = 12 : April - June 2026 ( context window ) ; orders - online, Broke the 7 day delivery time  

SELECT
    order_id,
    HOUR(order_datetime) AS order_hour,
    DATE(order_datetime) AS order_date,
    DATE(order_datetime) + INTERVAL 7 DAY AS promised_by,
    delivered_date,
    DATEDIFF(delivered_date, order_datetime) AS days_taken
FROM orders
WHERE store_id = 12
  AND sales_channel = 'Online'
  AND order_datetime >= '2026-04-01'
  AND order_datetime < '2026-07-01'
  AND DATEDIFF(delivered_date, order_datetime) > 7
ORDER BY days_taken DESC, order_id;




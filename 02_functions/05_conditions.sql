-- Q13. How do budget, mid-range and premium products compare on profit?
-- Why: the buying team is deciding which price range to expand.
-- Note: profit is worked out after removing 10% GST from the price.

SELECT * FROM products LIMIT 20; 

SELECT
    CASE
        WHEN list_price < 25 THEN 'Budget'
        WHEN list_price < 100 THEN 'Mid-range'
        ELSE 'Premium'
    END AS price_band,
    COUNT(*) AS total_products,
    ROUND(AVG(list_price), 2) AS avg_price,
    ROUND(AVG(list_price / 1.1 - unit_cost), 2) AS avg_profit
FROM products
GROUP BY price_band
ORDER BY avg_price;

-- Finding: a premium product makes $118.99 profit per item on average,
-- about 17 times more than a budget product ($6.95).
-- Why it matters: one premium sale is worth about 17 budget sales, but
-- this is at full price, so we still need to check sales volume and
-- discounts before expanding the range.

-- Q14. How is the mix of in-store and online orders changing?
-- Why: management is planning next year's store and website budgets.

SELECT
    CASE
        WHEN order_datetime < '2024-07-01' THEN '2023-24'
        WHEN order_datetime < '2025-07-01' THEN '2024-25'
        ELSE '2025-26'
    END AS financial_year,
    SUM(CASE WHEN sales_channel = 'In Store' THEN 1 ELSE 0 END) AS in_store,
    SUM(CASE WHEN sales_channel = 'Online' THEN 1 ELSE 0 END) AS online_sales,
    SUM(CASE WHEN sales_channel = 'Click and Collect' THEN 1 ELSE 0 END) AS click_collect,
    COUNT(*) AS total_orders,
    ROUND(SUM(CASE WHEN sales_channel = 'Online' THEN 1 ELSE 0 END) / COUNT(*) * 100, 1) AS online_pct
FROM orders
WHERE order_status <> 'Cancelled'
GROUP BY financial_year
ORDER BY financial_year;

-- Finding: online grew from 19.3% to 31.5% of orders in two years, while
-- in-store orders fell by about 10% (4,043 to 3,655).
-- Why it matters: all of our order growth came from online and click and
-- collect, so the website and pick-up service deserve more budget.

-- Q15. Which new Frankston customers can the store call in 2026?
-- Why: the phone system only accepts numbers in +61 format, and staff
-- need to know who to invite to the loyalty program.


SELECT customer_id, 
first_name, 
COALESCE(loyalty_tier, 'Not a member') AS loyalty_tier, 
COALESCE(REPLACE(phone, '(03)', '+61'), 'No phone') AS phone
FROM customers
WHERE suburb = 'Frankston' 
AND YEAR(signup_date) = 2026
ORDER BY customer_id ASC;

-- Finding: 6 of the 8 new customers can be called. Matilda is the only
-- one of them who is not a loyalty member yet.
-- Why it matters: staff can invite Matilda by phone, but Yuki has no
-- phone number, so she needs an email instead.
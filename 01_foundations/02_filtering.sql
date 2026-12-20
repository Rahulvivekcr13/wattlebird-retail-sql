-- Q4. Which home products cost between $30 and $50?
-- Why: marketing is planning a "Gifts under $50" page for the website.


SELECT * FROM products; 

SELECT product_id,
product_name, 
category_id,
list_price 
FROM products
WHERE list_price BETWEEN 30 AND 50
ORDER BY list_price ASC, product_name ASC; 

-- Finding: 12 home products cost between $30 and $50, and half of them
-- are kitchen and dining items.
-- Why it matters: there are enough products to fill a gift page, with
-- kitchenware as the main theme.

-- Q5. Which Gold members in Western Sydney can we invite to a VIP night?
-- Why: the Parramatta store is hosting an event and can only contact
-- customers who agreed to marketing.

SELECT * FROM customers LIMIT 30;

SELECT customer_id, 
first_name, 
suburb,
postcode, 
loyalty_tier 
FROM customers
WHERE suburb IN ('Blacktown','Parramatta','Castle Hill','Liverpool','Penrith') AND 
loyalty_tier = 'Gold'
ORDER BY postcode ASC, customer_id ASC; 

-- Finding: 27 Gold members in Western Sydney can be invited, and 9 of them live in Parramatta itself.
-- Why it matters: the list is small enough for personal invitations,
-- and everyone on it has agreed to be contacted.

-- Q6. Which online and click-and-collect orders did Parramatta get in the
-- first three days of the 2025 Boxing Day sale?
-- Why: the store manager wants to plan packing and pick-up staff.

SELECT * FROM orders;

SELECT
    order_id,
    order_datetime,
    sales_channel
FROM orders
WHERE store_id = 1
  AND sales_channel IN ('Click and Collect', 'Online')
  AND order_datetime >= '2025-12-26'
  AND order_datetime < '2025-12-29'
ORDER BY order_datetime;


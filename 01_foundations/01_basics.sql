-- ============================================================
-- Wattlebird Home & Garden | Topic 1: Basics
-- SELECT, ORDER BY, DISTINCT, LIMIT, COUNT
-- ============================================================
USE wattlebird_analytics;

-- Q1. What are the 10 most expensive products we sell?
-- Why: the buying team wants to know where the big-ticket items sit.

SELECT product_name,
sku, 
list_price
FROM products
ORDER BY list_price DESC,product_name
LIMIT 10;  

-- Finding: 8 of the 10 most expensive products are outdoor furniture or BBQs.
-- Why it matters: one return or one big discount on these items costs far more
-- than on a $5 seedling, so they are worth watching closely.

-- Q2. Which states and territories do we have stores in?
-- Why: marketing wants to know where local ads make sense.

SELECT DISTINCT state
FROM stores
ORDER BY state;

-- Finding: our 19 stores cover all 8 Australian states and territories.
-- Why it matters: a national campaign makes sense, because every state
-- has at least one store to send customers to.

-- Q3. How many customers do we have, how many can we email,
-- and how many have joined the loyalty program?
-- Why: marketing needs to know how many people it can reach.

SELECT COUNT(*) AS total_customers
FROM customers;

SELECT COUNT(email) AS customers_with_email
FROM customers 
WHERE email IS NOT NULL; 

SELECT COUNT(customer_id) AS loyalty_members
FROM customers 
WHERE loyalty_tier IS NOT NULL; 

SELECT COUNT(DISTINCT loyalty_tier) AS 	loyalty_tiers
FROM customers 
WHERE loyalty_tier IS NOT NULL; 

-- Finding: we can email 96% of our 4,200 customers, but only 58% have joined the loyalty program.
-- Why it matters: 1,773 customers are not members yet, and most can be
-- reached by email, so a sign-up campaign would be cheap to run.



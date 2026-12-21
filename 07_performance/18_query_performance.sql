-- ============================================================
-- Wattlebird Home & Garden | Topic 18: Query performance
-- EXPLAIN and EXPLAIN ANALYZE, before and after an index
-- ============================================================
USE wattlebird_analytics;

-- EXPLAIN shows MySQL's plan without running the query.
-- The columns to read first:
--   type  ALL = reads every row (slowest)
--         index = reads the whole index
--         range = reads part of an index
--         ref / eq_ref / const = jumps to the matching rows (fastest)
--   key   the index MySQL chose (NULL = none)
--   rows  roughly how many rows MySQL expects to read
--
-- EXPLAIN ANALYZE actually runs the query and shows the real time and
-- row counts for each step. Read it from the most indented line up.
-- Your times will differ from these, because they depend on your PC.


-- Q44. Make the customer lookup at the service desk faster.
-- Why: staff search by surname and first name many times a day.

-- Before: type = ALL, key = NULL, about 4,200 rows read
EXPLAIN
SELECT customer_id, first_name, last_name, suburb, loyalty_tier
FROM customers
WHERE last_name = 'Nguyen'
  AND first_name = 'Mia';

CREATE INDEX idx_customers_name ON customers (last_name, first_name);

-- After: type = ref, key = idx_customers_name, about 1 row
EXPLAIN
SELECT customer_id, first_name, last_name, suburb, loyalty_tier
FROM customers
WHERE last_name = 'Nguyen'
  AND first_name = 'Mia';

-- Finding: the index took the lookup from reading about 4,200 customers
-- to about 1.
-- Why it matters: a search used all day should not read the whole table.


-- Q45. Measure a real report before and after an index.
-- Why: EXPLAIN is an estimate. EXPLAIN ANALYZE runs the query, so we
-- can see if the index really saves time.
-- The report: online sales for the EOFY sale weeks in June 2026.

-- Before: look for "Table scan on o" near the bottom of the output
EXPLAIN ANALYZE
SELECT COUNT(DISTINCT o.order_id) AS total_orders,
       SUM(oi.line_total)         AS total_sales
FROM orders o
JOIN order_items oi ON oi.order_id = o.order_id
WHERE o.sales_channel = 'Online'
  AND o.order_datetime >= '2026-06-08'
  AND o.order_datetime <  '2026-07-01';

CREATE INDEX idx_orders_channel_datetime ON orders (sales_channel, order_datetime);

-- After: look for "Covering index range scan on o using
-- idx_orders_channel_datetime"
EXPLAIN ANALYZE
SELECT COUNT(DISTINCT o.order_id) AS total_orders,
       SUM(oi.line_total)         AS total_sales
FROM orders o
JOIN order_items oi ON oi.order_id = o.order_id
WHERE o.sales_channel = 'Online'
  AND o.order_datetime >= '2026-06-08'
  AND o.order_datetime <  '2026-07-01';

-- The report itself
SELECT COUNT(DISTINCT o.order_id) AS total_orders,
       SUM(oi.line_total)         AS total_sales
FROM orders o
JOIN order_items oi ON oi.order_id = o.order_id
WHERE o.sales_channel = 'Online'
  AND o.order_datetime >= '2026-06-08'
  AND o.order_datetime <  '2026-07-01';

-- Finding: before the index, MySQL scanned all 18,240 orders to find
-- the 217 it needed. After it, MySQL read only those 217, and in our
-- test the whole query went from about 5.3 ms to about 0.8 ms.
-- The report: 217 online orders worth $40,686.98 in the EOFY weeks.
-- Why it matters: always measure before and after. An index that
-- EXPLAIN likes is only worth keeping if the real query gets faster.

-- Clean up, so this file can be run again
DROP INDEX idx_customers_name ON customers;
DROP INDEX idx_orders_channel_datetime ON orders;

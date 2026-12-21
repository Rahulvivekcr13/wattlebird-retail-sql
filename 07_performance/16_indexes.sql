-- ============================================================
-- Wattlebird Home & Garden | Topic 16: Indexes
-- B-tree indexes, composite indexes, when to use them, bitmap indexes
-- ============================================================
USE wattlebird_analytics;

-- An index is like the index at the back of a book. Without it, MySQL
-- reads every row to find a match (a "full table scan"). With it, MySQL
-- jumps straight to the matching rows.
--
-- MySQL's normal index is a B-tree: a sorted tree of values, so it is
-- fast for =, <, >, BETWEEN and LIKE 'abc%' (but not LIKE '%abc').
--
-- Primary keys, UNIQUE rules and foreign keys already get an index
-- automatically. This shows the indexes the orders table has now:
SHOW INDEX FROM orders;


-- Q41. Speed up searches on the order date.
-- Why: nearly every report filters orders by date, and order_datetime
-- has no index yet.

-- Before: "type = ALL" means MySQL reads every row (about 18,000)
EXPLAIN
SELECT order_id, order_datetime, store_id
FROM orders
WHERE order_datetime >= '2026-06-26'
  AND order_datetime <  '2026-06-29';

CREATE INDEX idx_orders_datetime ON orders (order_datetime);

-- After: "type = range" and "key = idx_orders_datetime", about 150 rows
EXPLAIN
SELECT order_id, order_datetime, store_id
FROM orders
WHERE order_datetime >= '2026-06-26'
  AND order_datetime <  '2026-06-29';

-- The trap: wrapping the column in a function stops MySQL searching
-- the index. It has to work out DATE() for every row first, so it
-- goes back to reading all of them (type = index, about 18,000 rows).
EXPLAIN
SELECT order_id
FROM orders
WHERE DATE(order_datetime) = '2026-06-27';

-- Finding: the index cut the rows MySQL reads from about 18,000 to
-- about 150, but only when the column is left plain in WHERE.
-- Why it matters: this is why we filter dates with >= and < instead of
-- DATE(order_datetime) = ... (the habit from Q6 and Q12).


-- Q42. Speed up the online team's searches by channel and date.
-- Why: they always filter on both the sales channel and the date.

-- A composite index covers two or more columns, in the order you list.
CREATE INDEX idx_orders_channel_datetime ON orders (sales_channel, order_datetime);

-- Uses both columns of the index
EXPLAIN
SELECT COUNT(*)
FROM orders
WHERE sales_channel = 'Online'
  AND order_datetime >= '2026-06-01'
  AND order_datetime <  '2026-07-01';

-- Uses only the first column, which still works
EXPLAIN
SELECT COUNT(*)
FROM orders
WHERE sales_channel = 'Online';

-- The leftmost rule: a composite index is sorted by its first column,
-- then the second, like a phone book sorted by surname, then first
-- name. So (sales_channel, order_datetime) helps queries that filter on
-- sales_channel, or on both. A query on order_datetime alone cannot
-- normally use it. MySQL 8.0 can sometimes "skip scan" when the first
-- column has very few values, but do not rely on that.

-- When to add an index:
--   Yes: columns used often in WHERE, JOIN ... ON or ORDER BY, on big
--        tables, where the filter keeps only a small share of rows.
--   No:  small tables, columns with only a few values used alone, or
--        tables that are written to far more often than they are read.
--        Every index takes disk space and slows down INSERT and UPDATE,
--        because the index has to be updated too.

-- Bitmap indexes (the idea only, MySQL does not have them):
-- A bitmap index stores one string of 1s and 0s for each value.
-- For sales_channel it would keep three strings:
--   Online             1 0 0 1 0 ...   (1 = this row is Online)
--   In Store           0 1 0 0 1 ...
--   Click and Collect  0 0 1 0 0 ...
-- Combining filters is then just AND or OR on those strings, which is
-- very fast. They suit columns with few values in data warehouses that
-- are mostly read, such as Oracle. They are slow to update, which is why
-- busy systems like MySQL use B-trees instead.

-- Finding: the composite index serves the online team's most common
-- query using both columns.
-- Why it matters: one well-ordered composite index can replace two
-- single-column indexes, as long as the most-filtered column is first.

-- Clean up, so this file can be run again and Topic 18 starts from a
-- table with no date index. (MySQL 8.0 has no CREATE INDEX IF NOT EXISTS.)
DROP INDEX idx_orders_datetime ON orders;
DROP INDEX idx_orders_channel_datetime ON orders;

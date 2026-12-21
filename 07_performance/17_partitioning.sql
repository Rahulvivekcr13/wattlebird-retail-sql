-- ============================================================
-- Wattlebird Home & Garden | Topic 17: Partitioning
-- RANGE COLUMNS partitioning by Australian financial year
-- ============================================================
USE wattlebird_analytics;

-- Partitioning splits one big table into smaller pieces, stored
-- separately but still queried as one table. When a query filters on
-- the partition column, MySQL only reads the pieces it needs
-- ("partition pruning").
--
-- Two MySQL rules shape this example:
--   1. A partitioned table cannot have foreign keys, so we partition a
--      copy of orders and keep the real orders table as it is.
--   2. Every unique key, including the primary key, must contain the
--      partition column, so the key is (order_id, order_datetime).


-- Q43. Store the order history split by financial year.
-- Why: most reports only need the current year, and old years could
-- later be archived or removed one piece at a time.

DROP TABLE IF EXISTS orders_partitioned;

CREATE TABLE orders_partitioned (
    order_id        INT           NOT NULL,
    order_datetime  DATETIME      NOT NULL,
    customer_id     INT           NULL,
    store_id        INT           NOT NULL,
    employee_id     INT           NULL,
    promotion_id    INT           NULL,
    sales_channel   VARCHAR(20)   NOT NULL,
    order_status    VARCHAR(15)   NOT NULL,
    shipping_fee    DECIMAL(8,2)  NOT NULL,
    delivered_date  DATE          NULL,
    PRIMARY KEY (order_id, order_datetime)
)
PARTITION BY RANGE COLUMNS (order_datetime) (
    PARTITION p_fy2023_24 VALUES LESS THAN ('2024-07-01'),
    PARTITION p_fy2024_25 VALUES LESS THAN ('2025-07-01'),
    PARTITION p_fy2025_26 VALUES LESS THAN ('2026-07-01'),
    PARTITION p_future    VALUES LESS THAN (MAXVALUE)
);

INSERT INTO orders_partitioned
SELECT order_id, order_datetime, customer_id, store_id, employee_id,
       promotion_id, sales_channel, order_status, shipping_fee, delivered_date
FROM orders;

-- How many rows went into each piece
SELECT partition_name, table_rows
FROM information_schema.partitions
WHERE table_schema = 'wattlebird_analytics'
  AND table_name = 'orders_partitioned'
ORDER BY partition_ordinal_position;

-- Partition pruning: the "partitions" column shows only p_fy2025_26
EXPLAIN
SELECT COUNT(*)
FROM orders_partitioned
WHERE order_datetime >= '2025-07-01'
  AND order_datetime <  '2026-07-01';

-- Without a date filter, MySQL has to read every piece
EXPLAIN
SELECT COUNT(*)
FROM orders_partitioned
WHERE sales_channel = 'Online';

-- Removing a whole year is instant, compared with a slow DELETE:
-- ALTER TABLE orders_partitioned TRUNCATE PARTITION p_fy2023_24;

-- Note: table_rows is an estimate, so it can be slightly off. For an
-- exact count, use COUNT(*) with the date range.
-- Finding: the 18,240 orders split into three financial years of about
-- 5,600 to 6,600 rows, and a query for 2025-26 reads only that piece.
-- Why it matters: partitioning pays off on tables with millions of rows.
-- At 18,000 rows it makes little difference to speed, so it is here to
-- show the method.
-- Different from PostgreSQL: there you create each partition as its own
-- table (CREATE TABLE ... PARTITION OF), and foreign keys are allowed.

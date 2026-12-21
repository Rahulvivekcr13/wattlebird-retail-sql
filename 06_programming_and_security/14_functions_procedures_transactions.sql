-- ============================================================
-- Wattlebird Home & Garden | Topic 14: Functions, procedures and
-- transactions
-- User-defined functions, stored procedures with IN and OUT parameters,
-- a materialized view (summary table + refresh procedure),
-- START TRANSACTION, COMMIT, ROLLBACK, SAVEPOINT
-- ============================================================
USE wattlebird_analytics;

-- DELIMITER: a function or procedure contains semicolons inside it.
-- DELIMITER $$ tells MySQL to treat $$ as the end of the statement
-- instead, until we switch back with DELIMITER ;


-- Q37. Create a function that turns any date into its Australian
-- financial year, like '2025-26'.
-- Why: almost every report needs the financial year, and the CASE
-- logic is easy to get wrong when it is copied by hand.

DROP FUNCTION IF EXISTS fn_financial_year;

DELIMITER $$
CREATE FUNCTION fn_financial_year(p_date DATETIME)
RETURNS VARCHAR(7)
DETERMINISTIC
NO SQL
BEGIN
    DECLARE v_end_year INT;
    IF MONTH(p_date) >= 7 THEN
        SET v_end_year = YEAR(p_date) + 1;
    ELSE
        SET v_end_year = YEAR(p_date);
    END IF;
    RETURN CONCAT(v_end_year - 1, '-', RIGHT(v_end_year, 2));
END $$
DELIMITER ;

-- Test it on the edges of a financial year
SELECT fn_financial_year('2025-06-30 23:59:59') AS last_day_of_fy,
       fn_financial_year('2025-07-01 00:00:00') AS first_day_of_fy;

-- Use it like any built-in function
SELECT fn_financial_year(order_datetime) AS financial_year,
       COUNT(*)                          AS total_orders
FROM orders
WHERE order_status <> 'Cancelled'
GROUP BY financial_year
ORDER BY financial_year;

-- Note: DETERMINISTIC means the same input always gives the same output.
-- MySQL requires this (or READS SQL DATA / NO SQL) when binary logging
-- is on, which is the default in MySQL 8.0.
-- Result: 30 June 2025 is in 2024-25, and 1 July 2025 starts 2025-26.
-- Why it matters: one tested function replaces copied CASE logic.


-- Q38. Create a procedure that reports one store's sales for a given
-- financial year, and a summary table that acts as a materialized view.
-- Why: store managers ask for the same report every month, and
-- dashboards need fast, pre-calculated monthly totals.

-- Part A: a procedure with IN and OUT parameters
DROP PROCEDURE IF EXISTS sp_store_sales;

DELIMITER $$
CREATE PROCEDURE sp_store_sales(
    IN  p_store_id       INT,
    IN  p_financial_year VARCHAR(7),
    OUT p_total_sales    DECIMAL(12,2)
)
BEGIN
    -- 1. Monthly sales for the store and year
    SELECT DATE_FORMAT(o.order_datetime, '%Y-%m') AS sales_month,
           COUNT(DISTINCT o.order_id)            AS total_orders,
           SUM(oi.line_total)                    AS sales_inc_gst
    FROM orders o
    JOIN order_items oi ON oi.order_id = o.order_id
    WHERE o.store_id = p_store_id
      AND o.order_status <> 'Cancelled'
      AND fn_financial_year(o.order_datetime) = p_financial_year
    GROUP BY sales_month
    ORDER BY sales_month;

    -- 2. The year's total, passed back through the OUT parameter
    SELECT SUM(oi.line_total)
    INTO p_total_sales
    FROM orders o
    JOIN order_items oi ON oi.order_id = o.order_id
    WHERE o.store_id = p_store_id
      AND o.order_status <> 'Cancelled'
      AND fn_financial_year(o.order_datetime) = p_financial_year;
END $$
DELIMITER ;

-- Run it for Parramatta (store 1) in 2025-26
CALL sp_store_sales(1, '2025-26', @parramatta_total);
SELECT @parramatta_total AS parramatta_fy26_sales;

-- Part B: a materialized view
-- MySQL has no CREATE MATERIALIZED VIEW (PostgreSQL does). Instead we
-- store the result in a normal table and refresh it with a procedure.
DROP TABLE IF EXISTS mv_store_monthly_sales;

CREATE TABLE mv_store_monthly_sales (
    store_id       INT           NOT NULL,
    sales_month    CHAR(7)       NOT NULL,
    total_orders   INT           NOT NULL,
    sales_inc_gst  DECIMAL(12,2) NOT NULL,
    refreshed_at   DATETIME      NOT NULL,
    CONSTRAINT pk_mv_store_monthly_sales PRIMARY KEY (store_id, sales_month)
);

DROP PROCEDURE IF EXISTS sp_refresh_store_monthly_sales;

DELIMITER $$
CREATE PROCEDURE sp_refresh_store_monthly_sales()
BEGIN
    TRUNCATE TABLE mv_store_monthly_sales;

    INSERT INTO mv_store_monthly_sales
        (store_id, sales_month, total_orders, sales_inc_gst, refreshed_at)
    SELECT o.store_id,
           DATE_FORMAT(o.order_datetime, '%Y-%m'),
           COUNT(DISTINCT o.order_id),
           SUM(oi.line_total),
           NOW()
    FROM orders o
    JOIN order_items oi ON oi.order_id = o.order_id
    WHERE o.order_status <> 'Cancelled'
    GROUP BY o.store_id, DATE_FORMAT(o.order_datetime, '%Y-%m');
END $$
DELIMITER ;

CALL sp_refresh_store_monthly_sales();

-- Reading the summary table is fast: no joins, no grouping
SELECT store_id, sales_month, total_orders, sales_inc_gst
FROM mv_store_monthly_sales
WHERE store_id = 1
  AND sales_month BETWEEN '2025-12' AND '2026-01'
ORDER BY sales_month;

-- Result: Parramatta sold $144,511.48 in 2025-26, the same figure as Q16.
-- Why it matters: a procedure gives managers a one-line report, and the
-- summary table makes dashboards fast. The trade-off is that the table
-- is only as fresh as its last refresh.


-- Q39. Take a workshop booking safely with a transaction.
-- Why: a booking changes more than one row. Either every change
-- happens or none of them does, so the data is never half-updated.

-- Part A: COMMIT keeps the changes, ROLLBACK TO SAVEPOINT undoes part
START TRANSACTION;

    INSERT INTO workshop_bookings
        (booking_code, store_id, customer_id, workshop_name, workshop_date, seats, total_price)
    VALUES ('WS-0010', 3, 1211, 'Composting Made Easy', '2026-10-10', 2, 40.00);

    SAVEPOINT after_new_booking;

    -- A mistake: the price is set to zero
    UPDATE workshop_bookings
    SET total_price = 0
    WHERE booking_code = 'WS-0010';

    -- Undo only the mistake, and keep the new booking
    ROLLBACK TO SAVEPOINT after_new_booking;

COMMIT;

SELECT booking_code, workshop_name, seats, total_price, instructor_name
FROM workshop_bookings
WHERE booking_code = 'WS-0010';

-- Part B: ROLLBACK undoes everything since START TRANSACTION
START TRANSACTION;

    DELETE FROM workshop_bookings
    WHERE booking_code = 'WS-0010';

    SELECT COUNT(*) AS bookings_inside_transaction FROM workshop_bookings;

ROLLBACK;

SELECT COUNT(*) AS bookings_after_rollback FROM workshop_bookings;

-- Clean up, so this file can be run again
DELETE FROM workshop_bookings
WHERE booking_code = 'WS-0010';

-- Result: the booking kept its $40 price because the mistake was rolled
-- back to the savepoint, and the full ROLLBACK brought the deleted
-- booking back (3 bookings inside, 4 after).
-- Note: CREATE, ALTER and DROP save straight away (an implicit commit),
-- so they cannot be rolled back in MySQL. PostgreSQL can roll them back.
-- Why it matters: transactions protect the data when a step fails part
-- way through, such as a payment that goes through but a booking that
-- does not.

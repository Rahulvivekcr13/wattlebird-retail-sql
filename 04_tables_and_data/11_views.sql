-- ============================================================
-- Wattlebird Home & Garden | Topic 11: Views
-- CREATE VIEW, ALTER VIEW, CREATE OR REPLACE, RENAME, DROP
-- ============================================================
USE wattlebird_analytics;

-- Start clean, so this file can be run again
DROP VIEW IF EXISTS v_orders_enriched;
DROP VIEW IF EXISTS v_order_summary;


-- Q29. Create a view with one row per order and its money totals.
-- Why: nearly every sales question needs the same joins and GST maths.
-- A view saves that query once, so nobody has to rewrite it.
-- Note: sales_inc_gst is what the customer paid for the items. Sales and
-- profit ex GST remove the 10% GST, because GST goes to the tax office.

CREATE VIEW v_order_summary AS
SELECT
    o.order_id,
    o.order_datetime,
    DATE(o.order_datetime)                         AS order_date,
    o.store_id,
    s.store_name,
    s.state,
    o.customer_id,
    o.sales_channel,
    o.order_status,
    COUNT(oi.order_item_id)                        AS item_lines,
    SUM(oi.quantity)                               AS units,
    SUM(oi.line_total)                             AS sales_inc_gst,
    ROUND(SUM(oi.line_total) / 1.1, 2)             AS sales_ex_gst,
    SUM(oi.quantity * oi.unit_cost)                AS cost,
    ROUND(SUM(oi.line_total) / 1.1
          - SUM(oi.quantity * oi.unit_cost), 2)    AS gross_profit,
    o.shipping_fee
FROM orders o
JOIN stores s       ON s.store_id = o.store_id
JOIN order_items oi ON oi.order_id = o.order_id
GROUP BY o.order_id, o.order_datetime, o.store_id, s.store_name, s.state,
         o.customer_id, o.sales_channel, o.order_status, o.shipping_fee;

-- Use it like a table
SELECT order_id, order_date, store_name, sales_channel,
       units, sales_inc_gst, sales_ex_gst, gross_profit
FROM v_order_summary
WHERE order_id IN (25038, 25070);

-- Result: one row per order, so a plain COUNT(*) or SUM works on it
-- with no repeated rows. Order 25038 made $21.78 profit on $83.92.
-- Why it matters: everyone gets the same numbers from the same logic,
-- and the view always shows the latest data because it stores no rows.


-- Q30. Change the view, then rename it and practise dropping a view.
-- Why: finance wants the Australian financial year and the promotion
-- name on every order, and a clearer view name.

-- 1. ALTER VIEW replaces the query behind the view
ALTER VIEW v_order_summary AS
SELECT
    o.order_id,
    o.order_datetime,
    DATE(o.order_datetime)                         AS order_date,
    CASE
        WHEN MONTH(o.order_datetime) >= 7
            THEN CONCAT(YEAR(o.order_datetime), '-', RIGHT(YEAR(o.order_datetime) + 1, 2))
        ELSE CONCAT(YEAR(o.order_datetime) - 1, '-', RIGHT(YEAR(o.order_datetime), 2))
    END                                            AS financial_year,
    o.store_id,
    s.store_name,
    s.state,
    o.customer_id,
    o.sales_channel,
    o.order_status,
    COALESCE(p.promotion_name, 'No promotion')     AS promotion_name,
    COUNT(oi.order_item_id)                        AS item_lines,
    SUM(oi.quantity)                               AS units,
    SUM(oi.line_total)                             AS sales_inc_gst,
    ROUND(SUM(oi.line_total) / 1.1, 2)             AS sales_ex_gst,
    SUM(oi.quantity * oi.unit_cost)                AS cost,
    ROUND(SUM(oi.line_total) / 1.1
          - SUM(oi.quantity * oi.unit_cost), 2)    AS gross_profit,
    o.shipping_fee
FROM orders o
JOIN stores s           ON s.store_id = o.store_id
JOIN order_items oi     ON oi.order_id = o.order_id
LEFT JOIN promotions p  ON p.promotion_id = o.promotion_id
GROUP BY o.order_id, o.order_datetime, o.store_id, s.store_name, s.state,
         o.customer_id, o.sales_channel, o.order_status, p.promotion_name,
         o.shipping_fee;

-- 2. Rename it. MySQL renames views with RENAME TABLE.
RENAME TABLE v_order_summary TO v_orders_enriched;

-- 3. CREATE OR REPLACE also changes a view, and creates it if missing.
--    Here it makes a small practice view, which step 4 then drops.
CREATE OR REPLACE VIEW v_practice AS
SELECT financial_year, COUNT(*) AS total_orders
FROM v_orders_enriched
GROUP BY financial_year;

SELECT * FROM v_practice ORDER BY financial_year;

-- 4. Drop the practice view
DROP VIEW IF EXISTS v_practice;

-- Check: sales by financial year from the renamed view
SELECT financial_year,
       COUNT(*)                 AS total_orders,
       SUM(sales_ex_gst)        AS sales_ex_gst,
       SUM(gross_profit)        AS gross_profit
FROM v_orders_enriched
WHERE order_status <> 'Cancelled'
GROUP BY financial_year
ORDER BY financial_year;

-- Result: the view now shows the financial year and promotion on each
-- order, under the clearer name v_orders_enriched.
-- Why it matters: changing a view changes every report built on it,
-- so one fix in one place reaches everyone.
-- Different from PostgreSQL: there you rename with ALTER VIEW ... RENAME TO.

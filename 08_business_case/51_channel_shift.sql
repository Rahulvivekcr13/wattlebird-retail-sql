-- ============================================================
-- Wattlebird Home & Garden | Business case 6 of 6
-- Q51. How is the move to online changing the business?
-- Needs the v_orders_enriched view (04_tables_and_data/11_views.sql).
-- ============================================================
USE wattlebird_analytics;

-- Approach: three views of the same question:
--   1. Share of orders and sales by channel, per financial year
--   2. Cancellations and returns by channel (the cost of online)
--   3. Online delivery times by state against our 7-day promise

-- 1. Channel mix
SELECT
    financial_year,
    ROUND(SUM(CASE WHEN sales_channel = 'Online' THEN 1 ELSE 0 END) / COUNT(*) * 100, 1)
                                                        AS online_orders_pct,
    ROUND(SUM(CASE WHEN sales_channel = 'Click and Collect' THEN 1 ELSE 0 END) / COUNT(*) * 100, 1)
                                                        AS click_collect_orders_pct,
    ROUND(SUM(CASE WHEN sales_channel <> 'In Store' THEN sales_ex_gst ELSE 0 END)
          / SUM(sales_ex_gst) * 100, 1)                 AS not_in_store_sales_pct
FROM v_orders_enriched
WHERE order_status <> 'Cancelled'
GROUP BY financial_year
ORDER BY financial_year;

-- 2. Cancellations (all orders) and returns (item lines on completed orders)
WITH cancels AS (
    SELECT sales_channel,
           ROUND(SUM(CASE WHEN order_status = 'Cancelled' THEN 1 ELSE 0 END)
                 / COUNT(*) * 100, 1) AS cancelled_pct
    FROM orders
    GROUP BY sales_channel
),
returns_by_channel AS (
    SELECT o.sales_channel,
           ROUND(COUNT(r.return_id) / COUNT(*) * 100, 1) AS returned_lines_pct
    FROM order_items oi
    JOIN orders o       ON o.order_id = oi.order_id
    LEFT JOIN returns r ON r.order_item_id = oi.order_item_id
    WHERE o.order_status = 'Completed'
    GROUP BY o.sales_channel
)
SELECT c.sales_channel, c.cancelled_pct, r.returned_lines_pct
FROM cancels c
JOIN returns_by_channel r ON r.sales_channel = c.sales_channel
ORDER BY c.cancelled_pct DESC;

-- 3. Delivery time by state, 2025-26 (state of the store that shipped it)
SELECT
    s.state,
    COUNT(*)                                                  AS delivered_orders,
    ROUND(AVG(DATEDIFF(o.delivered_date, o.order_datetime)), 1) AS avg_days,
    MAX(DATEDIFF(o.delivered_date, o.order_datetime))         AS slowest_days,
    ROUND(SUM(CASE WHEN DATEDIFF(o.delivered_date, o.order_datetime) > 7 THEN 1 ELSE 0 END)
          / COUNT(*) * 100, 1)                                AS late_pct
FROM orders o
JOIN stores s ON s.store_id = o.store_id
WHERE o.delivered_date IS NOT NULL
  AND o.order_datetime >= '2025-07-01'
  AND o.order_datetime <  '2026-07-01'
GROUP BY s.state
ORDER BY avg_days DESC;

-- Finding: online grew from 19.3% to 31.5% of orders in two years, and
-- online plus click and collect now bring 43% of sales (up from 27%).
-- Online orders are cancelled 9 times as often as in-store ones (3.5%
-- against 0.4%) and returned twice as often (6.3% against 3.1%), while
-- click and collect looks like in-store for returns (3.2%). Deliveries
-- from NT (65% late), WA (43%) and Tasmania (30%) often break the 7-day
-- promise. The eastern states are never late.
-- Recommendation: promote click and collect, which brings online growth
-- with in-store return rates and no shipping. Promise 10 days for WA,
-- NT and Tasmania until delivery there is faster.

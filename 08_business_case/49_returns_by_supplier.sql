-- ============================================================
-- Wattlebird Home & Garden | Business case 4 of 6
-- Q49. Which suppliers cause the most returns?
-- ============================================================
USE wattlebird_analytics;

-- Approach: two CTEs at the same level of detail (one row per
-- supplier), so joining them does not repeat any rows:
--   sold:     how many item lines each supplier's products sold
--   returned: how many came back, how many as "Faulty", and the refunds
-- Only completed orders can be returned, so only those are counted.

WITH sold AS (
    SELECT p.supplier_id,
           COUNT(*)            AS lines_sold,
           SUM(oi.line_total)  AS sales_inc_gst
    FROM order_items oi
    JOIN orders o   ON o.order_id   = oi.order_id
    JOIN products p ON p.product_id = oi.product_id
    WHERE o.order_status = 'Completed'
    GROUP BY p.supplier_id
),
returned AS (
    SELECT p.supplier_id,
           COUNT(*)                                            AS lines_returned,
           SUM(CASE WHEN r.return_reason = 'Faulty' THEN 1 ELSE 0 END) AS faulty_returns,
           SUM(r.refund_amount)                                AS refunds
    FROM returns r
    JOIN order_items oi ON oi.order_item_id = r.order_item_id
    JOIN products p     ON p.product_id     = oi.product_id
    GROUP BY p.supplier_id
)
SELECT
    s.supplier_name,
    s.country,
    so.lines_sold,
    COALESCE(re.lines_returned, 0)                                   AS lines_returned,
    ROUND(COALESCE(re.lines_returned, 0) / so.lines_sold * 100, 1)   AS return_rate_pct,
    ROUND(re.faulty_returns / re.lines_returned * 100, 1)            AS faulty_share_pct,
    ROUND(COALESCE(re.refunds, 0), 2)                                AS refunds,
    ROUND(COALESCE(re.refunds, 0) / SUM(re.refunds) OVER () * 100, 1) AS share_of_all_refunds_pct
FROM sold so
JOIN suppliers s      ON s.supplier_id = so.supplier_id
LEFT JOIN returned re ON re.supplier_id = so.supplier_id
ORDER BY return_rate_pct DESC;

-- Compare the two furniture suppliers product by product
SELECT
    s.supplier_name,
    p.product_name,
    COUNT(oi.order_item_id)                                     AS lines_sold,
    COUNT(r.return_id)                                          AS lines_returned,
    ROUND(COUNT(r.return_id) / COUNT(oi.order_item_id) * 100, 1) AS return_rate_pct
FROM products p
JOIN suppliers s    ON s.supplier_id = p.supplier_id
JOIN order_items oi ON oi.product_id = p.product_id
JOIN orders o       ON o.order_id    = oi.order_id
LEFT JOIN returns r ON r.order_item_id = oi.order_item_id
WHERE p.category_id = 6
  AND o.order_status = 'Completed'
GROUP BY s.supplier_name, p.product_name
ORDER BY return_rate_pct DESC;

-- Finding: Redgum Outdoor Imports has the highest return rate (14.4%)
-- and 65% of its returns are "Faulty", against about 25% for every
-- other supplier. It sells only about 2% of our item lines but caused
-- 36% of all refunds ($78K of $215K). Banksia Bay sells the same kind
-- of furniture with a lower rate (10.5%) and mostly non-fault reasons,
-- so the problem is Redgum's quality, not furniture in general.
-- Recommendation: raise a quality claim with Redgum, check incoming
-- stock, and move best sellers to Banksia Bay if it does not improve
-- within two quarters. This would also lift the margin from business
-- case 1.

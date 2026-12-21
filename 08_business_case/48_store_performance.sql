-- ============================================================
-- Wattlebird Home & Garden | Business case 3 of 6
-- Q48. Which stores are falling behind?
-- Needs the v_orders_enriched view (04_tables_and_data/11_views.sql).
-- ============================================================
USE wattlebird_analytics;

-- Approach: pivot each store's sales into one column per year, then
-- compare 2025-26 with 2023-24. Two years smooths out one-off swings
-- that small stores get from a few large orders. The company's own
-- growth is worked out once and joined to every store with CROSS JOIN,
-- so each store can be labelled against it.

WITH store_years AS (
    SELECT
        store_name,
        state,
        SUM(CASE WHEN financial_year = '2023-24' THEN sales_ex_gst ELSE 0 END) AS fy2023_24,
        SUM(CASE WHEN financial_year = '2024-25' THEN sales_ex_gst ELSE 0 END) AS fy2024_25,
        SUM(CASE WHEN financial_year = '2025-26' THEN sales_ex_gst ELSE 0 END) AS fy2025_26,
        SUM(CASE WHEN financial_year = '2023-24' THEN 1 ELSE 0 END)            AS orders_fy24,
        SUM(CASE WHEN financial_year = '2025-26' THEN 1 ELSE 0 END)            AS orders_fy26
    FROM v_orders_enriched
    WHERE order_status <> 'Cancelled'
    GROUP BY store_name, state
),
company AS (
    SELECT ROUND((SUM(fy2025_26) / SUM(fy2023_24) - 1) * 100, 1) AS company_growth_pct
    FROM store_years
)
SELECT
    sy.store_name,
    sy.state,
    sy.fy2023_24,
    sy.fy2024_25,
    sy.fy2025_26,
    ROUND((sy.fy2025_26 / NULLIF(sy.fy2023_24, 0) - 1) * 100, 1) AS two_year_growth_pct,
    c.company_growth_pct,
    sy.orders_fy24,
    sy.orders_fy26,
    CASE
        WHEN sy.fy2023_24 = 0 THEN 'New store'
        WHEN sy.fy2025_26 < sy.fy2023_24 THEN 'Shrinking'
        WHEN (sy.fy2025_26 / sy.fy2023_24 - 1) * 100 < c.company_growth_pct
            THEN 'Growing slower than company'
        ELSE 'Growing with or faster than company'
    END AS status
FROM store_years sy
CROSS JOIN company c
ORDER BY two_year_growth_pct IS NULL, two_year_growth_pct;

-- How Geelong's orders split by channel, year by year
SELECT financial_year, sales_channel, COUNT(*) AS total_orders
FROM v_orders_enriched
WHERE store_name = 'Wattlebird Geelong'
  AND order_status <> 'Cancelled'
GROUP BY financial_year, sales_channel
ORDER BY financial_year, total_orders DESC;

-- Finding: the company grew 26.5% over two years, but Geelong shrank
-- 25.8% ($75.4K to $55.9K ex GST) and is the only store down in both
-- years. Its in-store orders fell 41% (306 to 180), much faster than its
-- online orders (104 to 86). Cairns, opened in September 2024, already
-- sells more than Geelong. Belconnen (+1.7%) and Darwin (+7.3%) are also
-- well behind the company.
-- Caution: the 26.5% includes Cairns, which did not exist in 2023-24.
-- Like for like (without Cairns), the company grew 19.9%, so Preston
-- (+23.9%) and Newcastle (+19.5%) are roughly on track.
-- Caution: small stores swing a lot from year to year (Toowoomba was
-- +41% then -5%), so judge them over two years, not one.
-- Recommendation: visit Geelong to find out why shoppers stopped coming
-- in (a new competitor nearby, roadworks, staffing or range) before
-- spending more on marketing there.

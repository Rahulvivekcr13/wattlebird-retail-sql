-- ============================================================
-- Wattlebird Home & Garden | Business case 1 of 6
-- Q46. Are sales growing, and is profit growing with them?
-- Needs the v_orders_enriched view (04_tables_and_data/11_views.sql).
-- Money is ex GST unless a column says inc GST.
-- ============================================================
USE wattlebird_analytics;

-- Approach: total each financial year, then use LAG to compare each
-- year with the one before.

WITH yearly AS (
    SELECT
        financial_year,
        COUNT(*)                                        AS total_orders,
        SUM(sales_ex_gst)                               AS sales,
        SUM(gross_profit)                               AS gross_profit,
        ROUND(SUM(gross_profit) / SUM(sales_ex_gst) * 100, 1) AS margin_pct,
        ROUND(SUM(sales_inc_gst) / COUNT(*), 2)         AS avg_order_value_inc_gst
    FROM v_orders_enriched
    WHERE order_status <> 'Cancelled'
    GROUP BY financial_year
)
SELECT
    financial_year,
    total_orders,
    sales,
    ROUND((sales / LAG(sales) OVER (ORDER BY financial_year) - 1) * 100, 1)
                                                        AS sales_growth_pct,
    gross_profit,
    ROUND((gross_profit / LAG(gross_profit) OVER (ORDER BY financial_year) - 1) * 100, 1)
                                                        AS profit_growth_pct,
    margin_pct,
    avg_order_value_inc_gst
FROM yearly
ORDER BY financial_year;

-- Result
-- | financial_year | orders | sales     | growth | gross_profit | growth | margin |
-- | 2023-24        | 5,548  | $920,107  |        | $369,481     |        | 40.2%  |
-- | 2024-25        | 5,978  | $1,045,679| +13.6% | $417,017     | +12.9% | 39.9%  |
-- | 2025-26        | 6,463  | $1,163,483| +11.3% | $450,384     |  +8.0% | 38.7%  |

-- Finding: sales grew 26% in two years, to $1.16M ex GST, from more
-- orders (+16%) and bigger orders ($182 to $198). But profit grew more
-- slowly each year, and the gross margin slipped from 40.2% to 38.7%.
-- Recommendation: growth is healthy, but something is eating margin.
-- Business cases 2 and 4 look at the two likely causes: deep discounts
-- and refunds.

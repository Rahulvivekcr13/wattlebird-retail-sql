-- ============================================================
-- Wattlebird Home & Garden | Business case 2 of 6
-- Q47. Do our sales events actually make money?
-- Needs the v_orders_enriched view (04_tables_and_data/11_views.sql).
-- ============================================================
USE wattlebird_analytics;

-- Approach: busy days always bring more sales, so the fair test is
-- gross profit per day. We total each day, tag the day with the sale
-- running on it (or "Normal day"), then compare the averages.
-- This counts every order on a sale day, including people who paid
-- full price, because the event drives the whole day's trade.

WITH daily AS (
    SELECT order_date,
           COUNT(*)          AS orders,
           SUM(sales_ex_gst) AS sales,
           SUM(gross_profit) AS gross_profit
    FROM v_orders_enriched
    WHERE order_status <> 'Cancelled'
    GROUP BY order_date
),
tagged AS (
    SELECT d.*,
           COALESCE(TRIM(SUBSTRING_INDEX(p.promotion_name, ' 20', 1)), 'Normal day') AS sales_event,
           p.discount_pct
    FROM daily d
    LEFT JOIN promotions p
           ON d.order_date BETWEEN p.start_date AND p.end_date
)
SELECT
    sales_event,
    MAX(discount_pct)                                   AS discount_pct,
    COUNT(*)                                            AS days,
    ROUND(AVG(orders), 1)                               AS orders_per_day,
    ROUND(AVG(sales))                                   AS sales_per_day,
    ROUND(AVG(gross_profit))                            AS profit_per_day,
    ROUND(SUM(gross_profit) / SUM(sales) * 100, 1)      AS margin_pct
FROM tagged
GROUP BY sales_event
ORDER BY profit_per_day DESC;

-- Result (3 financial years)
-- | sales_event           | off | days | orders/day | sales/day | profit/day | margin |
-- | Black Friday          | 25% |   12 |   45.3     | $7,001    | $1,847     | 26.4%  |
-- | EOFY Sale             | 20% |   66 |   25.0     | $4,222    | $1,321     | 31.3%  |
-- | Fathers Day Gifts     | 10% |   20 |   18.6     | $2,981    | $1,209     | 40.5%  |
-- | Spring Garden Sale    | 15% |   57 |   20.8     | $2,958    | $1,143     | 38.6%  |
-- | Normal day            |     |  822 |   14.2     | $2,594    | $1,113     | 42.9%  |
-- | Mothers Day Gifts     | 10% |   30 |   16.8     | $2,516    | $1,077     | 42.8%  |
-- | Boxing Day Sale       | 30% |   37 |   33.7     | $5,439    | $1,053     | 19.4%  |
-- | Autumn Planting Weeks | 10% |   52 |   16.1     | $2,489    | $1,000     | 40.2%  |

-- Finding: the Boxing Day sale doubles daily sales ($5,439 against
-- $2,594 on a normal day) but makes LESS profit per day ($1,053 against
-- $1,113), because the 30% discount cuts the margin to 19.4%. Black
-- Friday (25% off) and EOFY (20% off) make 66% and 19% more profit per
-- day than a normal day.
-- Caution: a normal day here is an average over the whole year. Late
-- December is busy anyway, so without the sale Boxing Day week would
-- probably beat a normal day, which makes the gap even wider.
-- Recommendation: trial Boxing Day at 20% off, in line with EOFY, and
-- compare profit per day with this year.

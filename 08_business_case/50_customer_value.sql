-- ============================================================
-- Wattlebird Home & Garden | Business case 5 of 6
-- Q50. Which customers are worth the most, and who has gone quiet?
-- Needs the v_orders_enriched view (04_tables_and_data/11_views.sql).
-- ============================================================
USE wattlebird_analytics;

-- Approach: add first, then average. A CTE builds one row per customer
-- (orders, spend, last order), then we group those by loyalty tier.
-- "Gone quiet" = no order in the last six months of the data, so
-- nothing since 1 January 2026. Guests (no account) are left out.

WITH customer_summary AS (
    SELECT customer_id,
           COUNT(*)             AS total_orders,
           SUM(sales_inc_gst)   AS total_spend,
           MAX(order_date)      AS last_order
    FROM v_orders_enriched
    WHERE order_status <> 'Cancelled'
      AND customer_id IS NOT NULL
    GROUP BY customer_id
)
SELECT
    COALESCE(c.loyalty_tier, 'Not a member')                       AS loyalty_tier,
    COUNT(*)                                                       AS customers,
    ROUND(AVG(cs.total_orders), 1)                                 AS avg_orders,
    ROUND(AVG(cs.total_spend), 2)                                  AS avg_spend,
    ROUND(SUM(cs.total_spend) / SUM(SUM(cs.total_spend)) OVER () * 100, 1)
                                                                   AS share_of_spend_pct,
    SUM(CASE WHEN cs.last_order < '2026-01-01' THEN 1 ELSE 0 END)  AS gone_quiet,
    ROUND(SUM(CASE WHEN cs.last_order < '2026-01-01' THEN 1 ELSE 0 END)
          / COUNT(*) * 100, 1)                                     AS gone_quiet_pct
FROM customer_summary cs
JOIN customers c ON c.customer_id = cs.customer_id
GROUP BY COALESCE(c.loyalty_tier, 'Not a member')
ORDER BY avg_spend DESC;

-- The Gold and Silver customers who have gone quiet, most valuable first.
-- This is the call list for the loyalty team.
WITH customer_summary AS (
    SELECT customer_id,
           COUNT(*)             AS total_orders,
           SUM(sales_inc_gst)   AS total_spend,
           MAX(order_date)      AS last_order
    FROM v_orders_enriched
    WHERE order_status <> 'Cancelled'
      AND customer_id IS NOT NULL
    GROUP BY customer_id
)
SELECT c.customer_id, c.first_name, c.state, c.loyalty_tier,
       cs.total_orders, cs.total_spend, cs.last_order,
       c.marketing_opt_in
FROM customer_summary cs
JOIN customers c ON c.customer_id = cs.customer_id
WHERE c.loyalty_tier IN ('Gold', 'Silver')
  AND cs.last_order < '2026-01-01'
ORDER BY cs.total_spend DESC
LIMIT 20;

-- Accounts that have never placed an order
SELECT COUNT(*) AS never_ordered,
       ROUND(COUNT(*) / (SELECT COUNT(*) FROM customers) * 100, 1) AS pct_of_accounts
FROM customers c
WHERE NOT EXISTS (
    SELECT 1 FROM orders o WHERE o.customer_id = c.customer_id
);

-- Finding: a Gold customer spends $2,172 on average, 3.2 times a
-- non-member ($669). The 264 Gold customers are 9% of buyers but bring
-- 19.7% of account holders' spend. Still, 62 Gold customers (23.5%) have
-- not ordered since December 2025, and 1,241 accounts (29.5%) have
-- never ordered at all.
-- Caution: newer customers have had less time to order, so "gone quiet"
-- is a little high for non-members, who joined more recently.
-- Recommendation: start with the call list above. Win-back offers to
-- lapsed Gold and Silver customers are cheap compared with their value,
-- and a welcome offer could activate accounts that never ordered.

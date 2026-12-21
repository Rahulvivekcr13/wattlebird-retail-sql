-- ============================================================
-- Wattlebird Home & Garden | Topic 12: Window functions
-- OVER, PARTITION BY, running totals, ROW_NUMBER, RANK, DENSE_RANK,
-- FIRST_VALUE, LAG, LEAD
-- These queries use the v_orders_enriched view from Topic 11.
-- ============================================================
USE wattlebird_analytics;

-- How a window function differs from GROUP BY:
-- GROUP BY squashes rows into one row per group.
-- A window function keeps every row and adds a calculated column next to it.
--   SUM(x) OVER ()                           total of all rows
--   SUM(x) OVER (PARTITION BY g)             total of each group g
--   SUM(x) OVER (ORDER BY d)                 running total, in date order


-- Q31. How did sales build up month by month in financial year 2025-26?
-- Why: finance tracks progress towards the yearly target.

SELECT
    DATE_FORMAT(order_date, '%Y-%m')                      AS sales_month,
    SUM(sales_ex_gst)                                     AS monthly_sales,
    SUM(SUM(sales_ex_gst)) OVER (ORDER BY DATE_FORMAT(order_date, '%Y-%m'))
                                                          AS running_total,
    ROUND(SUM(SUM(sales_ex_gst)) OVER (ORDER BY DATE_FORMAT(order_date, '%Y-%m'))
          / SUM(SUM(sales_ex_gst)) OVER () * 100, 1)      AS pct_of_year
FROM v_orders_enriched
WHERE financial_year = '2025-26'
  AND order_status <> 'Cancelled'
GROUP BY sales_month
ORDER BY sales_month;

-- Note: SUM(SUM(...)) is a window SUM over the monthly GROUP BY totals.
-- Finding: half of the year's sales ($1.16M ex GST) were reached in
-- December, at 52.5%. December ($147K) and June ($127K) were the
-- biggest months, while autumn (March to May) was the quietest.
-- Why it matters: the Boxing Day and EOFY sales carry the year, so a weak
-- December or June is very hard to make up in other months.


-- Q32. Rank our most loyal customers, and the top store in each state.
-- Why: loyalty wants a top 10 list, and regional managers want to
-- see their best store.

-- Part A: the three ranking functions handle ties differently
SELECT
    customer_id,
    COUNT(*)                                     AS completed_orders,
    ROW_NUMBER() OVER (ORDER BY COUNT(*) DESC)   AS row_num,
    RANK()       OVER (ORDER BY COUNT(*) DESC)   AS rank_num,
    DENSE_RANK() OVER (ORDER BY COUNT(*) DESC)   AS dense_rank_num
FROM orders
WHERE customer_id IS NOT NULL
  AND order_status = 'Completed'
GROUP BY customer_id
ORDER BY completed_orders DESC, customer_id
LIMIT 12;

-- ROW_NUMBER: always 1, 2, 3, 4 (ties get different numbers)
-- RANK:       1, 2, 3, 3, 5 (ties share, then it skips)
-- DENSE_RANK: 1, 2, 3, 3, 4 (ties share, no gaps)

-- Part B: PARTITION BY restarts the ranking for each state
SELECT state, store_name, total_sales, rank_in_state
FROM (
    SELECT
        state,
        store_name,
        SUM(sales_ex_gst) AS total_sales,
        RANK() OVER (PARTITION BY state ORDER BY SUM(sales_ex_gst) DESC) AS rank_in_state
    FROM v_orders_enriched
    WHERE financial_year = '2025-26'
      AND order_status <> 'Cancelled'
    GROUP BY state, store_name
) ranked
WHERE rank_in_state = 1
ORDER BY total_sales DESC;

-- Finding: two customers tie on 59 orders, which shows how each function
-- numbers ties. Parramatta is the top store in NSW and in the company.
-- Why it matters: for a "top 10" list, RANK or DENSE_RANK is fairer than
-- ROW_NUMBER, which splits a tie at random.


-- Q33. How did each month compare with the month before and after?
-- Why: management wants to see the size of each jump or drop.

SELECT
    sales_month,
    monthly_sales,
    LAG(monthly_sales)  OVER (ORDER BY sales_month)   AS previous_month,
    ROUND((monthly_sales - LAG(monthly_sales) OVER (ORDER BY sales_month))
          / LAG(monthly_sales) OVER (ORDER BY sales_month) * 100, 1)
                                                      AS change_pct,
    LEAD(monthly_sales) OVER (ORDER BY sales_month)   AS next_month,
    FIRST_VALUE(monthly_sales) OVER (ORDER BY sales_month)
                                                      AS july_sales
FROM (
    SELECT DATE_FORMAT(order_date, '%Y-%m') AS sales_month,
           SUM(sales_ex_gst)               AS monthly_sales
    FROM v_orders_enriched
    WHERE financial_year = '2025-26'
      AND order_status <> 'Cancelled'
    GROUP BY sales_month
) monthly
ORDER BY sales_month;

-- Finding: the biggest jumps were June (+80.1%) and December (+38.0%),
-- and the biggest drop was February (-28.4%) after the January sales.
-- Why it matters: month-on-month change shows the size of each swing,
-- so staffing and stock can be planned for the busy weeks.


-- Review of Q21: the same "above its category average" question,
-- written with a window function instead of a correlated subquery.
SELECT product_name, category_id, list_price, category_avg
FROM (
    SELECT
        product_name,
        category_id,
        list_price,
        ROUND(AVG(list_price) OVER (PARTITION BY category_id), 2) AS category_avg
    FROM products
) p
WHERE list_price > 2.5 * category_avg
ORDER BY list_price DESC, product_name;

-- Same 13 rows as Q21. The category average is worked out once, in one
-- line, and can be used again in WHERE through the outer query.

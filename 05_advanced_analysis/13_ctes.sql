-- ============================================================
-- Wattlebird Home & Garden | Topic 13: CTEs
-- Single, multiple and recursive common table expressions
-- ============================================================
USE wattlebird_analytics;

-- A CTE is a named step at the top of a query:
--   WITH step_name AS ( a query )
--   SELECT ... FROM step_name;
-- It reads from top to bottom, like a recipe.


-- Q34. How many units does a typical order contain in each channel?
-- Why: the warehouse plans packing stations around order size.
-- Pattern: add first (units per order), then average (per channel).

WITH order_units AS (
    SELECT order_id, SUM(quantity) AS units
    FROM order_items
    GROUP BY order_id
)
SELECT
    o.sales_channel,
    COUNT(*)                  AS total_orders,
    ROUND(AVG(ou.units), 2)   AS avg_units_per_order,
    MAX(ou.units)             AS most_units
FROM orders o
JOIN order_units ou ON ou.order_id = o.order_id
WHERE o.order_status <> 'Cancelled'
GROUP BY o.sales_channel
ORDER BY avg_units_per_order DESC;

-- Finding: a typical order has about 3.7 units in every channel (3.68
-- to 3.70), so order size hardly changes with how people shop.
-- Why it matters: online packing can be planned around small parcels.


-- Q35. Of the customers who first ordered in each financial year, how
-- many came back in a later year?
-- Why: the loyalty team wants to know if new customers stick around.

WITH customer_years AS (          -- step 1: each customer's order years
    SELECT DISTINCT
        customer_id,
        CASE WHEN MONTH(order_datetime) >= 7
             THEN YEAR(order_datetime) + 1
             ELSE YEAR(order_datetime)
        END AS fy_end
    FROM orders
    WHERE customer_id IS NOT NULL
      AND order_status <> 'Cancelled'
),
first_year AS (                   -- step 2: the year each customer started
    SELECT customer_id, MIN(fy_end) AS first_fy
    FROM customer_years
    GROUP BY customer_id
),
came_back AS (                    -- step 3: anyone who ordered in a later year
    SELECT DISTINCT f.customer_id
    FROM first_year f
    JOIN customer_years y
      ON y.customer_id = f.customer_id
     AND y.fy_end > f.first_fy
)
SELECT
    CONCAT(f.first_fy - 1, '-', RIGHT(f.first_fy, 2))   AS first_order_year,
    COUNT(*)                                             AS new_customers,
    COUNT(c.customer_id)                                 AS came_back_later,
    ROUND(COUNT(c.customer_id) / COUNT(*) * 100, 1)      AS came_back_pct
FROM first_year f
LEFT JOIN came_back c ON c.customer_id = f.customer_id
GROUP BY f.first_fy
ORDER BY f.first_fy;

-- Finding: 88.7% of customers who started in 2023-24 ordered again in a
-- later year, and 65.7% of the 2024-25 group did. The 2025-26 group
-- shows 0% because there is no later year in the data yet, not
-- because they left. The 2023-24 group also had two years to return.
-- Why it matters: always check that a group has had time to come back
-- before judging it.


-- Q36. Show every employee's level and reporting line, from the CEO down.
-- Why: HR needs each person's level in the company.

-- A recursive CTE refers to itself. It has two parts:
--   1. the starting row (the CEO, who has no manager)
--   2. UNION ALL, then a query that finds the next level down
-- It repeats step 2 until no new rows are found.

WITH RECURSIVE org_chart AS (
    SELECT
        employee_id,
        CONCAT(first_name, ' ', last_name)   AS employee_name,
        job_title,
        1                                    AS level,
        CAST(CONCAT(first_name, ' ', last_name) AS CHAR(300)) AS reporting_line
    FROM employees
    WHERE manager_id IS NULL

    UNION ALL

    SELECT
        e.employee_id,
        CONCAT(e.first_name, ' ', e.last_name),
        e.job_title,
        oc.level + 1,
        CONCAT(oc.reporting_line, ' > ', e.first_name, ' ', e.last_name)
    FROM employees e
    JOIN org_chart oc ON e.manager_id = oc.employee_id
)
SELECT level, COUNT(*) AS employees
FROM org_chart
GROUP BY level
ORDER BY level;

-- The same CTE, showing the people at the top three levels
WITH RECURSIVE org_chart AS (
    SELECT employee_id, CONCAT(first_name, ' ', last_name) AS employee_name,
           job_title, 1 AS level,
           CAST(CONCAT(first_name, ' ', last_name) AS CHAR(300)) AS reporting_line
    FROM employees
    WHERE manager_id IS NULL
    UNION ALL
    SELECT e.employee_id, CONCAT(e.first_name, ' ', e.last_name),
           e.job_title, oc.level + 1,
           CONCAT(oc.reporting_line, ' > ', e.first_name, ' ', e.last_name)
    FROM employees e
    JOIN org_chart oc ON e.manager_id = oc.employee_id
)
SELECT employee_id, employee_name, job_title, level, reporting_line
FROM org_chart
WHERE level <= 3
ORDER BY level, employee_id;

-- Note: CAST(... AS CHAR(300)) makes room for the longer text in later
-- rounds. Without it, MySQL sizes the column from the CEO's name and
-- cuts the rest off.
-- Finding: the company has 5 levels, from the CEO down to 88 store
-- staff at level 5.
-- Why it matters: a recursive CTE handles any number of levels, so the
-- query keeps working when the company adds a new layer.

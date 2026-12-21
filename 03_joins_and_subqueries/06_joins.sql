-- ============================================================
-- Wattlebird Home & Garden | Topic 6: Joins
-- INNER, LEFT, RIGHT, FULL OUTER, SELF, CROSS and NATURAL joins
-- ============================================================
USE wattlebird_analytics;


-- Q16. Which 5 stores sold the most in financial year 2025-26?
-- Why: management wants to know which stores drive the business.

SELECT
    s.store_name,
    s.state,
    COUNT(DISTINCT o.order_id) AS total_orders,
    SUM(ol.line_total) AS total_sales
FROM stores AS s
JOIN orders AS o
    ON s.store_id = o.store_id
JOIN order_items AS ol
    ON o.order_id = ol.order_id
WHERE o.order_status <> 'Cancelled'
  AND o.order_datetime >= '2025-07-01'
  AND o.order_datetime < '2026-07-01'
GROUP BY s.store_name, s.state
ORDER BY total_sales DESC
LIMIT 5;

-- Note: an order with 3 items appears on 3 rows after joining
-- order_items, so orders are counted with COUNT(DISTINCT ...).
-- line_total does not repeat, so a plain SUM is safe.
-- Finding: the top 5 stores made 44% of all sales ($557K of $1.28M),
-- with Parramatta first at $145K.
-- Why it matters: a stock or staffing problem in one of these stores
-- hurts the whole company, so they should be looked after first.


-- Q17. Which products have never been sold?
-- Why: the buying team wants to find products that are not selling.

SELECT
    p.product_id,
    p.product_name,
    p.list_price,
    p.launch_date
FROM products p
LEFT JOIN order_items oi
    ON p.product_id = oi.product_id
WHERE oi.order_item_id IS NULL
ORDER BY p.product_id;

-- Same result using NOT EXISTS, which avoids repeating rows
SELECT p.product_id, p.product_name, p.list_price, p.launch_date
FROM products p
WHERE NOT EXISTS (
    SELECT 1
    FROM order_items oi
    WHERE oi.product_id = p.product_id
)
ORDER BY p.product_id;

-- Finding: 5 products have no sales, and all of them were launched on
-- 15 June 2026, only two weeks before the data ends.
-- Why it matters: they are new, not failing, so give them more time and
-- some promotion before deciding whether to drop them.


-- Q18. Who reports to whom at head office?
-- Why: HR needs an up-to-date reporting list for the intranet.

SELECT
    e.employee_id,
    CONCAT(e.first_name, ' ', e.last_name) AS employee_name,
    e.job_title,
    COALESCE(CONCAT(m.first_name, ' ', m.last_name), 'No manager') AS manager_name
FROM employees AS e
LEFT JOIN employees AS m
    ON e.manager_id = m.employee_id
WHERE e.store_id IS NULL
ORDER BY e.employee_id;

-- Note: a self join uses the same table twice, here as staff (e) and
-- managers (m). LEFT JOIN keeps the CEO, who has no manager.
-- Finding: head office has 17 people. Omar Novak manages the biggest
-- head office team, with 6 people in Online.
-- Why it matters: Online is our fastest-growing channel and one person
-- manages that whole team, so a team leader may be needed as it grows.


-- Q19. Which employees have no store, and which stores have no employees?
-- Why: HR wants to find gaps in the staff list before Bendigo opens.
-- Note: MySQL has no FULL OUTER JOIN, so this uses
-- LEFT JOIN + UNION + RIGHT JOIN.

SELECT e.employee_id,
       CONCAT(e.first_name, ' ', e.last_name) AS employee_name,
       e.job_title,
       s.store_name
FROM employees e
LEFT JOIN stores s ON e.store_id = s.store_id
WHERE s.store_id IS NULL

UNION

SELECT e.employee_id,
       CONCAT(e.first_name, ' ', e.last_name),
       e.job_title,
       s.store_name
FROM employees e
RIGHT JOIN stores s ON e.store_id = s.store_id
WHERE e.employee_id IS NULL

ORDER BY employee_id;

-- Finding: 17 employees have no store, and all of them are head office
-- staff. One store, Bendigo, has no employees yet.
-- Why it matters: the head office gap is expected, but Bendigo opens on
-- 15 August 2026, so hiring a store manager there is urgent.


-- CROSS JOIN demo: every store paired with every category
-- 19 stores x 12 categories = 228 rows
-- Use: a full checklist, for example to find stores missing a category
SELECT s.store_name, c.category_name
FROM stores s
CROSS JOIN categories c
ORDER BY s.store_id, c.category_id;

-- NATURAL JOIN demo: this returns 0 rows
-- MySQL matches on EVERY shared column name: suburb, state, postcode
-- and phone. No customer has the same phone number as a store.
-- Lesson: write the ON condition yourself instead of using NATURAL JOIN
SELECT COUNT(*) AS matched_rows
FROM customers
NATURAL JOIN stores;

-- ============================================================
-- Wattlebird Home & Garden | Topic 10: Changing data
-- UPDATE, DELETE, CREATE TABLE AS, temporary tables, import and export
-- ============================================================
USE wattlebird_analytics;


-- Q27. Update the workshop bookings after this week's changes.
-- Why: instructors have been assigned, one customer added a seat,
-- and one booking was cancelled.

-- Instructors assigned
UPDATE workshop_bookings
SET instructor_name = 'Jarrah Hunter'
WHERE booking_code IN ('WS-0001', 'WS-0002');

UPDATE workshop_bookings
SET instructor_name = 'Mei Tanaka'
WHERE booking_code = 'WS-0003';

-- One more seat at $20 each: change both columns in one UPDATE
UPDATE workshop_bookings
SET seats = 4,
    total_price = 4 * 20.00
WHERE booking_code = 'WS-0003';

-- Booking cancelled
DELETE FROM workshop_bookings
WHERE booking_code = 'WS-0004';

SELECT booking_id, booking_code, customer_id, workshop_name,
       instructor_name, seats, total_price
FROM workshop_bookings
ORDER BY booking_id;

-- Result: 3 bookings remain, all with an instructor, and booking
-- WS-0003 now has 4 seats at $80.
-- Why it matters: UPDATE and DELETE change real data, so every one
-- needs a WHERE that points at exactly the right rows.


-- Q28. Build a Gold customer list for the marketing team, a temporary
-- working table, and move the list in and out of a CSV file.
-- Why: marketing works in spreadsheets, and analysts often need a
-- scratch table that disappears when they log off.

-- 1. CREATE TABLE AS: a new table filled straight from a query
DROP TABLE IF EXISTS gold_customers;

CREATE TABLE gold_customers AS
SELECT customer_id, first_name, last_name, email, state, signup_date
FROM customers
WHERE loyalty_tier = 'Gold'
  AND marketing_opt_in = 1
  AND email IS NOT NULL;

-- CREATE TABLE AS copies the data but not the keys, so add one
ALTER TABLE gold_customers
    ADD CONSTRAINT pk_gold_customers PRIMARY KEY (customer_id);

SELECT state, COUNT(*) AS gold_customers
FROM gold_customers
GROUP BY state
ORDER BY gold_customers DESC;

-- 2. Temporary table: only this connection can see it, and MySQL
--    deletes it when you disconnect
DROP TEMPORARY TABLE IF EXISTS tmp_store_sales_fy26;

CREATE TEMPORARY TABLE tmp_store_sales_fy26 AS
SELECT o.store_id,
       COUNT(DISTINCT o.order_id) AS total_orders,
       SUM(oi.line_total) AS total_sales
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
WHERE o.order_status <> 'Cancelled'
  AND o.order_datetime >= '2025-07-01'
  AND o.order_datetime < '2026-07-01'
GROUP BY o.store_id;

SELECT s.store_name, t.total_orders, t.total_sales
FROM tmp_store_sales_fy26 t
JOIN stores s ON s.store_id = t.store_id
ORDER BY t.total_sales DESC
LIMIT 5;

-- Result: 180 Gold customers can be emailed (58 in NSW), and the
-- temporary table gives the same top 5 stores as Q16.
-- Why it matters: CREATE TABLE AS saves a result for others to use,
-- while a temporary table keeps scratch work out of the database.


-- ------------------------------------------------------------
-- 3. Export and import (run this part on its own)
-- MySQL can only read and write files in one folder. Find it with:
SHOW VARIABLES LIKE 'secure_file_priv';
-- On Windows it is usually C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/
-- Use forward slashes in the path. If the CSV already exists, delete
-- it first, because MySQL will not overwrite a file.
-- ------------------------------------------------------------

-- Export the Gold list to a CSV file
SELECT 'customer_id', 'first_name', 'last_name', 'email', 'state', 'signup_date'
UNION ALL
SELECT customer_id, first_name, last_name, email, state, signup_date
FROM gold_customers
INTO OUTFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/gold_customers.csv'
FIELDS TERMINATED BY ',' ENCLOSED BY '"'
LINES TERMINATED BY '\n';

-- Import it back into a new, empty table with the same structure
DROP TABLE IF EXISTS gold_customers_import;
CREATE TABLE gold_customers_import LIKE gold_customers;

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/gold_customers.csv'
INTO TABLE gold_customers_import
FIELDS TERMINATED BY ',' ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES;

-- Both tables should have the same number of rows
SELECT (SELECT COUNT(*) FROM gold_customers) AS exported,
       (SELECT COUNT(*) FROM gold_customers_import) AS imported;

-- Result: the same 180 rows went out to the CSV and came back in.
-- Tip: Workbench also has a point-and-click Table Data Export Wizard
-- and Import Wizard (right-click a table in the Schemas panel).
